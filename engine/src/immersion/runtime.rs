//! The Win32 thread publishes intent. Only this worker touches OpenXR, so
//! waiting on a frame cannot block audio, Hue, menus or the message pump.
use super::{transfer::Transfer, Artwork, Eye, Origin, Quality, Stage};
use crate::Input;
use openxr as xr;
use std::{
    sync::{
        atomic::{AtomicBool, AtomicU32, Ordering::SeqCst},
        mpsc, Arc, Condvar, Mutex,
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
const START_LIMIT: Duration = Duration::from_secs(30);

#[derive(Default)]
struct State {
    adapters: Mutex<Vec<wgpu::Adapter>>,
    startup: Mutex<Option<(Instant, &'static str)>>,
    busy: AtomicBool,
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

impl State {
    // An idle OpenXR session can wait for the wearer without cycling
    // through teardown and startup every 30 seconds. Keep the deadline
    // for graphics setup and the first frame after READY.
    fn standby(&self, waiting: bool) {
        let mut startup = self.startup.lock().unwrap();
        if self.requested.load(SeqCst) {
            *startup = (!waiting).then(|| (Instant::now(), "Preparing stereo views…"));
        }
    }

    fn progress(&self, message: &'static str) {
        if let Some((_, text)) = self.startup.lock().unwrap().as_mut() {
            *text = message;
        }
    }

    // The host checks this independently of blocked driver and xrWaitFrame
    // calls. Changing phases never restarts the first-frame deadline.
    fn check_startup(&self, now: Instant) {
        let mut startup = self.startup.lock().unwrap();
        if startup.is_some_and(|(start, _)| now.duration_since(start) >= START_LIMIT) {
            *startup = None;
            if self.requested.swap(false, SeqCst) {
                self.failure.store(true, SeqCst);
            }
        }
    }

    fn first_frame(&self) -> bool {
        let mut startup = self.startup.lock().unwrap();
        if !self.requested.load(SeqCst) {
            return false;
        }
        *startup = None;
        self.active.store(true, SeqCst);
        true
    }
}

pub struct Headset {
    state: Arc<State>,
    worker: Option<thread::JoinHandle<()>>,
}
impl Headset {
    pub const IDLE_INTERVAL: Duration = Duration::from_secs(3);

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
                    s.busy.store(false, SeqCst);
                    if !s.quit.load(SeqCst) {
                        thread::park_timeout(Self::IDLE_INTERVAL);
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
        if enter && self.state.busy.load(SeqCst) {
            return;
        }
        let enter = enter && self.connected();
        // Enumerating DXGI adapters can synchronously message the visible
        // window while holding a graphics driver lock. Do this on its owning
        // thread, before waking OpenXR, never inside a shared lock.
        if enter && self.worker.is_some() && self.state.adapters.lock().unwrap().is_empty() {
            let adapters =
                std::panic::catch_unwind(|| dx12().enumerate_adapters(wgpu::Backends::DX12))
                    .unwrap_or_default();
            *self.state.adapters.lock().unwrap() = adapters;
        }
        let mut startup = self.state.startup.lock().unwrap();
        *startup = enter.then(|| (Instant::now(), "Checking VR headset…"));
        self.state.requested.store(enter, SeqCst);
        self.wake();
    }
    pub fn progress(&self) -> &'static str {
        self.state
            .startup
            .lock()
            .unwrap()
            .map_or("Waiting for headset…", |(_, text)| text)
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
        self.requested() && self.state.active.load(SeqCst)
    }
    pub fn stopping(&self) -> bool {
        !self.requested() && self.state.busy.load(SeqCst)
    }
    pub fn failed(&self) -> bool {
        self.state.failure.swap(false, SeqCst)
    }
    pub fn mirror_aspect(&self) -> f32 {
        f32::from_bits(self.state.mirror_aspect.load(SeqCst))
    }
    pub fn settings(&self, mirror: bool, reduced: bool) {
        if self.requested() && !self.active() {
            self.state.check_startup(Instant::now());
        }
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
    pub fn stopped(&self) -> bool {
        self.state.quit.load(SeqCst)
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

#[cfg(test)]
mod tests {
    use super::*;

    fn starting() -> Headset {
        let headset = Headset {
            state: Arc::default(),
            worker: None,
        };
        headset.state.connected.store(true, SeqCst);
        headset.request(true);
        headset
    }

    #[test]
    fn paused_shader_jobs_wake_on_resume_and_disconnect() {
        for next in [Work::Running, Work::Cancelled] {
            let control = Arc::new(Compiler::default());
            control.set(Work::Paused);
            let worker = control.clone();
            let (tx, rx) = mpsc::channel();
            let task = thread::spawn(move || tx.send(worker.ready()).unwrap());
            assert!(matches!(
                rx.recv_timeout(Duration::from_millis(20)),
                Err(mpsc::RecvTimeoutError::Timeout)
            ));
            control.set(next);
            assert_eq!(
                rx.recv_timeout(Duration::from_secs(2)).unwrap(),
                next == Work::Running
            );
            task.join().unwrap();
        }
    }

    #[test]
    fn automatic_standby_does_not_restart_a_sleeping_session() {
        let h = starting();
        h.state.standby(true);
        h.state.check_startup(Instant::now() + START_LIMIT * 10);
        assert!(h.requested() && !h.failed() && !h.active());
        h.state.standby(false);
        h.state.check_startup(Instant::now() + START_LIMIT);
        assert!(h.failed() && !h.requested());
    }

    #[test]
    fn blocked_start_expires_even_after_session_ready() {
        let h = starting();
        h.state.standby(false);
        let start = h.state.startup.lock().unwrap().unwrap().0;
        h.state.progress("Waiting for head tracking…");
        h.state
            .check_startup(start + START_LIMIT - Duration::from_millis(1));
        assert!(h.requested());
        h.state.check_startup(start + START_LIMIT);
        assert!(h.failed());
        assert!(!h.requested());
        assert!(!h.state.first_frame());
        assert!(!h.active());
    }

    #[test]
    fn cancelled_or_active_start_does_not_time_out() {
        let h = starting();
        h.request(false);
        assert!(!h.state.first_frame());
        h.state.check_startup(Instant::now() + START_LIMIT);
        assert!(!h.failed());
        h.request(true);
        assert!(h.state.first_frame());
        h.state.check_startup(Instant::now() + START_LIMIT);
        assert!(h.active() && h.requested() && !h.failed());
    }
}

fn monitor(s: &State, input: &Input, window: isize) -> Result<()> {
    let entry = xr::Entry::linked(&())?;
    let mut extensions = xr::ExtensionSet::default();
    extensions.khr_d3d12_enable = true;
    extensions.ext_user_presence = entry.enumerate_extensions()?.ext_user_presence;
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
    let mut graphics = None;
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
                    s.busy.store(true, SeqCst);
                    let result = run(&instance, id, s, input, window, &mut graphics);
                    if let Some(job) = graphics.as_ref().and_then(|g| g.pending.as_ref()) {
                        job.control.set(Work::Paused);
                    }
                    if result.is_err() && s.requested.load(SeqCst) {
                        s.failure.store(true, SeqCst);
                    }
                    s.requested.store(false, SeqCst);
                    s.active.store(false, SeqCst);
                    s.busy.store(false, SeqCst);
                }
            }
            Err(xr::sys::Result::ERROR_FORM_FACTOR_UNAVAILABLE) => {
                graphics = None;
                s.adapters.lock().unwrap().clear();
                s.connected.store(false, SeqCst);
                s.requested.store(false, SeqCst);
            }
            Err(e) => return Err(e.into()),
        }
        if !s.quit.load(SeqCst) {
            thread::park_timeout(Headset::IDLE_INTERVAL);
        }
    }
    Ok(())
}

struct Graphics {
    device: wgpu::Device,
    queue: wgpu::Queue,
    d: ID3D12Device,
    q: ID3D12CommandQueue,
    stage: Option<Box<Stage>>,
    pending: Option<ArtworkJob>,
}

pub(super) fn dx12() -> wgpu::Instance {
    wgpu::Instance::new(&wgpu::InstanceDescriptor {
        backends: wgpu::Backends::DX12,
        // In wgpu 24 this selects D3DCOMPILE_SKIP_OPTIMIZATION for FXC.
        // Its optimizer can spend minutes on a single scene. Do not enable
        // the separate Direct3D validation layer on the headset device.
        flags: wgpu::InstanceFlags::DEBUG,
        ..Default::default()
    })
}

fn graphics(req: xr::d3d::Requirements, s: &State) -> Result<Graphics> {
    s.progress("Finding VR graphics adapter…");
    let adapters = s.adapters.lock().unwrap().clone();
    for adapter in adapters {
        // Avoid opening unrelated GPUs (including the software adapter).
        let Some(id) = (unsafe {
            adapter.as_hal::<wgpu::hal::api::Dx12, _, _>(|hal| {
                Some(hal?.raw_adapter().GetDesc1().ok()?.AdapterLuid)
            })
        }) else {
            continue;
        };
        if id.LowPart != req.adapter_luid.LowPart || id.HighPart != req.adapter_luid.HighPart {
            continue;
        }
        s.progress("Opening VR graphics device…");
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
            let level = D3D_FEATURE_LEVEL(req.min_feature_level);
            s.progress("Checking Direct3D support…");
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
                return Ok(Graphics {
                    device,
                    queue,
                    d,
                    q,
                    stage: None,
                    pending: None,
                });
            }
        }
    }
    Err("No compatible OpenXR graphics adapter".into())
}

