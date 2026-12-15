//! Device-independent visual pass. Only the host creates the presentation surface.
use crate::analysis::{Music, BANDS, ROWS};
use bytemuck::{Pod, Zeroable};
use wgpu::*;

pub const FORMAT: TextureFormat = TextureFormat::Bgra8Unorm;
// The compute stage writes one position per node, shared by all adjoining
// line segments. No geometry readback or previous-frame color buffer.
const SEA_ROWS: u32 = 56;
const IRIS_ROWS: u32 = 40;
const ROW_COUNT: u32 = SEA_ROWS + IRIS_ROWS;
const SEA_STEPS: u32 = 256;
const IRIS_STEPS: u32 = 384;
const LONGITUDES: u32 = 32;
const NODES: u32 = (SEA_STEPS + 1) * SEA_ROWS + (IRIS_STEPS + 1) * IRIS_ROWS;
#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
pub struct Style {
    pub motion: f32,
    pub curl: f32,
    pub hue: f32,
    pub bloom: f32,
    pub trails: f32,
}
#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Scene {
    view: [f32; 4],
    spectrum: [f32; 4],
    transport: [f32; 4],
    style: [f32; 4],
    balance: [f32; 4],
    path: [f32; 4],
    timbre: [f32; 4],
    passage: [f32; 4],
}
pub struct Frame<'a> {
    pub time: f32,
    pub style: Style,
    pub target: &'a TextureView,
    pub width: u32,
    pub height: u32,
}
/// Encode geometry first, then upload music immediately before submission.
/// The queue consumes buffer writes before executing the recorded commands.
pub trait Visual {
    fn encode(&mut self, device: &Device, encoder: &mut CommandEncoder, frame: &Frame);
    fn upload(&self, queue: &Queue, music: &Music, frame: &Frame);
}
struct Targets {
    size: (u32, u32),
    lines: TextureView,
    light: TextureView,
    veil: TextureView,
    diffuse: BindGroup,
    down: BindGroup,
    finish: BindGroup,
}
pub struct SpectralTide {
    hdr: TextureFormat,
    weave: ComputePipeline,
    build: BindGroup,
    film: RenderPipeline,
    film_inputs: BindGroup,
    trace: RenderPipeline,
    trace_inputs: BindGroup,
    wires: RenderPipeline,
    accents: RenderPipeline,
    stars: BindGroup,
    downsample: RenderPipeline,
    diffuse: RenderPipeline,
    compose: RenderPipeline,
    scene: Buffer,
    music: Buffer,
    input: BindGroup,
    sampler: Sampler,
    targets: Option<Targets>,
}
fn pipeline(
    device: &Device,
    module: &ShaderModule,
    vert: &str,
    frag: &str,
    format: TextureFormat,
    mesh: bool,
) -> RenderPipeline {
    let over = BlendComponent {
        src_factor: BlendFactor::One,
        dst_factor: BlendFactor::OneMinusSrcAlpha,
        operation: BlendOperation::Add,
    };
    device.create_render_pipeline(&RenderPipelineDescriptor {
        label: Some(frag),
        layout: None,
        vertex: VertexState {
            module,
            entry_point: Some(vert),
            buffers: &[],
            compilation_options: Default::default(),
        },
        primitive: PrimitiveState {
            topology: if mesh {
                PrimitiveTopology::TriangleStrip
            } else {
                PrimitiveTopology::TriangleList
            },
            ..Default::default()
        },
        depth_stencil: None,
        multisample: Default::default(),
        fragment: Some(FragmentState {
            module,
            entry_point: Some(frag),
            compilation_options: Default::default(),
            targets: &[Some(ColorTargetState {
                format,
                blend: mesh.then_some(BlendState {
                    color: over,
                    alpha: over,
                }),
                write_mask: ColorWrites::ALL,
            })],
        }),
        multiview: None,
        cache: None,
    })
}
fn group(
    device: &Device,
    pipeline: &RenderPipeline,
    resources: &[(u32, BindingResource)],
) -> BindGroup {
    let entries: Vec<_> = resources
        .iter()
        .map(|(k, r)| BindGroupEntry {
            binding: *k,
            resource: r.clone(),
        })
        .collect();
    device.create_bind_group(&BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    })
}
pub fn texture(device: &Device, w: u32, h: u32, format: TextureFormat) -> Texture {
    device.create_texture(&TextureDescriptor {
        label: None,
        size: Extent3d {
            width: w,
            height: h,
            depth_or_array_layers: 1,
        },
        mip_level_count: 1,
        sample_count: 1,
        dimension: TextureDimension::D2,
        format,
        view_formats: &[],
        usage: TextureUsages::RENDER_ATTACHMENT
            | TextureUsages::TEXTURE_BINDING
            | TextureUsages::COPY_SRC,
    })
}
impl SpectralTide {
    pub fn new(d: &Device) -> Self {
        let hdr = if d.features().contains(Features::RG11B10UFLOAT_RENDERABLE) {
            TextureFormat::Rg11b10Ufloat
        } else {
            TextureFormat::Rgba16Float
        };
        let module = d.create_shader_module(include_wgsl!("tide.wgsl"));
        let film = pipeline(d, &module, "membrane", "thinfilm", hdr, true);
        let trace = pipeline(d, &module, "trace", "filament", hdr, true);
        let wires = pipeline(d, &module, "strand", "filament", hdr, true);
        let accents = pipeline(d, &module, "spark", "point_light", hdr, true);
        let downsample = pipeline(d, &module, "screen", "down", hdr, false);
        let diffuse = pipeline(d, &module, "screen", "diffuse", hdr, false);
        let compose = pipeline(d, &module, "screen", "finish", FORMAT, false);
        let scene = d.create_buffer(&BufferDescriptor {
            label: Some("Scene"),
            size: std::mem::size_of::<Scene>() as u64,
            usage: BufferUsages::UNIFORM | BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let music = d.create_buffer(&BufferDescriptor {
            label: Some("Spectra"),
            size: ((ROWS + 1) * BANDS * 4) as u64,
            usage: BufferUsages::STORAGE | BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let sampler = d.create_sampler(&SamplerDescriptor {
            mag_filter: FilterMode::Linear,
            min_filter: FilterMode::Linear,
            ..Default::default()
        });
        let points = d.create_buffer(&BufferDescriptor {
            label: Some("Shared filament geometry"),
            size: NODES as u64 * 32,
            usage: BufferUsages::STORAGE,
            mapped_at_creation: false,
        });
        let weave = d.create_compute_pipeline(&ComputePipelineDescriptor {
            label: Some("Spectrum to geometry"),
            layout: None,
            module: &module,
            entry_point: Some("weave"),
            compilation_options: Default::default(),
            cache: None,
        });
        let build = d.create_bind_group(&BindGroupDescriptor {
            label: Some("Weave"),
            layout: &weave.get_bind_group_layout(0),
            entries: &[
                BindGroupEntry {
                    binding: 0,
                    resource: scene.as_entire_binding(),
                },
                BindGroupEntry {
                    binding: 1,
                    resource: music.as_entire_binding(),
                },
                BindGroupEntry {
                    binding: 5,
                    resource: points.as_entire_binding(),
                },
            ],
        });
        let input = group(
            d,
            &wires,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let film_inputs = group(
            d,
            &film,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let trace_inputs = group(
            d,
            &trace,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let stars = group(
            d,
            &accents,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        Self {
            hdr,
            weave,
            build,
            wires,
            accents,
            stars,
            trace,
            trace_inputs,
            film,
            film_inputs,
            downsample,
            diffuse,
            compose,
            scene,
            music,
            input,
            sampler,
            targets: None,
        }
    }
    fn resize(&mut self, d: &Device, w: u32, h: u32) {
        let lines = texture(d, w, h, self.hdr).create_view(&Default::default());
        let light =
            texture(d, (w / 4).max(1), (h / 4).max(1), self.hdr).create_view(&Default::default());
        let veil =
            texture(d, (w / 6).max(1), (h / 6).max(1), self.hdr).create_view(&Default::default());
        let down = group(
            d,
            &self.downsample,
            &[
                (2, BindingResource::TextureView(&lines)),
                (3, BindingResource::Sampler(&self.sampler)),
            ],
        );
        let diffuse = group(
            d,
            &self.diffuse,
            &[
                (0, self.scene.as_entire_binding()),
                (3, BindingResource::Sampler(&self.sampler)),
                (4, BindingResource::TextureView(&light)),
            ],
        );
        let finish = group(
            d,
            &self.compose,
            &[
                (0, self.scene.as_entire_binding()),
                (2, BindingResource::TextureView(&lines)),
                (3, BindingResource::Sampler(&self.sampler)),
                (4, BindingResource::TextureView(&light)),
                (7, BindingResource::TextureView(&veil)),
            ],
        );
        self.targets = Some(Targets {
            size: (w, h),
            lines,
            light,
            down,
            veil,
            diffuse,
            finish,
        })
    }
}
fn render_pass<'a>(
    encoder: &'a mut CommandEncoder,
    target: &TextureView,
    label: &str,
) -> RenderPass<'a> {
    encoder.begin_render_pass(&RenderPassDescriptor {
        label: Some(label),
        color_attachments: &[Some(RenderPassColorAttachment {
            view: target,
            resolve_target: None,
            ops: Operations {
                load: LoadOp::Clear(Color::BLACK),
                store: StoreOp::Store,
            },
        })],
        depth_stencil_attachment: None,
        timestamp_writes: None,
        occlusion_query_set: None,
    })
}

impl Visual for SpectralTide {
    fn upload(&self, q: &Queue, m: &Music, f: &Frame) {
        let (w, h) = (f.width, f.height);
        let a = m.meter;
        let s = f.style;
        let activity = activity(m, f.time, s.motion);
        let scene = Scene {
            view: [w as f32, h as f32, f.time, activity.drive],
            spectrum: [a.bass, a.mid, a.treble, a.onset],
            transport: [m.next as f32, m.fraction, a.energy, s.motion],
            style: [s.curl, s.hue, s.bloom, s.trails],
            balance: activity.balance,
            path: activity.path,
            timbre: activity.timbre,
            passage: activity.passage,
        };
        q.write_buffer(&self.scene, 0, bytemuck::bytes_of(&scene));
        q.write_buffer(&self.music, 0, bytemuck::cast_slice(&m.spectrum));
        q.write_buffer(
            &self.music,
            (BANDS * 4) as u64,
            bytemuck::cast_slice(&m.history),
        );
    }

    fn encode(&mut self, d: &Device, encoder: &mut CommandEncoder, f: &Frame) {
        let size = (f.width, f.height);
        if self.targets.as_ref().map(|t| t.size) != Some(size) {
            self.resize(d, f.width, f.height);
        }
        let targets = self.targets.as_ref().unwrap();
        {
            let mut pass = encoder.begin_compute_pass(&ComputePassDescriptor {
                label: Some("Weave"),
                timestamp_writes: None,
            });
            pass.set_pipeline(&self.weave);
            pass.set_bind_group(0, &self.build, &[]);
            pass.dispatch_workgroups(NODES.div_ceil(64), 1, 1);
        }
        {
            let mut pass = render_pass(encoder, &targets.lines, "Spectral Tide");
            pass.set_pipeline(&self.film);
            pass.set_bind_group(0, &self.film_inputs, &[]);
            pass.draw(0..2 * (BANDS as u32 + 1), 0..ROW_COUNT - 2);

            // Far to near. The grid has two resolutions, plus 32 cross-lines.
            // The first row is drawn separately over the other light.
            pass.set_pipeline(&self.wires);
            pass.set_bind_group(0, &self.input, &[]);
            let overlaps = ROW_COUNT - 1;
            pass.draw(0..2 * (IRIS_STEPS + 1), 0..IRIS_ROWS);
            pass.draw(0..2 * (SEA_STEPS + 1), IRIS_ROWS..overlaps);
            pass.draw(0..2 * ROW_COUNT, overlaps..overlaps + LONGITUDES);

            pass.set_pipeline(&self.accents);
            pass.set_bind_group(0, &self.stars, &[]);
            pass.draw(0..4, 0..1350);
            pass.set_pipeline(&self.trace);
            pass.set_bind_group(0, &self.trace_inputs, &[]);
            pass.draw(0..2 * (SEA_STEPS * 4 + 1), 0..2);
        }
        for (label, target, pipe, bind) in [
            ("Gather", &targets.light, &self.downsample, &targets.down),
            ("Diffuse", &targets.veil, &self.diffuse, &targets.diffuse),
            ("Display", f.target, &self.compose, &targets.finish),
        ] {
            let mut pass = render_pass(encoder, target, label);
            pass.set_pipeline(pipe);
            pass.set_bind_group(0, bind, &[]);
            pass.draw(0..3, 0..1);
        }
    }
}
struct Activity {
    drive: f32,
    balance: [f32; 4],
    path: [f32; 4],
    timbre: [f32; 4],
    passage: [f32; 4],
}

fn smooth(a: f32, b: f32, x: f32) -> f32 {
    let v = ((x - a) / (b - a)).clamp(0., 1.);
    v * v * (3. - 2. * v)
}
// Large folds respond to a whole phrase. This rolling, tapered window
// drives the camera only. Row zero always comes from the newest FFT.
fn activity(m: &Music, time: f32, motion: f32) -> Activity {
    let a = m.meter;
    let mut sums = [0.; 3];
    let mut mass = 0.;
    let mut weighted = 0.;
    let mut weight = 0.;
    let mut variance = 0.;
    const WINDOW: usize = 124;
    for age in 0..WINDOW {
        let row = &m.history[(m.next + ROWS - 1 - age) % ROWS];
        let x = (age as f32 + m.fraction) / WINDOW as f32;
        let w = x * x * (1. - x).powi(4);
        weight += w;
        let mut row_mass = 0.;
        for (i, &b) in row.iter().enumerate().step_by(2) {
            let v = b * w;
            sums[if i < 38 {
                0
            } else if i < 96 {
                1
            } else {
                2
            }] += v;
            weighted += i as f32 * v;
            row_mass += b;
        }
        mass += row_mass * w;
        variance += row_mass * row_mass * w;
    }
    let mean = mass / weight;
    let flux = ((variance / weight - mean * mean).max(0.)).sqrt() / 64.;
    let centroid = (weighted + 32. * weight) / ((mass + 0.5 * weight) * 128.);
    let bass = (sums[0] / (19. * weight)).min(1.);
    let mid = (sums[1] / (29. * weight)).min(1.);
    let high = (sums[2] / (16. * weight)).min(1.);
    let body = (0.97 * bass + 0.80 * mid + 0.40 * high).min(1.);
    let air = 0.5 + 0.5 * (0.27 * time + 1.9 * centroid + 0.67).sin();
    let presence = smooth(0., 0.91, a.energy * 0.61 + body * 0.91);
    let drive = 1.19 - 0.33 * body;
    let flute = smooth(0.016, 0.39, high);
    let swell_low = smooth(0.18, 0.66, bass);
    let expanse = 0.28 * a.energy + 1.04 * body;
    let flow = 0.5 + 0.5 * (0.365 * time + 1.68 + 0.82 * (mid - bass)).cos();
    let swell = smooth(0.27, 0.677, expanse);
    let fold = smooth(0.15, 0.895, flow) * swell * motion;
    let crest = smooth(0.047, 0.663, expanse) * (0.48 + 0.52 * air) * motion;
    let swing = 0.5 + 0.5 * (time * 0.173 + 2.2 * centroid).sin();
    let wings = smooth(0.28, 0.84, 1. - swing) * swell * motion;
    let pearl = 0.5 + 0.5 * (time * 0.243 + 1.2 + bass * 1.7).cos();
    let edge = (a.onset * (0.11 + 0.89 * presence)).min(1.);
    let braid = smooth(-0.34, 0.71, (time * 0.184 + 0.74 + bass - mid).cos()) * motion;
    Activity {
        drive,
        balance: [
            centroid,
            body,
            (a.left - a.right) / (0.05 + a.left + a.right),
            presence,
        ],
        path: [
            (time * 0.31).sin() * motion,
            (time * 0.162 + 0.6).cos() * motion,
            fold,
            crest,
        ],
        timbre: [swell_low, mid, flute, smooth(0.012, 0.095, flux)],
        passage: [wings, pearl, edge, braid],
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stillness_and_reduced_motion_disable_large_folds() {
        let mut m = Music::default();
        for step in 0..120 {
            let still = activity(&m, step as f32, 1.);
            assert_eq!(still.balance[3], 0.);
            assert_eq!(still.path[2], 0.);
            assert_eq!(still.path[3], 0.);
            assert_eq!(still.passage[0], 0.);
        }
        m.meter.energy = 1.;
        m.history.fill([0.6; BANDS]);
        let reduced = activity(&m, 15., 0.);
        assert_eq!(reduced.path, [0.; 4]);
        assert_eq!(reduced.passage[0], 0.);
        assert_eq!(reduced.passage[3], 0.);
        assert!(reduced.balance[3] > 0.95 && reduced.drive > 0.8);
    }

    #[test]
    fn phrases_change_shape_without_clipping_the_drive() {
        let mut m = Music::default();
        m.meter.energy = 0.92;
        m.history.fill([0.42; BANDS]);
        let mut folds = vec![];
        for step in 0..3600 {
            let a = activity(&m, step as f32 / 60., 1.);
            assert!((0.85..=1.20).contains(&a.drive));
            assert!(a
                .path
                .iter()
                .chain(&a.passage)
                .all(|value| value.is_finite() && value.abs() <= 1.));
            folds.push(a.path[2]);
        }
        assert!(folds.iter().any(|&f| f > 0.98));
        assert!(folds.iter().any(|&f| f < 0.02));
        assert!(folds
            .windows(2)
            .all(|pair| (pair[1] - pair[0]).abs() < 0.008));
    }

    #[test]
    fn tonal_balance_controls_the_aperture_at_equal_levels() {
        let mut m = Music::default();
        m.meter.energy = 0.74;
        for row in m.history.iter_mut() {
            row[..38].fill(0.76);
        }
        let low = activity(&m, 14., 1.);
        for row in m.history.iter_mut() {
            row.fill(0.);
            row[96..].fill(0.76);
        }
        let high = activity(&m, 14., 1.);
        assert!(high.balance[0] > low.balance[0] + 0.5);
        assert!(high.timbre[2] > low.timbre[2] + 0.9);
        assert!(low.timbre[0] > high.timbre[0] + 0.9);
    }

    #[test]
    fn snapshots_reuse_storage_and_publish_the_latest_transient() {
        let mut src = Music::default();
        let mut dst = Music::default();
        let base = dst.history.as_ptr();
        src.meter.stamp = 12.34;
        src.meter.onset = 1.;
        src.spectrum[109] = 0.82;
        src.history[239][30] = 0.7;
        src.next = 0;
        dst.update_from(&src);
        assert_eq!(dst.history.as_ptr(), base);
        assert_eq!(dst.meter.stamp, 12.34);
        assert_eq!(dst.spectrum[109], 0.82);
        assert_eq!(dst.history[239][30], 0.7);
        assert!(activity(&dst, 0., 1.).passage[2] > 0.);
    }
}
