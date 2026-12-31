use crate::gpu::{self, Frame, SpectralTide, Style, Visual, FORMAT};
use crate::{Input, Meter, Music};
use std::ffi::c_void;
use std::sync::mpsc::{self, Receiver, TryRecvError};
use wgpu::*;

pub struct Renderer {
    surface: Option<Surface<'static>>,
    config: Option<SurfaceConfiguration>,
    pub device: Device,
    pub queue: Queue,
    pub visual: SpectralTide,
    pub(crate) latest: Music,
}
struct Target {
    surface: Option<Surface<'static>>,
    config: Option<SurfaceConfiguration>,
    device: Device,
    queue: Queue,
}

impl Target {
    // The host keeps its native window/layer alive until the surface is dropped.
    unsafe fn open(layer: *mut c_void) -> Result<Self, String> {
        #[cfg(windows)]
        {
            // The Vulkan driver can cache scene pipelines across launches.
            // DX12 still works on systems without a Vulkan driver.
            #[cfg(test)]
            if std::env::var("TIDE_BACKEND").as_deref() == Ok("dx12") {
                return Self::open_backend(layer, Backends::DX12);
            }
            Self::open_backend(layer, Backends::VULKAN)
                .or_else(|_| Self::open_backend(layer, Backends::DX12))
        }
        #[cfg(target_os = "macos")]
        {
            Self::open_backend(layer, Backends::METAL)
        }
        #[cfg(target_os = "linux")]
        Self::open_backend(layer, Backends::VULKAN)
    }

    unsafe fn open_backend(layer: *mut c_void, backends: Backends) -> Result<Self, String> {
        let instance = Instance::new(&InstanceDescriptor {
            backends,
            ..Default::default()
        });
        // Linux cloud development only uses offscreen textures. Never interpret a
        // native host pointer as a Linux window handle.
        #[cfg(target_os = "linux")]
        let surface: Option<Surface<'static>> = {
            if !layer.is_null() {
                return Err("Linux development builds require an offscreen target".into());
            }
            None
        };
        #[cfg(any(target_os = "macos", windows))]
        let surface = if layer.is_null() {
            None
        } else {
            #[cfg(target_os = "macos")]
            let target = SurfaceTargetUnsafe::CoreAnimationLayer(layer);
            #[cfg(windows)]
            let target = {
                use raw_window_handle::{Win32WindowHandle, WindowsDisplayHandle};
                use std::num::NonZeroIsize;
                let mut window = Win32WindowHandle::new(NonZeroIsize::new(layer as isize).unwrap());
                // Vulkan needs both HWND and the module that registered its class.
                #[cfg(feature = "windows-app")]
                {
                    use windows::Win32::System::LibraryLoader::GetModuleHandleW;
                    let module = GetModuleHandleW(None).map_err(|e| e.to_string())?;
                    window.hinstance = NonZeroIsize::new(module.0 as isize);
                }
                SurfaceTargetUnsafe::RawHandle {
                    raw_window_handle: window.into(),
                    raw_display_handle: WindowsDisplayHandle::new().into(),
                }
            };
            Some(
                instance
                    .create_surface_unsafe(target)
                    .map_err(|e| e.to_string())?,
            )
        };
        let adapter = pollster::block_on(instance.request_adapter(&RequestAdapterOptions {
            compatible_surface: surface.as_ref(),
            ..Default::default()
        }))
        .ok_or("No compatible graphics device")?;
        if let Some(surface) = &surface {
            if !surface.get_capabilities(&adapter).formats.contains(&FORMAT) {
                return Err("Unsupported presentation format".into());
            }
        }
        let features = adapter.features() & Features::RG11B10UFLOAT_RENDERABLE;
        #[cfg(test)]
        let features = if std::env::var("PASS_TIMES").as_deref() == Ok("1") {
            features | Features::TIMESTAMP_QUERY
        } else {
            features
        };
        let (device, queue) = pollster::block_on(adapter.request_device(
            &DeviceDescriptor {
                required_features: features,
                ..Default::default()
            },
            None,
        ))
        .map_err(|e| e.to_string())?;
        let config = surface
            .as_ref()
            .and_then(|s| s.get_default_config(&adapter, 1, 1));
        Ok(Self {
            surface,
            config,
            device,
            queue,
        })
    }

    fn attach(self, visual: SpectralTide) -> Renderer {
        Renderer {
            surface: self.surface,
            config: self.config,
            device: self.device,
            queue: self.queue,
            visual,
            latest: Music::default(),
        }
    }
}

