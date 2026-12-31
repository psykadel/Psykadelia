//! The Win32 thread publishes intent. Only this worker touches OpenXR, so
//! waiting on a frame cannot block audio, Hue, menus or the message pump.
use super::{transfer::Transfer, Eye, Origin, Quality, Stage};
use crate::{gpu::Style, renderer::Renderer, Input};
use openxr as xr;
use std::{
    sync::{
        atomic::{AtomicBool, AtomicU32, Ordering::SeqCst},
        Arc,
    },
    thread,
    time::{Duration, Instant},
};
use windows::{
    core::Interface,
    Win32::Graphics::{Direct3D::D3D_FEATURE_LEVEL, Direct3D12::*, Dxgi::Common::*},
};

pub(super) type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;
const STEREO: xr::ViewConfigurationType = xr::ViewConfigurationType::PRIMARY_STEREO;
const OPAQUE: xr::EnvironmentBlendMode = xr::EnvironmentBlendMode::OPAQUE;

#[derive(Default)]
struct State {
    connected: AtomicBool,
    requested: AtomicBool,
    active: AtomicBool,
    recenter: AtomicBool,
    mirror: AtomicBool,
    mirror_aspect: AtomicU32,
    reduced: AtomicBool,
    failure: AtomicBool,
    quit: AtomicBool,
    phase: AtomicU32,
    submissions: AtomicU32,
    scale: AtomicU32,
}

pub struct Headset {
    state: Arc<State>,
    worker: Option<thread::JoinHandle<()>>,
}
impl Headset {
    /// # Safety
    /// The host must keep the mirror HWND alive until the worker exits.
    /// Service synchronous window messages while waiting for DXGI to stop.
    pub unsafe fn new(input: Arc<Input>, window: isize) -> Self {
        let state = Arc::new(State::default());
        let shared = state.clone();
        let worker = thread::Builder::new()
            .name("OpenXR".into())
            .stack_size(8 << 20)
            .spawn(move || {
                let s = &shared;
                while !s.quit.load(SeqCst) {
                    let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                        monitor(s, &input, window)
                    }));
                    if !matches!(result, Ok(Ok(()))) && s.requested.load(SeqCst) {
                        s.failure.store(true, SeqCst);
                    }
                    s.requested.store(false, SeqCst);
                    s.active.store(false, SeqCst);
                    s.connected.store(false, SeqCst);
                    if !s.quit.load(SeqCst) {
                        thread::park_timeout(Duration::from_secs(4));
                    }
                }
            })
            .ok();
        Self { state, worker }
    }
    fn wake(&self) {
        if let Some(w) = &self.worker {
            w.thread().unpark();
        }
    }
    pub fn request(&self, enter: bool) {
        self.state
            .requested
            .store(enter && self.connected(), SeqCst);
        self.wake();
    }
    pub fn recenter(&self) {
        self.state.recenter.store(true, SeqCst);
    }
    pub fn connected(&self) -> bool {
        self.state.connected.load(SeqCst)
    }
    pub fn requested(&self) -> bool {
        self.state.requested.load(SeqCst)
    }
    pub fn active(&self) -> bool {
        self.state.active.load(SeqCst)
    }
    pub fn failed(&self) -> bool {
        self.state.failure.swap(false, SeqCst)
    }
    pub fn mirror_aspect(&self) -> f32 {
        f32::from_bits(self.state.mirror_aspect.load(SeqCst))
    }
    pub fn settings(&self, mirror: bool, reduced: bool) {
        self.state.mirror.store(mirror, SeqCst);
        self.state.reduced.store(reduced, SeqCst);
    }
    /// Counts only stereo projections accepted by xrEndFrame. This is
    /// application throughput, not the compositor's displayed frame rate.
    pub fn diagnostics(&self) -> (u32, u32) {
        (
            self.state.submissions.swap(0, SeqCst),
            self.state.scale.load(SeqCst),
        )
    }
    pub fn phase(&self) -> f32 {
        f32::from_bits(self.state.phase.load(SeqCst))
    }
    pub fn set_phase(&self, time: f32) {
        self.state.phase.store(time.to_bits(), SeqCst);
    }
    pub fn stop(&self) {
        self.state.quit.store(true, SeqCst);
        self.request(false);
    }
    pub fn finished(&self) -> bool {
        self.worker
            .as_ref()
            .is_none_or(thread::JoinHandle::is_finished)
    }
    fn shutdown(&mut self) {
        self.stop();
        if let Some(w) = self.worker.take() {
            let _ = w.join();
        }
    }
}
impl Drop for Headset {
    fn drop(&mut self) {
        self.shutdown();
    }
}

