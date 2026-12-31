//! A metre-scale stage for the full catalogue. Both eyes see the
//! same music sample and geometry, even across a scene or instrument change.
mod catalogue;
mod tour;
use crate::choreography::{special, spectroscope};
use crate::gpu::gallery::Collection;
use tour::Act;
#[cfg(test)]
mod review;
#[cfg(all(windows, feature = "windows-app"))]
mod runtime;
#[cfg(all(windows, feature = "windows-app"))]
pub use runtime::Headset;

use crate::{
    gpu::{self, gallery::Gallery as Artwork, Frame, Style},
    Music,
};
use catalogue::*;
use wgpu::{util::DeviceExt, *};
const ROOM_SHADER: &str = concat!(
    include_str!("response.wgsl"),
    include_str!("resonance.wgsl"),
    include_str!("garden.wgsl"),
    include_str!("tunnel.wgsl"),
    include_str!("spaces.wgsl"),
    include_str!("depth.wgsl"),
    include_str!("currents.wgsl")
);

// Two mirrored 128-band semicircles. Duplicate the last column so the
// geometry closes exactly while the woven surface's UVs stay continuous.
const COLUMNS: u16 = 256;
const SPANS: u16 = 64;

// Non-overlapping instance ranges for the shared foreground. The sand
// buffer belongs only to Chladni and must be the last, open-ended range.
const NOTES: std::ops::Range<u32> = 4400..4400 + 32 * 24;
const CURRENTS: std::ops::Range<u32> = 6000..6072;
// Eight paths, each with three interwoven strands in four depth sections.
const BRAIDS: std::ops::Range<u32> = 6200..6200 + 8 * 3 * 4;
// Four beads per three-metre section, on the central strand.
const BEADS: std::ops::Range<u32> = 6400..6400 + 8 * 4 * 4;
const DROPLETS: std::ops::Range<u32> = 7000..7000 + (CURRENTS.end - CURRENTS.start) * 32;
const SAND_START: u32 = 10000;
const _: () = assert!(
    NOTES.end <= CURRENTS.start
        && CURRENTS.end <= BRAIDS.start
        && BRAIDS.end <= BEADS.start
        && BEADS.end <= DROPLETS.start
        && DROPLETS.end <= SAND_START
);
// One static grid per stride. Reuse its first rows for thinner ribbons.
// Adjacent cells now share the expensive band and world-space calculations.
fn grid_indices(columns: u16, rows: u16) -> Vec<u16> {
    let mut indices = Vec::with_capacity(6 * columns as usize * rows as usize);
    let stride = columns + 1;
    for z in 0..rows {
        for x in 0..columns {
            let a = z * stride + x;
            let b = a + stride;
            indices.extend_from_slice(&[a, a + 1, b, b, a + 1, b + 1]);
        }
    }
    indices
}

fn grid_buffer(d: &Device, columns: u16, rows: u16) -> Buffer {
    d.create_buffer_init(&util::BufferInitDescriptor {
        label: Some("Immersion grid"),
        contents: bytemuck::cast_slice(&grid_indices(columns, rows)),
        usage: BufferUsages::INDEX,
    })
}

fn midpoint(eyes: [Eye; 2]) -> [f32; 3] {
    std::array::from_fn(|i| (eyes[0].position[i] + eyes[1].position[i]) * 0.5)
}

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
            position: midpoint(eyes),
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
    world: [f32; 4],
    section: [f32; 4],
    low: [f32; 4],
    high: [f32; 4],
    ages: [f32; 4],
    weights: [f32; 4],
    sound: [f32; 4],
    drive: [f32; 4],
    listener: [f32; 4],
    phrase: [f32; 4],
    // Relief profile, mesh multiplicity, transition opacity and signed time.
    route: [f32; 4],
    bands: [[f32; 4]; 128],
    history: [[f32; 4]; 16 * 32],
}

