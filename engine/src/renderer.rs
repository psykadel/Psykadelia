use crate::gpu::{self, Frame, SpectralTide, Style, Visual, FORMAT};
use crate::{Input, Meter, Music};
use std::ffi::c_void;
use wgpu::*;

pub struct Renderer {
    surface: Option<Surface<'static>>,
    config: Option<SurfaceConfiguration>,
    pub device: Device,
    pub queue: Queue,
    pub visual: SpectralTide,
    latest: Music,
}
impl Renderer {
    // The host retains its CAMetalLayer until the renderer is destroyed.
    pub unsafe fn new(layer: *mut c_void) -> Result<Self, String> {
        let instance = Instance::new(&InstanceDescriptor {
            backends: Backends::METAL,
            ..Default::default()
        });
        let surface = if layer.is_null() {
            None
        } else {
            Some(
                instance
                    .create_surface_unsafe(SurfaceTargetUnsafe::CoreAnimationLayer(layer))
                    .map_err(|e| e.to_string())?,
            )
        };
        let adapter = pollster::block_on(instance.request_adapter(&RequestAdapterOptions {
            compatible_surface: surface.as_ref(),
            ..Default::default()
        }))
        .ok_or("No Metal device")?;
        let (device, queue) = pollster::block_on(adapter.request_device(
            &DeviceDescriptor {
                required_features: adapter.features() & Features::RG11B10UFLOAT_RENDERABLE,
                ..Default::default()
            },
            None,
        ))
        .map_err(|e| e.to_string())?;
        let config = surface
            .as_ref()
            .and_then(|s| s.get_default_config(&adapter, 1, 1));
        let visual = SpectralTide::new(&device);
        Ok(Self {
            surface,
            config,
            device,
            queue,
            visual,
            latest: Music::default(),
        })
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
        self.draw(
            Frame {
                time,
                style,
                target,
                width,
                height,
            },
            |latest| {
                latest.update_from(&input.shared.music.lock().unwrap());
            },
        )
    }

    pub fn draw(&mut self, frame: Frame, snapshot: impl FnOnce(&mut Music)) -> Meter {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        self.visual.encode(&self.device, &mut encoder, &frame);
        let commands = encoder.finish();
        // Acquire the newest complete analysis after building the command
        // buffer. The lock is released before any WebGPU calls.
        snapshot(&mut self.latest);
        self.visual.upload(&self.queue, &self.latest, &frame);
        self.queue.submit([commands]);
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
        let size = texture.size();
        let row = size.width * 4;
        let stride = row.next_multiple_of(256);
        let buf = self.device.create_buffer(&BufferDescriptor {
            label: None,
            size: (stride * size.height) as u64,
            usage: BufferUsages::COPY_DST | BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut copy = self.device.create_command_encoder(&Default::default());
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
        self.queue.submit([copy.finish()]);
        buf.slice(..).map_async(MapMode::Read, |r| r.unwrap());
        self.device.poll(Maintain::Wait);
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
#[no_mangle]
pub unsafe extern "C" fn tide_renderer(layer: *mut c_void) -> *mut Renderer {
    match std::panic::catch_unwind(|| Renderer::new(layer)) {
        Ok(Ok(r)) => Box::into_raw(Box::new(r)),
        _ => std::ptr::null_mut(),
    }
}
#[no_mangle]
pub unsafe extern "C" fn tide_close(r: *mut Renderer) {
    drop(Box::from_raw(r))
}
#[no_mangle]
pub extern "C" fn tide_draw(
    r: &mut Renderer,
    input: &Input,
    w: u32,
    h: u32,
    time: f32,
    style: Style,
) -> f64 {
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        r.present(input, w, h, time, style)
    }))
    .unwrap_or(-1.)
}
