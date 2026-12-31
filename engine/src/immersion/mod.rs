//! A single live pigment pass lights a world in metres. Both eyes see the
//! same music sample and geometry, even across a scene or instrument change.
mod catalogue;
#[cfg(test)]
mod review;
#[cfg(all(windows, feature = "windows-app"))]
mod runtime;
#[cfg(all(windows, feature = "windows-app"))]
pub use runtime::Headset;

use crate::{
    gpu::{self, Frame, Style},
    renderer::Renderer,
    Music,
};
use catalogue::*;
use wgpu::*;

#[derive(Clone, Copy)]
struct Eye {
    position: [f32; 3],
    orientation: [f32; 4],
    // Left, right, down, up. Preserve the asymmetric frusta from OpenXR.
    tangents: [f32; 4],
}

#[derive(Default, Clone, Copy)]
struct Origin {
    position: [f32; 3],
    yaw: f32,
}

impl Origin {
    fn centered(eyes: [Eye; 2]) -> Self {
        let [x, y, z, w] = eyes[0].orientation;
        let [a, b, c, d] = eyes[1].orientation;
        let yaw = (x * z + w * y + a * c + d * b).atan2(1. - x * x - y * y - a * a - b * b);
        Self {
            position: std::array::from_fn(|i| (eyes[0].position[i] + eyes[1].position[i]) * 0.5),
            yaw,
        }
    }

    fn relative(self, eye: Eye) -> Eye {
        let [x, y, z]: [f32; 3] = std::array::from_fn(|i| eye.position[i] - self.position[i]);
        let (s, c) = self.yaw.sin_cos();
        let position = [c * x - s * z, y, s * x + c * z];
        let [x, y, z, w] = eye.orientation;
        let (s, c) = (self.yaw * 0.5).sin_cos();
        Eye {
            position,
            orientation: [c * x - s * z, c * y - s * w, c * z + s * x, c * w + s * y],
            ..eye
        }
    }
}

#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
#[repr(C)]
struct Uniform {
    eye: [f32; 4],
    rotation: [f32; 4],
    fov: [f32; 4],
    pulse: [f32; 4],
    song: [f32; 4],
    current: [f32; 4],
    next: [f32; 4],
    instrument: [f32; 4],
    special: [f32; 4],
    bands: [[f32; 4]; 128],
}

fn motif(form: Form, id: usize, weight: f32) -> [f32; 4] {
    [
        form as u8 as f32,
        (id * 31 % 97) as f32 / 97.,
        3. + (id * 13 % 9) as f32,
        weight,
    ]
}

impl Uniform {
    fn new(m: &Music, time: f32, motion: f32, eye: Eye, fade: f32) -> Self {
        let mut j = m.journey;
        if motion < 0.5 {
            j = crate::choreography::Journey::opening(0);
        }
        let instrument = j.instrument.visible(motion, j.mix);
        let [x, y, z] = eye.position;
        let current = j.current as usize;
        let next = j.next as usize;
        let special = j
            .special
            .filter(|s| s.visible(motion))
            .map_or([0.; 4], |s| {
                motif(performance(s.kind), s.kind as usize, s.amount)
            });
        let subject = if j.mix < 0.5 { j.current } else { j.next };
        let exhibit = if gpu::gallery::has_sculpture(subject) {
            (1. - 2. * j.mix).abs() * (1. - special[3])
        } else {
            0.
        };
        let active = motif(
            scope(instrument.design),
            instrument.design as usize,
            instrument.amount,
        );
        Self {
            eye: [x, y, z, fade],
            rotation: eye.orientation,
            fov: eye.tangents,
            pulse: [time, m.meter.bass, m.meter.treble, motion],
            song: [m.harmony.tint[0], m.harmony.tint[1], m.voice.lead, exhibit],
            current: motif(SCENES[current], current, 1. - j.mix),
            next: motif(SCENES[next], next, j.mix),
            instrument: active,
            special,
            bands: std::array::from_fn(|i| {
                [m.spectrum[i], m.bands[i].pan, m.bands[i].accent, m.edge[i]]
            }),
        }
    }
}

struct Artwork {
    renderer: Renderer,
    gallery: gpu::gallery::Gallery,
}

impl Artwork {
    fn new(mut renderer: Renderer, uniforms: &[Buffer; 2], format: TextureFormat) -> Self {
        renderer.visual.immersive = true;
        let gallery =
            gpu::gallery::Gallery::new(&renderer.device, &renderer.visual, uniforms, format);
        Self { renderer, gallery }
    }
}