impl Uniform {
    fn new(
        m: &Music,
        seq: &Sequence,
        time: f32,
        motion: f32,
        eyes: [Eye; 2],
        fade: f32,
        arrival: f32,
    ) -> Self {
        let eye = eyes[0];
        let [x, y, z] = eye.position;
        let [hx, hy, hz] = midpoint(eyes);
        // Integrate the lowest octave and broadband level over the last
        // 400 ms. Large, distant forms should breathe rather than flicker.
        let mut bass = 0.;
        let mut body = 0.;
        for lag in 1..=24 {
            let row = &m.history[(m.next + m.history.len() - lag) % m.history.len()];
            bass += row[..16].iter().sum::<f32>();
            body += row.iter().sum::<f32>();
        }
        let world = seq.world();
        let mut palette = world.map_or(SAND, |w| w.palette);
        if let Some(Act::Scene(id, _)) = seq.act() {
            if !WORLDS.iter().any(|w| w.id == id) {
                let inks = crate::color::spectrum(m, true);
                let accent = |i: usize| inks[i].map(|c| (1.8 * c.max(0.)).sqrt().clamp(0.035, 1.));
                palette.low = accent(1);
                palette.high = accent(4);
                palette.section[2] = 3. + (id % 10) as f32;
            }
        }
        if let Some(Act::Special(kind)) = seq.act() {
            if kind != special::Special::Chladni {
                let phase = kind as u8 as f32 * 2.4;
                let dye = |x: f32| {
                    [
                        0.53 + 0.46 * x.sin(),
                        0.53 + 0.46 * (x + 2.1).sin(),
                        0.53 + 0.46 * (x - 2.1).sin(),
                        0.,
                    ]
                };
                palette.low = dye(phase);
                palette.high = dye(phase + 2.6);
                palette.section[2] = 3. + (kind as u8 % 8) as f32;
            }
        }
        let a = seq.arrival;
        Self {
            eye: [x, y, z, fade * a * a * (3. - 2. * a)],
            rotation: eye.orientation,
            fov: eye.tangents,
            pulse: [time, m.meter.bass, m.meter.treble, motion],
            song: [m.harmony.tint[0], m.harmony.tint[1], m.voice.lead, arrival],
            world: [
                seq.index as f32,
                world.map_or(0., |w| w.scale),
                world.map_or(0., |w| w.height),
                m.rhythm.glint.clamp(0., 1.),
            ],
            section: palette.section,
            low: palette.low,
            high: palette.high,
            ages: m.journey.ripples,
            weights: m.journey.weights.map(|w| w.clamp(0., 1.) * motion),
            sound: [
                m.meter.bass,
                m.meter.treble,
                m.voice.lead,
                m.harmony.tint[0],
            ]
            .map(|x| x.clamp(0., 1.)),
            // The existing analyser supplies independent, decaying attacks.
            // Apply motion preferences only to this private stereo snapshot.
            drive: {
                let [kick, snare, treble] = m.rhythm.percussion.map(|x| x.clamp(0., 1.) * motion);
                [kick, snare, treble, seq.distance()]
            },
            listener: [hx, hy, hz, seq.design() as u8 as f32],
            phrase: [
                (bass / (24. * 16.)).sqrt(),
                (body / (24. * 128.)).sqrt(),
                m.voice.register,
                m.voice.pan.clamp(-1., 1.),
            ],
            route: [
                seq.act().map_or(-1., Act::relief),
                world.map_or(1., |w| gpu::gallery::instances(w.id) as f32),
                if seq.crossed || seq.age >= seq.duration() {
                    fade * (1. - a * a * (3. - 2. * a))
                } else {
                    0.
                },
                if seq.age >= seq.duration() {
                    -(1.2 * a)
                } else {
                    seq.age
                },
            ],
            bands: std::array::from_fn(|i| {
                [m.spectrum[i], m.bands[i].pan, m.bands[i].accent, m.edge[i]]
            }),
            // Sample every third row of the analyser ring, newest first.
            history: std::array::from_fn(|i| {
                let n = m.history.len();
                let row = &m.history[(m.next + n - 1 - i / 32 * 3) % n];
                std::array::from_fn(|k| row[(i % 32) * 4 + k])
            }),
        }
    }
}

struct Stage {
    device: Device,
    queue: Queue,
    artwork: Option<Box<Artwork>>,
    collection: Option<Box<Collection>>,
    music: Music,
    sequence: Sequence,
    arrival: f32,
    tube: Buffer,
    structure: Buffer,
    pipe: Buffer,
    quad: Buffer,
    sand: Buffer,
    #[cfg(test)]
    hide_spectrum: bool,
    #[cfg(test)]
    hide_voice: bool,
    pipeline: RenderPipeline,
    sparkle: RenderPipeline,
    uniforms: [Buffer; 2],
    groups: [BindGroup; 2],
    sparks: [BindGroup; 2],
    eyes: [Texture; 2],
    views: [TextureView; 2],
    depth: TextureView,
}