impl Renderer {
    #[cfg(all(windows, feature = "windows-app"))]
    pub(crate) fn from_device(
        device: Device,
        queue: Queue,
        ready: impl Fn() -> bool + Sync,
    ) -> Option<Self> {
        let visual = SpectralTide::build(&device, &queue, ready)?;
        Some(
            Target {
                surface: None,
                config: None,
                device,
                queue,
            }
            .attach(visual),
        )
    }
    #[cfg(test)]
    pub unsafe fn new(layer: *mut c_void) -> Result<Self, String> {
        let target = Target::open(layer)?;
        let visual = SpectralTide::new(&target.device, &target.queue);
        Ok(target.attach(visual))
    }
    #[cfg(test)]
    pub fn displayed_scenes(&self) -> [u32; 2] {
        let j = &self.latest.journey;
        [j.current, j.next]
    }

    #[cfg(test)]
    pub(crate) fn displayed_special(&self) -> Option<crate::choreography::special::Cue> {
        self.latest.journey.special
    }

    pub fn draw_latest(
        &mut self,
        input: &Input,
        time: f32,
        style: Style,
        target: &TextureView,
        width: u32,
        height: u32,
    ) -> Meter {
        self.draw_live(
            input,
            Frame {
                time,
                style,
                target,
                width,
                height,
            },
            |_| {},
        )
    }

    pub(crate) fn draw_live(
        &mut self,
        input: &Input,
        frame: Frame,
        compose: impl FnOnce(&mut Music),
    ) -> Meter {
        self.render(frame, |latest| {
            latest.update_live_from(&input.shared.music.lock().unwrap());
            compose(latest);
            input.shared.accents.latest()
        })
    }

    fn commands(&mut self, frame: &Frame, plan: <SpectralTide as Visual>::Plan) -> CommandBuffer {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        self.visual.encode(&self.device, &mut encoder, frame, plan);
        encoder.finish()
    }

    pub fn draw(&mut self, frame: Frame, snapshot: impl FnOnce(&mut Music)) -> Meter {
        self.draw_lit(frame, |latest| {
            snapshot(latest);
            Default::default()
        })
    }

    pub(crate) fn draw_lit(
        &mut self,
        frame: Frame,
        snapshot: impl FnOnce(&mut Music) -> gpu::RoomLight,
    ) -> Meter {
        self.render(frame, |latest| {
            // A custom snapshot may replace any part of the previous history.
            latest.stamp = Default::default();
            let light = snapshot(latest);
            latest.stamp = Default::default();
            light
        })
    }