fn monitor(s: &State, input: &Input, window: isize) -> Result<()> {
    let entry = xr::Entry::linked(&())?;
    let mut extensions = xr::ExtensionSet::default();
    extensions.khr_d3d12_enable = true;
    let instance = entry.create_instance(
        &xr::ApplicationInfo {
            application_name: "Psykadelia",
            engine_name: "Tide",
            ..Default::default()
        },
        &extensions,
        &[],
        &(),
    )?;
    let mut events = xr::EventDataBuffer::new();
    while !s.quit.load(SeqCst) {
        while let Some(event) = instance.poll_event(&mut events)? {
            if matches!(event, xr::Event::InstanceLossPending(_)) {
                return Ok(());
            }
        }
        match instance.system(xr::FormFactor::HEAD_MOUNTED_DISPLAY) {
            Ok(id) => {
                s.connected.store(true, SeqCst);
                if s.requested.load(SeqCst) {
                    let result = run(&instance, id, s, input, window);
                    if result.is_err() && s.requested.load(SeqCst) {
                        s.failure.store(true, SeqCst);
                    }
                    s.requested.store(false, SeqCst);
                    s.active.store(false, SeqCst);
                }
            }
            Err(xr::sys::Result::ERROR_FORM_FACTOR_UNAVAILABLE) => {
                s.connected.store(false, SeqCst);
                s.requested.store(false, SeqCst);
            }
            Err(e) => return Err(e.into()),
        }
        if !s.quit.load(SeqCst) {
            thread::park_timeout(Duration::from_secs(2));
        }
    }
    Ok(())
}

fn graphics(
    req: xr::d3d::Requirements,
) -> Result<(wgpu::Device, wgpu::Queue, ID3D12Device, ID3D12CommandQueue)> {
    let instance = wgpu::Instance::new(&wgpu::InstanceDescriptor {
        backends: wgpu::Backends::DX12,
        ..Default::default()
    });
    for adapter in instance.enumerate_adapters(wgpu::Backends::DX12) {
        let Ok((device, queue)) = pollster::block_on(adapter.request_device(
            &wgpu::DeviceDescriptor {
                required_features: adapter.features() & wgpu::Features::RG11B10UFLOAT_RENDERABLE,
                ..Default::default()
            },
            None,
        )) else {
            continue;
        };
        unsafe {
            let Some((d, q)) = device.as_hal::<wgpu::hal::api::Dx12, _, _>(|hal| {
                hal.map(|h| (h.raw_device().clone(), h.raw_queue().clone()))
            }) else {
                continue;
            };
            let id = d.GetAdapterLuid();
            if id.LowPart != req.adapter_luid.LowPart || id.HighPart != req.adapter_luid.HighPart {
                continue;
            }
            let level = D3D_FEATURE_LEVEL(req.min_feature_level);
            let mut check = D3D12_FEATURE_DATA_FEATURE_LEVELS {
                NumFeatureLevels: 1,
                pFeatureLevelsRequested: &level,
                ..Default::default()
            };
            d.CheckFeatureSupport(
                D3D12_FEATURE_FEATURE_LEVELS,
                (&mut check as *mut D3D12_FEATURE_DATA_FEATURE_LEVELS).cast(),
                std::mem::size_of_val(&check) as u32,
            )?;
            if check.MaxSupportedFeatureLevel.0 >= level.0 {
                return Ok((device, queue, d, q));
            }
        }
    }
    Err("No compatible OpenXR graphics adapter".into())
}

struct Swap {
    images: Vec<ID3D12Resource>,
    handle: xr::Swapchain<xr::D3D12>,
}
impl Swap {
    fn new(
        session: &xr::Session<xr::D3D12>,
        format: u32,
        [width, height]: [u32; 2],
    ) -> Result<Self> {
        let handle = session.create_swapchain(&xr::SwapchainCreateInfo {
            create_flags: xr::SwapchainCreateFlags::EMPTY,
            usage_flags: xr::SwapchainUsageFlags::COLOR_ATTACHMENT
                | xr::SwapchainUsageFlags::TRANSFER_DST,
            format,
            sample_count: 1,
            width,
            height,
            face_count: 1,
            array_size: 1,
            mip_count: 1,
        })?;
        let mut images = Vec::new();
        for ptr in handle.enumerate_images()? {
            // Borrow from the runtime and retain exactly one reference per image.
            images.push(unsafe {
                ID3D12Resource::from_raw_borrowed(&ptr.cast())
                    .ok_or("Null XR image")?
                    .clone()
            });
        }
        Ok(Self { images, handle })
    }
    fn acquire(&mut self) -> Result<&ID3D12Resource> {
        let index = self.handle.acquire_image()?;
        self.handle.wait_image(xr::Duration::INFINITE)?;
        Ok(&self.images[index as usize])
    }
}