impl Stage {
    fn opening(d: &Device, queue: &Queue, format: TextureFormat, [w, h]: [u32; 2]) -> Self {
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
            source: ShaderSource::Wgsl(ROOM_SHADER.into()),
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
        let sand = d.create_buffer(&BufferDescriptor {
            label: Some("Chladni grain positions"),
            size: u64::from(gpu::gallery::GRAINS) * 4,
            usage: BufferUsages::STORAGE | BufferUsages::COPY_DST,
            mapped_at_creation: false,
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
                            resource: sand.as_entire_binding(),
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
            collection: None,
            music: Music::default(),
            sequence: Sequence::default(),
            arrival: 0.,
            #[cfg(test)]
            hide_spectrum: false,
            #[cfg(test)]
            hide_voice: false,
            sand,
            tube: grid_buffer(d, COLUMNS, SPANS),
            structure: grid_buffer(d, 96, 6),
            pipe: grid_buffer(d, 12, 10),
            quad: grid_buffer(d, 1, 1),
            pipeline,
            sparkle,
            uniforms,
            groups,
            sparks,
            views: eyes
                .each_ref()
                .map(|eye| eye.create_view(&Default::default())),
            eyes,
            depth,
        }
    }

    fn advance(&mut self, dt: f32, animate: bool) {
        self.sequence.tick(dt, self.artwork.is_some(), animate);
        if self.artwork.is_some() {
            self.arrival = (self.arrival + dt.min(0.1) * 0.7).min(1.);
        }
    }

    fn stereo(&mut self, eyes: [Eye; 2], time: f32, motion: f32, fade: f32, extent: [u32; 2]) {
        let mut cmds = self.device.create_command_encoder(&Default::default());
        // Only substitute the world in our private snapshot. Preserve the live
        // movement, rhythm and expression shared with the desktop and Hue.
        let world = self.sequence.world();
        let act = self.sequence.act();
        let music = &mut self.music;
        // The desktop chooses a new transition family on its own schedule.
        // Its direction must never flip a painting mid-flight.
        music.journey.bridge = [0.; 2];
        if let (Some(world), Some(art)) = (world, &mut self.artwork) {
            let id = world.id;
            music.journey.current = id;
            music.journey.next = id;
            music.journey.mix = 0.;
            // A desktop handoff can change the seed mid-shot. Keep the same
            // handedness, pose and wind direction until the VR fade completes.
            music.journey.appearance = [u32::from(self.sequence.variation()); 2];
            music.journey.first_shape = [0; 2];
            music.journey.special = None;
            music.journey.instrument = match act {
                Some(Act::Scene(_, design)) => spectroscope::Cue {
                    design,
                    amount: 1.,
                    variation: self.sequence.variation(),
                    progress: (self.sequence.age / 32.).min(1.),
                },
                _ => Default::default(),
            };

            let frame = Frame {
                time,
                style: Style {
                    motion,
                    ..Default::default()
                },
                target: &self.views[0],
                width: extent[0],
                height: extent[1],
            };
            if gpu::gallery::has_sculpture(id) {
                art.upload(&self.queue, music, &frame);
            }
        }
        if let Some(kind) = self.sequence.special() {
            music.journey.current = 0;
            music.journey.next = 0;
            music.journey.appearance = [0; 2];
            music.journey.first_shape = [0; 2];
            music.journey.mix = 0.;
            music.journey.instrument = Default::default();
            music.journey.special = Some(special::Cue {
                kind,
                age: self.sequence.age,
                amount: 1.,
                variation: self.sequence.variation(),
            });
        }
        let mut collection = self.collection.as_deref_mut().filter(|_| act.is_some());
        let relief = collection.as_mut().and_then(|library| {
            library.prepare(&self.device, &self.queue, &mut cmds, music, time, motion)
        });
        if self.sequence.design() == Design::Chladni {
            let points = relief.unwrap_or_else(|| gpu::gallery::sand(music, self.sequence.age));
            self.queue
                .write_buffer(&self.sand, 0, bytemuck::cast_slice(&points));
        }
        // Move the whole stereo rig along the recentered path. Keep the
        // OpenXR poses used for submission and the tracked IPD untouched.
        let eyes = eyes.map(|mut eye| {
            eye.position[2] -= self.sequence.distance();
            eye
        });
        let mut data = Uniform::new(
            music,
            &self.sequence,
            time,
            motion,
            eyes,
            fade,
            self.arrival,
        );
        for (i, eye) in eyes.into_iter().enumerate() {
            data.eye[..3].copy_from_slice(&eye.position);
            data.rotation = eye.orientation;
            data.fov = eye.tangents;
            self.queue
                .write_buffer(&self.uniforms[i], 0, bytemuck::bytes_of(&data));
            let mut pass = cmds.begin_render_pass(&RenderPassDescriptor {
                label: Some("Immersion eye"),
                color_attachments: &[Some(RenderPassColorAttachment {
                    view: &self.views[i],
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
            if collection.is_none() {
                pass.draw(0..3, 0..1); // opening atmosphere
            }
            if let Some(library) = &collection {
                library.surround(&mut pass, i, world.is_none(), &self.tube);
                pass.set_pipeline(&self.pipeline);
                pass.set_bind_group(0, &self.groups[i], &[]);
            }
            if let Some(world) = world {
                pass.set_index_buffer(self.structure.slice(..), IndexFormat::Uint16);
                pass.draw_indexed(0..6 * 96 * 6, 0, 1..25); // surrounding architecture
                if let Some(art) = &self.artwork {
                    art.draw(&mut pass, i, world.id);
                }
            }
            if let (Some(library), Some(Act::Scene(_, instrument))) = (&collection, act) {
                #[cfg(test)]
                let visible = !self.hide_spectrum && !self.hide_voice;
                #[cfg(not(test))]
                let visible = true;
                if visible {
                    library.instrument(&mut pass, i, instrument);
                }
            }
            pass.set_pipeline(&self.sparkle);
            pass.set_bind_group(0, &self.sparks[i], &[]);
            #[cfg(test)]
            let show_spectrum = !self.hide_spectrum;
            #[cfg(not(test))]
            let show_spectrum = true;
            let design = self.sequence.design();
            // Foreground is independent of the featured instrument. Keep
            // it in the reference render when testing instrument coverage.
            pass.set_index_buffer(self.structure.slice(..), IndexFormat::Uint16);
            pass.draw_indexed(0..6 * 96, 0, CURRENTS);
            pass.draw_indexed(0..6 * 96, 0, BRAIDS);
            if show_spectrum {
                if !matches!(design, Design::Chladni | Design::Solo) {
                    pass.draw_indexed(0..6 * 96, 0, 4320..4336);
                }
                pass.set_index_buffer(self.tube.slice(..), IndexFormat::Uint16);
                // Distant extensions use the same closed 256-column grid.
                pass.draw_indexed(0..6 * 256, 0, 4300..4316);
                match design {
                    Design::Tunnel => {
                        pass.draw_indexed(0..6 * u32::from(COLUMNS) * u32::from(SPANS), 0, 25..26);
                        pass.draw_indexed(0..6 * 256, 0, 26..28);
                    }
                    Design::Ocean => pass.draw_indexed(0..6 * 256, 0, 1600..1632),
                    Design::Orrery => pass.draw_indexed(0..6 * 256, 0, 1700..1707),
                    Design::Aurora => pass.draw_indexed(0..6 * 256 * 6, 0, 4000..4006),
                    Design::Vault => {
                        pass.set_index_buffer(self.pipe.slice(..), IndexFormat::Uint16);
                        pass.draw_indexed(0..6 * 12 * 10, 0, 4100..4228);
                    }
                    Design::Chladni | Design::Solo => {}
                }
            }
            pass.set_index_buffer(self.quad.slice(..), IndexFormat::Uint16);
            if show_spectrum {
                match design {
                    Design::Orrery => pass.draw_indexed(0..6, 0, 1800..1800 + 7 * 256),
                    Design::Chladni => pass.draw_indexed(
                        0..6,
                        0,
                        SAND_START..SAND_START + 3 * gpu::gallery::GRAINS,
                    ),
                    _ => {}
                }
                pass.draw_indexed(0..6, 0, NOTES);
            }
            pass.draw_indexed(0..6, 0, DROPLETS);
            pass.draw_indexed(0..6, 0, BEADS);
            pass.draw_indexed(0..6, 0, 28..1564); // suspended particles
            if data.route[2] > 0. {
                pass.draw(0..3, 9399..9400); // shared transition sky
                pass.set_index_buffer(self.structure.slice(..), IndexFormat::Uint16);
                pass.draw_indexed(0..6 * 96, 0, 9400..9432);
            }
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