    fn render(
        &mut self,
        frame: Frame,
        snapshot: impl FnOnce(&mut Music) -> gpu::RoomLight,
    ) -> Meter {
        // Predict only the pipelines. Take the live spectrum, pulse and
        // animation state as late as possible, after building the commands.
        let expected = SpectralTide::plan(&self.latest, frame.style);
        let mut commands = self.commands(&frame, expected);
        let light = snapshot(&mut self.latest);
        let actual = SpectralTide::plan(&self.latest, frame.style);
        if expected != actual {
            // A transition opened or closed. Discard the unused commands
            // and issue the correct ones on this same frame.
            commands = self.commands(&frame, actual);
        }
        let memory = self.visual.remember(&self.device, &self.latest, &frame);
        self.visual.upload(&self.queue, &self.latest, &frame, light);
        self.queue.submit(memory.into_iter().chain([commands]));
        self.latest.meter
    }
    pub fn present(&mut self, input: &Input, w: u32, h: u32, time: f32, style: Style) -> f64 {
        let (Some(surface), Some(config)) = (&self.surface, &mut self.config) else {
            return -1.;
        };
        if w == 0 || h == 0 {
            return 0.;
        }
        if config.width != w || config.height != h || config.format != FORMAT {
            config.width = w;
            config.height = h;
            config.format = FORMAT;
            config.present_mode = PresentMode::Fifo;
            // Keep the native three-drawable pool. Two drawables stall
            // nextDrawable for ~33 ms on this Retina display. CADisplayLink
            // paces submissions and the newest FFT is sampled after acquisition.
            config.desired_maximum_frame_latency = 2;
            surface.configure(&self.device, config);
        }
        let output = match surface.get_current_texture() {
            Ok(o) => o,
            Err(SurfaceError::OutOfMemory) => return -1.,
            Err(_) => {
                config.width = 0;
                return 0.;
            }
        };
        let target = output.texture.create_view(&Default::default());
        // Sample *after* waiting for a drawable, as late as possible.
        let meter = self.draw_latest(input, time, style, &target, w, h);
        output.present();
        meter.stamp
    }
    pub fn offscreen(&self, w: u32, h: u32) -> Texture {
        gpu::texture(&self.device, w, h, FORMAT)
    }
    pub fn readback(&self, texture: &Texture) -> Vec<u8> {
        Self::readback_on(&self.device, &self.queue, texture)
    }
    pub(crate) fn readback_on(device: &Device, queue: &Queue, texture: &Texture) -> Vec<u8> {
        let size = texture.size();
        // Verification reads both the 8-bit output and half-float light.
        let row = size.width * texture.format().block_copy_size(None).unwrap();
        let stride = row.next_multiple_of(256);
        let buf = device.create_buffer(&BufferDescriptor {
            label: None,
            size: (stride * size.height) as u64,
            usage: BufferUsages::COPY_DST | BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut copy = device.create_command_encoder(&Default::default());
        copy.copy_texture_to_buffer(
            texture.as_image_copy(),
            TexelCopyBufferInfo {
                buffer: &buf,
                layout: TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(stride),
                    rows_per_image: None,
                },
            },
            size,
        );
        queue.submit([copy.finish()]);
        buf.slice(..).map_async(MapMode::Read, |r| r.unwrap());
        device.poll(Maintain::Wait);
        let mut result = Vec::with_capacity((row * size.height) as usize);
        for line in buf
            .slice(..)
            .get_mapped_range()
            .chunks_exact(stride as usize)
        {
            result.extend_from_slice(&line[..row as usize]);
        }
        buf.unmap();
        result
    }
}
// A cold shader cache can take several seconds. Compilation never borrows
// a surface, a native window, or the audio engine. Closing a window while
// this is pending simply drops the receiver, with no wait on the UI thread.
enum Presentation {
    Preparing(Target, Receiver<SpectralTide>),
    Ready(Box<Renderer>),
    Failed,
}
impl Presentation {
    unsafe fn open(layer: *mut c_void) -> Result<Self, String> {
        let target = Target::open(layer)?;
        let (send, receive) = mpsc::sync_channel(1);
        let device = target.device.clone();
        let queue = target.queue.clone();
        std::thread::Builder::new()
            .name("Psykadelia.Shaders".to_owned())
            .spawn(move || {
                let visual = SpectralTide::new(&device, &queue);
                let _ = send.send(visual);
            })
            .map_err(|err| err.to_string())?;
        Ok(Self::Preparing(target, receive))
    }

    fn ready(&mut self) -> i32 {
        let result = match self {
            Self::Ready(_) => return 1,
            Self::Failed => return -1,
            Self::Preparing(_, receive) => receive.try_recv(),
        };
        match result {
            Ok(visual) => {
                let Self::Preparing(target, _) = std::mem::replace(self, Self::Failed) else {
                    unreachable!()
                };
                *self = Self::Ready(Box::new(target.attach(visual)));
                1
            }
            Err(TryRecvError::Empty) => 0,
            Err(TryRecvError::Disconnected) => {
                *self = Self::Failed;
                -1
            }
        }
    }
}
#[cfg(windows)]
pub struct WindowRenderer(Presentation);

#[cfg(windows)]
impl WindowRenderer {
    /// # Safety
    /// The caller owns this HWND on the UI thread and must drop the renderer first.
    pub unsafe fn open(hwnd: *mut c_void) -> Result<Self, String> {
        if hwnd.is_null() {
            return Err("Missing window".into());
        }
        Presentation::open(hwnd).map(Self)
    }