#[derive(Default, Clone, Copy, PartialEq)]
enum Work {
    #[default]
    Running,
    Paused,
    Cancelled,
}

#[derive(Default)]
struct Compiler {
    state: Mutex<Work>,
    wake: Condvar,
}

impl Compiler {
    fn set(&self, work: Work) {
        *self.state.lock().unwrap() = work;
        if work != Work::Paused {
            self.wake.notify_all();
        }
    }

    fn ready(&self) -> bool {
        let state = self.state.lock().unwrap();
        *self.wake.wait_while(state, |w| *w == Work::Paused).unwrap() == Work::Running
    }
}

pub(super) struct ArtworkJob {
    pub(super) receiver: mpsc::Receiver<Box<Artwork>>,
    pub(super) library: mpsc::Receiver<Box<super::Collection>>,
    control: Arc<Compiler>,
}

impl Drop for ArtworkJob {
    fn drop(&mut self) {
        self.control.set(Work::Cancelled);
    }
}

// The worker owns no OpenXR session, borrowed images, window or audio input.
pub(super) fn compile_artwork(stage: &Stage) -> Result<ArtworkJob> {
    let device = stage.device.clone();
    let queue = stage.queue.clone();
    let uniforms = stage.uniforms.clone();
    let format = stage.eyes[0].format();
    let (send, receiver) = mpsc::channel();
    let (publish, library) = mpsc::channel();
    let control = Arc::new(Compiler::default());
    let worker = control.clone();
    thread::Builder::new()
        .name("VR artwork".into())
        .stack_size(8 << 20)
        .spawn(move || {
            if let Some(art) =
                Artwork::new(&device, &queue, &uniforms, format, super::featured, || {
                    worker.ready()
                })
            {
                if send.send(Box::new(art)).is_err() {
                    return;
                }
                if let Some(collection) =
                    super::Collection::new(&device, &queue, &uniforms, format, || worker.ready())
                {
                    let _ = publish.send(Box::new(collection));
                }
            }
        })?;
    Ok(ArtworkJob {
        receiver,
        library,
        control,
    })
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
    fn acquire(&mut self, s: &State) -> Result<&ID3D12Resource> {
        let index = self.handle.acquire_image()?;
        // openxr 0.23's wait_image treats the positive XR_TIMEOUT_EXPIRED
        // as success. Pair the raw wait and release so a timed-out image
        // is never used, and let cancellation interrupt a stalled compositor.
        let info = xr::sys::SwapchainImageWaitInfo {
            ty: xr::sys::SwapchainImageWaitInfo::TYPE,
            next: std::ptr::null(),
            timeout: xr::Duration::from_nanos(50_000_000),
        };
        let start = Instant::now();
        loop {
            let status = unsafe {
                (self.handle.instance().fp().wait_swapchain_image)(self.handle.as_raw(), &info)
            };
            match status {
                xr::sys::Result::SUCCESS => return Ok(&self.images[index as usize]),
                xr::sys::Result::TIMEOUT_EXPIRED
                    if s.requested.load(SeqCst) && start.elapsed() < Duration::from_secs(2) =>
                {
                    continue
                }
                _ => return Err(status.into()),
            }
        }
    }
    fn release(&mut self) -> Result<()> {
        let status = unsafe {
            (self.handle.instance().fp().release_swapchain_image)(
                self.handle.as_raw(),
                std::ptr::null(),
            )
        };
        if status != xr::sys::Result::SUCCESS {
            return Err(status.into());
        }
        Ok(())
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
    cache: &mut Option<Graphics>,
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
    s.progress("Connecting VR graphics…");
    let req = instance.graphics_requirements::<xr::D3D12>(id)?;
    if !cache.as_ref().is_some_and(|g| {
        let id = unsafe { g.d.GetAdapterLuid() };
        id.LowPart == req.adapter_luid.LowPart && id.HighPart == req.adapter_luid.HighPart
    }) {
        *cache = Some(graphics(req, s)?);
    }
    let Graphics {
        device,
        queue,
        d,
        q,
        stage,
        pending,
    } = cache.as_mut().unwrap();
    if !s.requested.load(SeqCst) {
        return Ok(());
    }
    s.progress("Opening OpenXR session…");
    let (session, mut waiter, mut stream) = unsafe {
        instance.create_session::<xr::D3D12>(
            id,
            &xr::d3d::SessionCreateInfoD3D12 {
                device: d.as_raw().cast(),
                queue: q.as_raw().cast(),
            },
        )?
    };
    let mut events = xr::EventDataBuffer::new();
    let mut present = true;
    s.progress("Waiting for OpenXR…");
    s.standby(true);
    let mut check_connection = Instant::now();
    'ready: loop {
        if !s.requested.load(SeqCst) || s.quit.load(SeqCst) {
            return Ok(());
        }
        while let Some(event) = instance.poll_event(&mut events)? {
            match event {
                xr::Event::UserPresenceChangedEXT(e) if e.session() == session.as_raw() => {
                    present = e.is_user_present();
                }
                xr::Event::SessionStateChanged(e) if e.session() == session.as_raw() => {
                    match e.state() {
                        xr::SessionState::READY => break 'ready,
                        xr::SessionState::EXITING | xr::SessionState::LOSS_PENDING => return Ok(()),
                        _ => (),
                    }
                }
                xr::Event::InstanceLossPending(_) => return Ok(()),
                _ => (),
            }
        }
        if check_connection.elapsed() >= Headset::IDLE_INTERVAL {
            if instance.system(xr::FormFactor::HEAD_MOUNTED_DISPLAY) != Ok(id) {
                return Ok(());
            }
            check_connection = Instant::now();
        }
        // Unchecking Look for Headset unparks this thread immediately.
        thread::park_timeout(Headset::IDLE_INTERVAL);
    }
    s.standby(false);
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
    s.progress("Preparing stereo views…");
    if !stage.as_ref().is_some_and(|s| {
        let eye = &s.eyes[0];
        [eye.width(), eye.height()] == size && eye.format() == output
    }) {
        *pending = None;
        *stage = Some(Box::new(Stage::opening(device, queue, output, size)));
    }
    if !s.requested.load(SeqCst) {
        return Ok(());
    }
    let stage = stage.as_mut().unwrap();
    let mut left = Swap::new(&session, format.0 as u32, size)?;
    let mut right = Swap::new(&session, format.0 as u32, size)?;
    let mut transfer = unsafe { Transfer::new(d, q.clone(), &stage.eyes, window, display)? };
    let aspect = if transfer.can_mirror() {
        size[0] as f32 / size[1] as f32
    } else {
        0.
    };
    s.mirror_aspect.store(aspect.to_bits(), SeqCst);
    let local =
        session.create_reference_space(xr::ReferenceSpaceType::LOCAL, xr::Posef::IDENTITY)?;
    let mut exit = None;
    let mut origin = Origin::default();
    let mut center = true;
    let mut dimming = false;
    let mut space_change = None;
    let mut last = Instant::now();
    let mut previous = None;
    let mut fade = 0_f32;
    let mut quality = Quality::default();
    session.begin(STEREO)?;
    s.progress("Waiting for headset display…");
    loop {
        while let Some(event) = instance.poll_event(&mut events)? {
            match event {
                xr::Event::UserPresenceChangedEXT(e) if e.session() == session.as_raw() => {
                    present = e.is_user_present();
                    if !present {
                        s.active.store(false, SeqCst);
                        if let Some(job) = pending {
                            job.control.set(Work::Paused);
                        }
                        s.progress("Waiting for headset…");
                        center = true;
                    }
                }
                xr::Event::SessionStateChanged(e) if e.session() == session.as_raw() => {
                    match e.state() {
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
            if exit.is_none() {
                session.request_exit()?;
                exit = Some(Instant::now());
            }
            if exit.is_some_and(|t| t.elapsed() > Duration::from_secs(2)) {
                return Ok(());
            }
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
        if !present || !frame.should_render || exit.is_some() || !s.requested.load(SeqCst) {
            // Keep a running session alive while the display sleeps. The next
            // tracked projection switches the desktop back to VR.
            if s.active.swap(false, SeqCst) {
                if let Some(job) = pending {
                    job.control.set(Work::Paused);
                }
            }
            fade = 0.;
            previous = None;
            stream.end(display_time, OPAQUE, &[])?;
            if !present && exit.is_none() && s.requested.load(SeqCst) {
                thread::park_timeout(Headset::IDLE_INTERVAL);
            }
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
        let (flags, views) = session.locate_views(STEREO, display_time, &local)?;
        let valid = xr::ViewStateFlags::ORIENTATION_VALID
            | xr::ViewStateFlags::POSITION_VALID
            | xr::ViewStateFlags::ORIENTATION_TRACKED
            | xr::ViewStateFlags::POSITION_TRACKED;
        if !flags.contains(valid) || views.len() != 2 {
            if !s.active.load(SeqCst) {
                s.progress("Waiting for head tracking…");
            }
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
        if !s.active.load(SeqCst) {
            s.progress("Drawing first VR frame…");
        }
        if let Some(job) = pending {
            if stage.artwork.is_none() {
                match job.receiver.try_recv() {
                    Ok(art) => stage.artwork = Some(art),
                    Err(mpsc::TryRecvError::Empty) => (),
                    Err(mpsc::TryRecvError::Disconnected) => {
                        *pending = None;
                        return Err("VR artwork compilation failed".into());
                    }
                }
            } else {
                match job.library.try_recv() {
                    Ok(collection) => {
                        use std::hash::{BuildHasher, RandomState};
                        stage
                            .sequence
                            .start_catalogue(RandomState::new().hash_one("Psykadelia"));
                        stage.collection = Some(collection);
                        *pending = None;
                    }
                    Err(mpsc::TryRecvError::Empty) => (),
                    Err(mpsc::TryRecvError::Disconnected) => {
                        *pending = None;
                        stage.artwork = None;
                        return Err("VR catalogue compilation failed".into());
                    }
                }
            }
        }
        stage
            .music
            .update_live_from(&input.shared.music.lock().unwrap());
        stage.advance(dt, motion > 0.);
        stage.stereo(eyes.map(|e| origin.relative(e)), time, motion, fade, extent);
        let a = left.acquire(s)?;
        let b = right.acquire(s)?;
        unsafe {
            transfer.send([a, b], s.mirror.load(SeqCst))?;
        }
        left.release()?;
        right.release()?;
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
        if !s.active.load(SeqCst) && s.first_frame() {
            if let Some(job) = pending {
                job.control.set(Work::Running);
            } else if stage.artwork.is_none() {
                *pending = Some(compile_artwork(stage)?);
            }
        }
    }
}