struct Stage {
    device: Device,
    queue: Queue,
    artwork: Option<Box<Artwork>>,
    opening: Music,
    pigment: TextureView,
    size: [u32; 2],
    pipeline: RenderPipeline,
    sparkle: RenderPipeline,
    uniforms: [Buffer; 2],
    groups: [BindGroup; 2],
    sparks: [BindGroup; 2],
    eyes: [Texture; 2],
    depth: TextureView,
}

impl Stage {
    #[cfg(test)]
    fn new(renderer: Renderer, format: TextureFormat, extent: [u32; 2], size: [u32; 2]) -> Self {
        let mut stage = Self::opening(&renderer.device, &renderer.queue, format, extent, size);
        stage.artwork = Some(Box::new(Artwork::new(renderer, &stage.uniforms, format)));
        stage
    }

    fn opening(
        d: &Device,
        queue: &Queue,
        format: TextureFormat,
        [w, h]: [u32; 2],
        size: [u32; 2],
    ) -> Self {
        let pigment =
            gpu::texture(d, size[0], size[1], gpu::FORMAT).create_view(&Default::default());
        let eyes = std::array::from_fn(|_| gpu::texture(d, w, h, format));
        let depth = d
            .create_texture(&TextureDescriptor {
                label: Some("Immersion depth"),
                size: eyes[0].size(),
                mip_level_count: 1,
                sample_count: 1,
                dimension: TextureDimension::D2,
                format: TextureFormat::Depth32Float,
                usage: TextureUsages::RENDER_ATTACHMENT,
                view_formats: &[],
            })
            .create_view(&Default::default());
        let module = d.create_shader_module(ShaderModuleDescriptor {
            label: Some("Immersion"),
            source: ShaderSource::Wgsl(include_str!("garden.wgsl").into()),
        });
        let mut descriptor = RenderPipelineDescriptor {
            label: Some("Immersion"),
            layout: None,
            vertex: VertexState {
                module: &module,
                entry_point: Some("vertex"),
                buffers: &[],
                compilation_options: Default::default(),
            },
            fragment: Some(FragmentState {
                module: &module,
                entry_point: Some("light"),
                targets: &[Some(ColorTargetState {
                    format,
                    blend: Some(BlendState::ALPHA_BLENDING),
                    write_mask: ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: Default::default(),
            depth_stencil: Some(DepthStencilState {
                format: TextureFormat::Depth32Float,
                depth_write_enabled: true,
                depth_compare: CompareFunction::LessEqual,
                stencil: Default::default(),
                bias: Default::default(),
            }),
            multisample: Default::default(),
            multiview: None,
            cache: None,
        };
        let pipeline = d.create_render_pipeline(&descriptor);

        let stars = [Some(ColorTargetState {
            format,
            blend: Some(BlendState {
                color: BlendComponent {
                    src_factor: BlendFactor::SrcAlpha,
                    dst_factor: BlendFactor::One,
                    operation: BlendOperation::Add,
                },
                alpha: BlendComponent::OVER,
            }),
            write_mask: ColorWrites::ALL,
        })];

        descriptor
            .depth_stencil
            .as_mut()
            .unwrap()
            .depth_write_enabled = false;
        descriptor.fragment.as_mut().unwrap().targets = &stars;
        let sparkle = d.create_render_pipeline(&descriptor);
        let uniforms = std::array::from_fn(|_| {
            d.create_buffer(&BufferDescriptor {
                label: Some("Eye and spectrum"),
                size: std::mem::size_of::<Uniform>() as u64,
                usage: BufferUsages::UNIFORM | BufferUsages::COPY_DST,
                mapped_at_creation: false,
            })
        });
        let filter = d.create_sampler(&SamplerDescriptor {
            min_filter: FilterMode::Linear,
            mag_filter: FilterMode::Linear,
            ..Default::default()
        });
        let bind = |pipeline: &RenderPipeline| {
            std::array::from_fn(|i| {
                d.create_bind_group(&BindGroupDescriptor {
                    label: None,
                    layout: &pipeline.get_bind_group_layout(0),
                    entries: &[
                        BindGroupEntry {
                            binding: 0,
                            resource: uniforms[i].as_entire_binding(),
                        },
                        BindGroupEntry {
                            binding: 1,
                            resource: BindingResource::TextureView(&pigment),
                        },
                        BindGroupEntry {
                            binding: 2,
                            resource: BindingResource::Sampler(&filter),
                        },
                    ],
                })
            })
        };
        let groups = bind(&pipeline);
        let sparks = bind(&sparkle);
        Self {
            device: d.clone(),
            queue: queue.clone(),
            artwork: None,
            opening: Music::default(),
            pigment,
            size,
            pipeline,
            sparkle,
            uniforms,
            groups,
            sparks,
            eyes,
            depth,
        }
    }

    fn paint(&mut self, time: f32, style: Style, snapshot: impl FnOnce(&mut Renderer, Frame)) {
        let Some(art) = &mut self.artwork else { return };
        snapshot(
            &mut art.renderer,
            Frame {
                time,
                style,
                target: &self.pigment,
                width: self.size[0],
                height: self.size[1],
            },
        );
    }

    fn stereo(&self, eyes: [Eye; 2], time: f32, motion: f32, fade: f32, extent: [u32; 2]) {
        let mut cmds = self.device.create_command_encoder(&Default::default());
        let music = self
            .artwork
            .as_ref()
            .map_or(&self.opening, |a| &a.renderer.latest);
        for (i, eye) in eyes.into_iter().enumerate() {
            let mut data = Uniform::new(music, time, motion, eye, fade);
            if self.artwork.is_none() {
                data.song[3] = 0.; // Keep the rear lantern until the gallery is ready.
            }
            self.queue
                .write_buffer(&self.uniforms[i], 0, bytemuck::bytes_of(&data));
            let target = self.eyes[i].create_view(&Default::default());
            let mut pass = cmds.begin_render_pass(&RenderPassDescriptor {
                label: Some("Immersion eye"),
                color_attachments: &[Some(RenderPassColorAttachment {
                    view: &target,
                    resolve_target: None,
                    ops: Operations {
                        load: LoadOp::Clear(Color::BLACK),
                        store: StoreOp::Store,
                    },
                })],
                depth_stencil_attachment: Some(RenderPassDepthStencilAttachment {
                    view: &self.depth,
                    depth_ops: Some(Operations {
                        load: LoadOp::Clear(1.),
                        store: StoreOp::Discard,
                    }),
                    stencil_ops: None,
                }),
                timestamp_writes: None,
                occlusion_query_set: None,
            });
            pass.set_viewport(
                ((self.eyes[i].width() - extent[0]) / 2) as f32,
                ((self.eyes[i].height() - extent[1]) / 2) as f32,
                extent[0] as f32,
                extent[1] as f32,
                0.,
                1.,
            );
            pass.set_pipeline(&self.pipeline);
            pass.set_bind_group(0, &self.groups[i], &[]);
            pass.draw(0..3, 0..1); // firmament
            pass.draw(0..6 * 72 * 40, 2194..2201); // orbital sculptures
            if self.artwork.is_some() {
                pass.draw(0..6 * 144 * 88, 1..2); // luminous relief
            }
            pass.draw(0..6 * 28 * 6, 2..130); // one resonator per FFT band
            pass.draw(0..6 * 80 * 6, 130..146); // instrument

            // Cull the rear exhibition when facing forward. Use the same
            // eye for both decisions to avoid a one-eye pop at the edge.
            let [x, y, _, _] = eyes[0].orientation;
            if let Some(art) = self
                .artwork
                .as_ref()
                .filter(|_| x * x + y * y > 0.025 && data.song[3] > 0.)
            {
                let j = music.journey;
                art.gallery.draw(
                    &mut pass,
                    &art.renderer.visual,
                    i,
                    if j.mix < 0.5 { j.current } else { j.next },
                );
            }
            pass.set_pipeline(&self.sparkle);
            pass.set_bind_group(0, &self.sparks[i], &[]);
            pass.draw(0..6, 146..2194); // sparks
        }
        self.queue.submit([cmds.finish()]);
    }
}

#[cfg(all(windows, feature = "windows-app"))]
mod transfer;

// React to missed display periods, not the display's refresh rate. Keep
// swapchains fixed and change only the centered rendered subimage.
struct Quality {
    percent: u32,
    count: u32,
    late: u32,
}
impl Default for Quality {
    fn default() -> Self {
        Self {
            percent: 90,
            count: 0,
            late: 0,
        }
    }
}
impl Quality {
    fn observe(&mut self, delta: i64, period: i64) {
        if period <= 0 {
            return;
        }
        self.count += 1;
        self.late += u32::from(delta > period * 3 / 2);
        if self.late >= 3 {
            self.percent = (self.percent - 10).max(60);
            self.count = 0;
            self.late = 0;
        } else if self.count >= 180 {
            if self.late == 0 {
                self.percent = (self.percent + 5).min(100);
            }
            self.count = 0;
            self.late = 0;
        }
    }
    fn extent(&self, size: [u32; 2]) -> [u32; 2] {
        size.map(|v| (v * self.percent / 100) & !1)
    }
}