    /// Returns None during background compilation and the audio timestamp on presentation.
    pub fn draw(
        &mut self,
        input: &Input,
        w: u32,
        h: u32,
        time: f32,
        style: Style,
    ) -> Result<Option<f64>, &'static str> {
        match self.0.ready() {
            0 => Ok(None),
            1 => {
                let Presentation::Ready(renderer) = &mut self.0 else {
                    unreachable!()
                };
                let stamp = renderer.present(input, w, h, time, style);
                if stamp < 0. {
                    Err("Presentation failed")
                } else {
                    Ok(Some(stamp))
                }
            }
            _ => Err("Shader compilation failed"),
        }
    }
}

#[no_mangle]
unsafe extern "C" fn tide_renderer(layer: *mut c_void) -> *mut Presentation {
    match std::panic::catch_unwind(|| Presentation::open(layer)) {
        Ok(Ok(r)) => Box::into_raw(Box::new(r)),
        _ => std::ptr::null_mut(),
    }
}
#[no_mangle]
extern "C" fn tide_ready(r: &mut Presentation) -> i32 {
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| r.ready())).unwrap_or(-1)
}
#[no_mangle]
unsafe extern "C" fn tide_close(r: *mut Presentation) {
    drop(Box::from_raw(r))
}
#[no_mangle]
extern "C" fn tide_draw(
    r: &mut Presentation,
    input: &Input,
    w: u32,
    h: u32,
    time: f32,
    style: Style,
) -> f64 {
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| match r {
        Presentation::Ready(renderer) => renderer.present(input, w, h, time, style),
        Presentation::Preparing(..) => 0.,
        Presentation::Failed => -1.,
    }))
    .unwrap_or(-1.)
}

#[test]
#[ignore = "Metal launch, nonblocking readiness and teardown on the host thread"]
fn background_compilation() {
    use std::time::{Duration, Instant};
    let start = Instant::now();
    let ptr = unsafe { tide_renderer(std::ptr::null_mut()) };
    assert!(!ptr.is_null());
    let returned = start.elapsed();
    let r = unsafe { &mut *ptr };
    let mut polls = 0;
    let mut worst = Duration::ZERO;
    loop {
        let now = Instant::now();
        let ready = tide_ready(r);
        worst = worst.max(now.elapsed());
        assert!(ready >= 0);
        if ready > 0 {
            break;
        }
        polls += 1;
        assert!(start.elapsed() < Duration::from_secs(90));
        std::thread::sleep(Duration::from_millis(4));
    }
    assert_eq!(tide_ready(r), 1);
    let total = start.elapsed();
    println!(
        "returned_ms={:.3} preparation_ms={:.3} polls={} worst_poll_ms={:.3}",
        returned.as_secs_f64() * 1000.,
        total.as_secs_f64() * 1000.,
        polls,
        worst.as_secs_f64() * 1000.
    );
    unsafe { tide_close(ptr) };
}

#[test]
#[ignore = "Metal cancellation before a worker returns"]
fn cancel_startup() {
    let target = unsafe { Target::open(std::ptr::null_mut()).unwrap() };
    let (send, receive) = mpsc::sync_channel(1);
    let mut app = Presentation::Preparing(target, receive);
    assert_eq!(tide_ready(&mut app), 0);
    drop(send);
    assert_eq!(tide_ready(&mut app), -1);
    assert_eq!(tide_ready(&mut app), -1);
    // A host quit during startup does not wait or leak the layer.
    let target = unsafe { Target::open(std::ptr::null_mut()).unwrap() };
    let (send, receive) = mpsc::sync_channel(1);
    let mut app = Presentation::Preparing(target, receive);
    assert_eq!(tide_ready(&mut app), 0);
    drop(app);
    // No surface, receiver or input pointer is present on the building side.
    drop(send);
}