fn eye(v: &xr::View) -> Eye {
    let q = v.pose.orientation;
    let p = v.pose.position;
    let f = v.fov;
    Eye {
        position: [p.x, p.y, p.z],
        orientation: [q.x, q.y, q.z, q.w],
        tangents: [
            f.angle_left.tan(),
            f.angle_right.tan(),
            f.angle_down.tan(),
            f.angle_up.tan(),
        ],
    }
}

fn run(
    instance: &xr::Instance,
    id: xr::SystemId,
    s: &State,
    input: &Input,
    window: isize,
) -> Result<()> {
    if !instance
        .enumerate_environment_blend_modes(id, STEREO)?
        .contains(&OPAQUE)
    {
        return Err("Opaque stereo required".into());
    }
    let configs = instance.enumerate_view_configuration_views(id, STEREO)?;
    if configs.len() != 2 {
        return Err("Stereo views unavailable".into());
    }
    let size = [
        configs
            .iter()
            .map(|v| v.recommended_image_rect_width)
            .min()
            .unwrap()
            .min(1856)
            & !1,
        configs
            .iter()
            .map(|v| v.recommended_image_rect_height)
            .min()
            .unwrap()
            .min(2048)
            & !1,
    ];
    let (device, queue, d, q) = graphics(instance.graphics_requirements::<xr::D3D12>(id)?)?;
    // Compile before starting the session. The desktop remains fully live.
    let renderer = Renderer::from_device(device, queue);
    if !s.requested.load(SeqCst) {
        return Ok(());
    }
    let (session, mut waiter, mut stream) = unsafe {
        instance.create_session::<xr::D3D12>(
            id,
            &xr::d3d::SessionCreateInfoD3D12 {
                device: d.as_raw().cast(),
                queue: q.as_raw().cast(),
            },
        )?
    };
    let formats = session.enumerate_swapchain_formats()?;
    // The material pass emits display-encoded values. Copy those bytes
    // unchanged to an sRGB image for correct linear compositor filtering.
    let (format, output, display) = [
        (
            DXGI_FORMAT_R8G8B8A8_UNORM_SRGB,
            wgpu::TextureFormat::Rgba8Unorm,
            DXGI_FORMAT_R8G8B8A8_UNORM,
        ),
        (
            DXGI_FORMAT_B8G8R8A8_UNORM_SRGB,
            wgpu::TextureFormat::Bgra8Unorm,
            DXGI_FORMAT_B8G8R8A8_UNORM,
        ),
    ]
    .into_iter()
    .find(|(f, _, _)| formats.contains(&(f.0 as u32)))
    .ok_or("No sRGB swapchain")?;
    let mut stage = Stage::new(renderer, output, size, [960, 600]);
    let mut left = Swap::new(&session, format.0 as u32, size)?;
    let mut right = Swap::new(&session, format.0 as u32, size)?;
    let mut transfer = unsafe { Transfer::new(&d, q, &stage.eyes, window, display)? };
    let aspect = if transfer.can_mirror() {
        size[0] as f32 / size[1] as f32
    } else {
        0.
    };
    s.mirror_aspect.store(aspect.to_bits(), SeqCst);
    let local =
        session.create_reference_space(xr::ReferenceSpaceType::LOCAL, xr::Posef::IDENTITY)?;
    let mut events = xr::EventDataBuffer::new();
    let mut running = false;
    let mut exit = None;
    let mut origin = Origin::default();
    let mut center = true;
    let mut dimming = false;
    let mut space_change = None;
    let mut last = Instant::now();
    let mut previous = None;
    let mut fade = 0_f32;
    let mut quality = Quality::default();
    let started = Instant::now();
    loop {
        while let Some(event) = instance.poll_event(&mut events)? {
            match event {
                xr::Event::SessionStateChanged(e) if e.session() == session.as_raw() => {
                    match e.state() {
                        xr::SessionState::READY => {
                            session.begin(STEREO)?;
                            running = true;
                        }
                        xr::SessionState::STOPPING => {
                            session.end()?;
                            return Ok(());
                        }
                        xr::SessionState::EXITING | xr::SessionState::LOSS_PENDING => return Ok(()),
                        _ => (),
                    }
                }
                xr::Event::InstanceLossPending(_) => return Ok(()),
                xr::Event::ReferenceSpaceChangePending(e)
                    if e.reference_space_type() == xr::ReferenceSpaceType::LOCAL =>
                {
                    space_change = Some(e.change_time());
                }
                _ => (),
            }
        }
        if !s.requested.load(SeqCst) || s.quit.load(SeqCst) {
            if !running {
                return Ok(());
            }
            if exit.is_none() {
                session.request_exit()?;
                exit = Some(Instant::now());
            }
            if exit.is_some_and(|t| t.elapsed() > Duration::from_secs(2)) {
                return Ok(());
            }
        }
        if !running {
            if started.elapsed() > Duration::from_secs(20) {
                return Err("OpenXR session timed out".into());
            }
            thread::sleep(Duration::from_millis(10));
            continue;
        }
        let frame = waiter.wait()?;
        stream.begin()?;
        let display_time = frame.predicted_display_time;
        let dt = last.elapsed().as_secs_f32().min(0.1);
        last = Instant::now();
        let motion = if s.reduced.load(SeqCst) { 0. } else { 1. };
        let mut time = f32::from_bits(s.phase.load(SeqCst));
        if s.active.load(SeqCst) {
            time += dt * (0.23 + 0.96 * crate::tide_meter(input).energy) * motion;
            s.phase.store(time.to_bits(), SeqCst);
        }
        if !frame.should_render || exit.is_some() {
            fade = 0.;
            previous = None;
            stream.end(display_time, OPAQUE, &[])?;
            continue;
        }
        if let Some(prev) = previous {
            quality.observe(
                display_time.as_nanos() - prev,
                frame.predicted_display_period.as_nanos(),
            );
        }
        previous = Some(display_time.as_nanos());
        let extent = quality.extent(size);
        stage.paint(
            time,
            Style {
                motion,
                ..Style::default()
            },
            |r, f| {
                r.draw_live(input, f, |_| {});
            },
        );
        let (flags, views) = session.locate_views(STEREO, display_time, &local)?;
        let valid = xr::ViewStateFlags::ORIENTATION_VALID
            | xr::ViewStateFlags::POSITION_VALID
            | xr::ViewStateFlags::ORIENTATION_TRACKED
            | xr::ViewStateFlags::POSITION_TRACKED;
        if !flags.contains(valid) || views.len() != 2 {
            fade = 0.;
            stream.end(display_time, OPAQUE, &[])?;
            continue;
        }
        let eyes = [eye(&views[0]), eye(&views[1])];
        if space_change.is_some_and(|when| when.as_nanos() <= display_time.as_nanos()) {
            center = true;
            space_change = None;
        }
        dimming |= s.recenter.swap(false, SeqCst);
        if dimming {
            fade = (fade - dt * 4.).max(0.);
            center |= fade == 0.;
        }
        if center {
            dimming = false;
            origin = Origin::centered(eyes);
            center = false;
            fade = 0.;
        }
        if !dimming {
            fade = (fade + dt * 1.4).min(1.);
        }
        stage.stereo(eyes.map(|e| origin.relative(e)), time, motion, fade, extent);
        let a = left.acquire()?;
        let b = right.acquire()?;
        unsafe {
            transfer.send([a, b], s.mirror.load(SeqCst))?;
        }
        left.handle.release_image()?;
        right.handle.release_image()?;
        let rect = xr::Rect2Di {
            offset: xr::Offset2Di {
                x: ((size[0] - extent[0]) / 2) as i32,
                y: ((size[1] - extent[1]) / 2) as i32,
            },
            extent: xr::Extent2Di {
                width: extent[0] as i32,
                height: extent[1] as i32,
            },
        };
        // Submit the original runtime poses. Recentring moves the installation
        // in LOCAL, never the reference poses used for compositor reprojection.
        let layers = [&left, &right];
        let projection: [_; 2] = std::array::from_fn(|i| {
            xr::CompositionLayerProjectionView::new()
                .pose(views[i].pose)
                .fov(views[i].fov)
                .sub_image(
                    xr::SwapchainSubImage::new()
                        .swapchain(&layers[i].handle)
                        .image_rect(rect),
                )
        });
        stream.end(
            display_time,
            OPAQUE,
            &[&xr::CompositionLayerProjection::new()
                .space(&local)
                .views(&projection)],
        )?;
        s.scale.store(quality.percent, SeqCst);
        s.submissions.fetch_add(1, SeqCst);
        s.active.store(true, SeqCst);
    }
}
