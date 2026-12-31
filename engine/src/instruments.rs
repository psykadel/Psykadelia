//! Foreground instruments. Compute a band or a point once, then share
//! it across the contour, the core and its reflections. Luminous strokes
//! go directly to the drawable. Only solid forms need a depth surface.
use super::{group, pipeline, shaders, texture, Design, Targets, FORMAT};
use wgpu::util::DeviceExt;
use wgpu::*;

use std::fmt::Write;
use std::ops::Range;

const SAMPLES_PER_PIXEL: u32 = 4;
const GLASS: TextureFormat = TextureFormat::Rgba8Unorm;
const DEPTH: TextureFormat = TextureFormat::Depth24Plus;

#[derive(Clone, Copy, Debug)]
pub(super) enum Layout {
    Fold,
    // One point per cross-section of a stroked curve, including both ends.
    Light { strokes: u32, steps: u32 },
    // One point per solid object. Adjacent rings share vertices.
    Solid { copies: u32, sides: u32, rings: u32 },
    // One connected surface. Compute a position at each grid vertex
    // so adjacent samples can determine the changing normal.
    Shell { sides: u32, rings: u32 },
    // A luminous particle at each sample of a field or a time history.
    Dust { columns: u32, rows: u32 },
}

impl Design {
    pub(super) fn layout(self) -> Layout {
        use Layout::*;
        match self {
            Self::Tide => Fold,
            Self::Quicksilver => Solid {
                copies: 91,
                sides: 64,
                rings: 12,
            },
            Self::Oscillon => Light {
                strokes: 23,
                steps: 512,
            },
            Self::Nacre => Solid {
                copies: 2 * 65,
                sides: 24,
                rings: 16,
            },
            Self::Pinion => Solid {
                copies: 2 * 38,
                sides: 12,
                rings: 10,
            },
            Self::Carillon => Solid {
                copies: 3 * 41,
                sides: 16,
                rings: 12,
            },
            Self::Vectorscope => Light {
                strokes: 12,
                steps: 255,
            },
            Self::Guilloche => Light {
                strokes: 19,
                steps: 576,
            },
            Self::Waterfall => Light {
                strokes: 43,
                steps: 256,
            },
            Self::Hyperspace => Light {
                strokes: 29,
                steps: 384,
            },
            Self::Aeolian => Light {
                strokes: 97,
                steps: 112,
            },
            Self::Mobius => Shell {
                sides: 32,
                rings: 321,
            },
            Self::Overtone => Shell {
                sides: 144,
                rings: 81,
            },
            Self::Lodestone => Shell {
                sides: 56,
                rings: 201,
            },
            Self::Fountain => Dust {
                columns: crate::analysis::BANDS as u32,
                rows: 89,
            },
            Self::Cymatics => Dust {
                columns: 108,
                rows: 108,
            },
            Self::Pinwheel => Dust {
                columns: 160,
                rows: 72,
            },
            Self::Starlings => Dust {
                columns: 128,
                rows: 88,
            },
            Self::Gimbal => Solid {
                copies: 18,
                sides: 108,
                rings: 17,
            },
            Self::Quartz => Solid {
                copies: 2 * 57,
                sides: 12,
                rings: 9,
            },
            Self::Volta => Light {
                strokes: 49,
                steps: 240,
            },
            Self::Cursive => Light {
                strokes: 7,
                steps: 1440,
            },
            Self::Compression => Shell {
                sides: 16,
                rings: 721,
            },
            Self::Tesseract => Light {
                strokes: 3 * 32,
                steps: 104,
            },
            Self::Skyline => Solid {
                copies: 33 * 17,
                sides: 8,
                rings: 5,
            },
            Self::Ruff => Shell {
                sides: 288,
                rings: 40,
            },
            Self::Kresling => Solid {
                copies: 14,
                sides: 4 * 9,
                rings: 2,
            },
            Self::Moire => Dust {
                columns: 2 * 81,
                rows: 71,
            },
            Self::Aurelia => Light {
                strokes: 96,
                steps: 120,
            },
            Self::Cylinder => Solid {
                // 32 sectors, a bridge and a comb of 57 teeth.
                // Each tooth reads one track of 20 revolving pins.
                copies: 32 + 1 + 57 * 21,
                sides: 8,
                rings: 6,
            },
            Self::Eversion => Dust {
                columns: 128,
                rows: 92,
            },
        }
    }

    fn points(self) -> u32 {
        match self.layout() {
            Layout::Fold => 0,
            Layout::Light { strokes, steps } => strokes * (steps + 1),
            Layout::Solid { copies, .. } => copies,
            Layout::Shell { sides, rings } => sides * rings,
            Layout::Dust { columns, rows } => columns * rows,
        }
    }
}

// Keep the draw, the compute grid, and the WGSL indexing in agreement.
pub(super) fn declarations() -> String {
    let mut code = String::new();
    for design in Design::ALTERNATES {
        let name = format!("{design:?}").to_uppercase();
        let id = design as u8;
        writeln!(code, "const {name} = {id}u;").unwrap();
        writeln!(code, "const {name}_COUNT = {}u;", design.points()).unwrap();
        match design.layout() {
            Layout::Fold => unreachable!(),
            Layout::Solid { sides, rings, .. } | Layout::Shell { sides, rings } => {
                writeln!(code, "const {name}_SIDES = {sides}u;").unwrap();
                writeln!(code, "const {name}_RINGS = {rings}u;").unwrap();
            }
            Layout::Light { strokes, steps } => {
                writeln!(code, "const {name}_STROKES = {strokes}u;").unwrap();
                writeln!(code, "const {name}_STEPS = {steps}u;").unwrap();
            }
            Layout::Dust { columns, rows } => {
                writeln!(code, "const {name}_COLUMNS = {columns}u;").unwrap();
                writeln!(code, "const {name}_ROWS = {rows}u;").unwrap();
            }
        }
        // One small entry point per geometry. The linker follows direct
        // calls, so a single disc never pays for the other 29 instruments.
        let stem = name.to_ascii_lowercase();
        let suffix = match design.layout() {
            Layout::Solid { .. } => "Band",
            Layout::Shell { .. } => "Point",
            _ => "",
        };
        writeln!(code, "@compute @workgroup_size(64) fn play{design:?}(@builtin(global_invocation_id) id:vec3u) {{
            if id.x < {name}_COUNT {{ scorePoints[id.x] = {stem}{suffix}(id.x); }}
        }}").unwrap();
        let surface = match design.layout() {
            Layout::Solid { .. } => format!("{stem}Lathe(id,band)"),
            Layout::Shell { .. } => format!(
                "shellVertex(id,{name}_SIDES,{name}_RINGS,{})",
                design == Design::Mobius
            ),
            _ => continue,
        };
        writeln!(code, "@vertex fn shape{design:?}(@builtin(vertex_index) id:u32,@builtin(instance_index) band:u32)->Mirror {{
            return {surface};
        }}
        @fragment fn shade{design:?}(m:Mirror)->@location(0) vec4f {{
            let normal=normalize(m.normal);
            let metal=soloReflection(m.point,normal,m.light.rgb);
            return {stem}Finish(m,normal,metal);
        }}").unwrap();
    }
    code
}

struct Part {
    conduct: ComputePipeline,
    surface: Option<(RenderPipeline, Range<u32>)>,
}

pub(super) struct Pipelines {
    parts: Vec<Part>,
    input: BindGroup,
    pub(super) notes: Buffer,
    faces: BindGroupLayout,
    indices: Buffer,
    project: RenderPipeline,
    trails: RenderPipeline,
    strand: BindGroup,
    dust: RenderPipeline,
    particles: BindGroup,
}

pub(super) struct Stage {
    color: TextureView,
    depth: TextureView,
    output: TextureView,
    faces: BindGroup,
    plate: BindGroup,
}

pub(super) fn revolutions(sides: u32, height: u32) -> Vec<u16> {
    assert!(sides >= 3 && height >= 2 && sides * height <= u16::MAX as u32);
    let mut indices = Vec::with_capacity((6 * sides * (height - 1)) as usize);
    for y in 0..height - 1 {
        for i in 0..sides {
            let a = (y * sides + i) as u16;
            let b = (y * sides + (i + 1) % sides) as u16;
            let c = a + sides as u16;
            let d = b + sides as u16;
            indices.extend_from_slice(&[a, b, c, b, d, c]);
        }
    }
    indices
}

// All variants share the same buffers and textures, including across
// a resize. Implicit layouts would tie a bind group to one pipeline.
fn layouts(d: &Device, surface: bool) -> (BindGroupLayout, PipelineLayout) {
    let visibility = if surface {
        ShaderStages::VERTEX_FRAGMENT
    } else {
        ShaderStages::COMPUTE
    };
    let resource = |binding, ty, visibility| BindGroupLayoutEntry {
        binding,
        ty,
        visibility,
        count: None,
    };
    let buffer = |ty| BindingType::Buffer {
        ty,
        has_dynamic_offset: false,
        min_binding_size: None,
    };
    let uniform = resource(0, buffer(BufferBindingType::Uniform), visibility);
    let storage = |read_only| buffer(BufferBindingType::Storage { read_only });
    let image = |binding| {
        resource(
            binding,
            BindingType::Texture {
                sample_type: TextureSampleType::Float { filterable: true },
                view_dimension: TextureViewDimension::D2,
                multisampled: false,
            },
            ShaderStages::FRAGMENT,
        )
    };
    let label = Some(if surface {
        "Spectroscope surfaces"
    } else {
        "Spectroscope notes"
    });
    let bind = |entries: &[BindGroupLayoutEntry]| {
        d.create_bind_group_layout(&BindGroupLayoutDescriptor { label, entries })
    };
    let bindings = if surface {
        bind(&[
            uniform,
            image(2),
            resource(
                3,
                BindingType::Sampler(SamplerBindingType::Filtering),
                ShaderStages::FRAGMENT,
            ),
            image(4),
            resource(17, storage(true), ShaderStages::VERTEX),
        ])
    } else {
        bind(&[
            uniform,
            resource(1, storage(true), visibility),
            resource(16, storage(false), visibility),
        ])
    };
    let layout = d.create_pipeline_layout(&PipelineLayoutDescriptor {
        label,
        bind_group_layouts: &[&bindings],
        push_constant_ranges: &[],
    });
    (bindings, layout)
}

fn metal(
    d: &Device,
    stages: &shaders::Stages,
    layout: &PipelineLayout,
    design: Design,
) -> RenderPipeline {
    let vertex = format!("shape{design:?}");
    let fragment = format!("shade{design:?}");
    d.create_render_pipeline(&RenderPipelineDescriptor {
        label: Some(&fragment),
        layout: Some(layout),
        vertex: VertexState {
            module: &stages[&vertex],
            entry_point: Some(&vertex),
            buffers: &[],
            compilation_options: Default::default(),
        },
        primitive: PrimitiveState::default(),
        depth_stencil: Some(DepthStencilState {
            format: DEPTH,
            depth_write_enabled: true,
            depth_compare: CompareFunction::Less,
            stencil: StencilState::default(),
            bias: DepthBiasState::default(),
        }),
        multisample: MultisampleState {
            count: SAMPLES_PER_PIXEL,
            ..Default::default()
        },
        fragment: Some(FragmentState {
            module: &stages[&fragment],
            entry_point: Some(&fragment),
            compilation_options: Default::default(),
            targets: &[Some(ColorTargetState {
                format: GLASS,
                blend: None,
                write_mask: ColorWrites::ALL,
            })],
        }),
        multiview: None,
        cache: None,
    })
}

impl Pipelines {
    pub fn new(d: &Device, stages: &shaders::Stages, scene: &Buffer, music: &Buffer) -> Self {
        let (controls, compute) = layouts(d, false);
        let (faces, material) = layouts(d, true);
        // Three vec4s per note in instruments.wgsl. The designs
        // never share a frame, even on an interrupted entrance.
        let capacity = Design::ALTERNATES
            .into_iter()
            .map(Design::points)
            .max()
            .unwrap();
        let notes = d.create_buffer(&BufferDescriptor {
            label: Some("Spectroscope points"),
            size: u64::from(capacity) * 48,
            usage: if cfg!(test) {
                BufferUsages::STORAGE | BufferUsages::COPY_SRC
            } else {
                BufferUsages::STORAGE
            },
            mapped_at_creation: false,
        });
        let input = d.create_bind_group(&BindGroupDescriptor {
            label: Some("Spectroscope controls"),
            layout: &controls,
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
                    binding: 16,
                    resource: notes.as_entire_binding(),
                },
            ],
        });
        let mut data = Vec::new();
        let mut parts = Vec::with_capacity(Design::ALTERNATES.len());
        for design in Design::ALTERNATES {
            assert_eq!(parts.len() + 1, design as usize);
            let entry = format!("play{design:?}");
            let conduct = d.create_compute_pipeline(&ComputePipelineDescriptor {
                label: Some(&entry),
                layout: Some(&compute),
                module: &stages[&entry],
                entry_point: Some(&entry),
                compilation_options: Default::default(),
                cache: None,
            });
            let surface = match design.layout() {
                Layout::Solid { sides, rings, .. } | Layout::Shell { sides, rings } => {
                    let start = data.len() as u32;
                    data.extend(revolutions(sides, rings));
                    Some((
                        metal(d, stages, &material, design),
                        start..data.len() as u32,
                    ))
                }
                _ => None,
            };
            parts.push(Part { conduct, surface });
        }
        let indices = d.create_buffer_init(&util::BufferInitDescriptor {
            label: Some("Turned profiles"),
            contents: bytemuck::cast_slice(&data),
            usage: BufferUsages::INDEX,
        });
        let project = pipeline(d, stages, "glassPane", "silver", FORMAT, true, None);
        let trails = pipeline(d, stages, "beamPath", "traceGlow", FORMAT, true, None);
        let dust = pipeline(d, stages, "dustPoint", "dustGlow", FORMAT, true, None);
        let points = [
            (0, scene.as_entire_binding()),
            (17, notes.as_entire_binding()),
        ];
        let strand = group(d, &trails, &points);
        let particles = group(d, &dust, &points);
        Self {
            parts,
            input,
            notes,
            faces,
            indices,
            project,
            trails,
            strand,
            dust,
            particles,
        }
    }

    pub fn prepare(&self, encoder: &mut CommandEncoder, design: Design) {
        let count = design.points();
        if count == 0 {
            return;
        }
        let mut pass = encoder.begin_compute_pass(&ComputePassDescriptor {
            label: Some("Play spectroscope"),
            timestamp_writes: None,
        });
        pass.set_pipeline(&self.parts[design as usize - 1].conduct);
        pass.set_bind_group(0, &self.input, &[]);
        pass.dispatch_workgroups(count.div_ceil(64), 1, 1);
    }

    fn make_stage(
        &self,
        d: &Device,
        targets: &Targets,
        scene: &Buffer,
        sampler: &Sampler,
    ) -> Stage {
        let (w, h) = targets.size;
        let scale = (1_650_000. / (w as f32 * h as f32)).sqrt().min(1.);
        let width = (w as f32 * scale).round().max(1.) as u32;
        let height = (h as f32 * scale).round().max(1.) as u32;
        let view = |label, format| {
            d.create_texture(&TextureDescriptor {
                label: Some(label),
                size: Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
                format,
                mip_level_count: 1,
                sample_count: SAMPLES_PER_PIXEL,
                dimension: TextureDimension::D2,
                view_formats: &[],
                usage: TextureUsages::RENDER_ATTACHMENT,
            })
            .create_view(&Default::default())
        };
        let color = view("Polished light", GLASS);
        let depth = view("Spectroscope depth", DEPTH);
        let output = texture(d, width, height, GLASS).create_view(&Default::default());
        let faces = d.create_bind_group(&BindGroupDescriptor {
            label: Some("Spectroscope surfaces"),
            layout: &self.faces,
            entries: &[
                BindGroupEntry {
                    binding: 0,
                    resource: scene.as_entire_binding(),
                },
                BindGroupEntry {
                    binding: 2,
                    resource: BindingResource::TextureView(&targets.deep),
                },
                BindGroupEntry {
                    binding: 3,
                    resource: BindingResource::Sampler(sampler),
                },
                BindGroupEntry {
                    binding: 4,
                    resource: BindingResource::TextureView(&targets.light),
                },
                BindGroupEntry {
                    binding: 17,
                    resource: self.notes.as_entire_binding(),
                },
            ],
        });
        let plate = group(
            d,
            &self.project,
            &[
                (0, scene.as_entire_binding()),
                (2, BindingResource::TextureView(&output)),
                (3, BindingResource::Sampler(sampler)),
            ],
        );
        Stage {
            color,
            depth,
            output,
            faces,
            plate,
        }
    }

    pub fn shade(
        &self,
        d: &Device,
        encoder: &mut CommandEncoder,
        design: Design,
        targets: &mut Targets,
        scene: &Buffer,
        sampler: &Sampler,
    ) {
        let copies = match design.layout() {
            Layout::Solid { copies, .. } => copies,
            Layout::Shell { .. } => 1,
            _ => return,
        };
        if targets.stage.is_none() {
            targets.stage = Some(self.make_stage(d, targets, scene, sampler));
        }
        let stage = targets.stage.as_ref().unwrap();
        let mut pass = encoder.begin_render_pass(&RenderPassDescriptor {
            label: Some("Spectroscope reflections"),
            color_attachments: &[Some(RenderPassColorAttachment {
                view: &stage.color,
                resolve_target: Some(&stage.output),
                ops: Operations {
                    load: LoadOp::Clear(Color::TRANSPARENT),
                    store: StoreOp::Discard,
                },
            })],
            depth_stencil_attachment: Some(RenderPassDepthStencilAttachment {
                view: &stage.depth,
                depth_ops: Some(Operations {
                    load: LoadOp::Clear(1.),
                    store: StoreOp::Discard,
                }),
                stencil_ops: None,
            }),
            timestamp_writes: None,
            occlusion_query_set: None,
        });
        let (pipeline, indices) = self.parts[design as usize - 1].surface.as_ref().unwrap();
        pass.set_pipeline(pipeline);
        pass.set_bind_group(0, &stage.faces, &[]);
        pass.set_index_buffer(self.indices.slice(..), IndexFormat::Uint16);
        pass.draw_indexed(indices.clone(), 0, 0..copies);
    }

    pub fn present(&self, pass: &mut RenderPass, design: Design, targets: &Targets) {
        match design.layout() {
            Layout::Fold => {}
            Layout::Solid { .. } | Layout::Shell { .. } => {
                let stage = targets.stage.as_ref().unwrap();
                pass.set_pipeline(&self.project);
                pass.set_bind_group(0, &stage.plate, &[]);
                pass.draw(0..4, 0..1);
            }
            Layout::Light { strokes, steps } => {
                pass.set_pipeline(&self.trails);
                pass.set_bind_group(0, &self.strand, &[]);
                // Four broad paths use every eighth sample. They share
                // the existing line draw and need no extra render target.
                let halo = if design == Design::Oscillon {
                    debug_assert!(strokes > 18 && steps % 8 == 0);
                    4 * (steps / 8)
                } else {
                    0
                };
                pass.draw(0..4, 0..halo + strokes * steps);
            }
            Layout::Dust { .. } => {
                pass.set_pipeline(&self.dust);
                pass.set_bind_group(0, &self.particles, &[]);
                pass.draw(0..4, 0..design.points());
            }
        }
    }
}

#[cfg(test)]
impl super::SpectralTide {
    // Read back exactly the controls consumed by the draw. A row of
    // NaNs, an open seam, or an uninitialised note can hide in a busy image.
    pub(crate) fn instrument_geometry(
        &self,
        d: &Device,
        queue: &Queue,
        design: Design,
    ) -> Vec<[f32; 12]> {
        let n = Self::read_points(d, queue, &self.instruments.notes, design.points() as usize);
        for (i, p) in n.iter().enumerate() {
            assert!(p.iter().all(|v| v.is_finite()), "{design:?} {i}: {p:?}");
            assert!(
                (-5.79..3.04).contains(&p[2]),
                "{design:?} {i}: depth {}",
                p[2]
            );
            assert!(p.iter().any(|&v| v != 0.), "{design:?} {i}: empty point");
        }
        let joined = |a: usize, b: usize| {
            for k in 0..3 {
                assert!(
                    (n[a][k] - n[b][k]).abs() < 1e-4,
                    "{design:?} open at {a}, {b}"
                );
            }
        };
        match design.layout() {
            Layout::Solid { .. } if design == Design::Kresling => {
                // A pair shares one turning waist. Its two outer rings
                // align with the neighbouring tiers and the two lids.
                let tiers = n[1..n.len() - 1].chunks_exact(2);
                assert!(tiers.remainder().is_empty());
                let mut y = n[0][0];
                for pair in tiers {
                    let [lower, upper] = pair else { unreachable!() };
                    assert_eq!(lower, upper);
                    let [base, mid, top, twist, ..] = *lower;
                    assert!((base - y).abs() < 1e-5 && base < mid && mid < top);
                    assert!((top + base - 2. * mid).abs() < 1e-5);
                    let chord = 2. * lower[8] * (twist * 0.5).sin();
                    let rib = chord.hypot(mid - base);
                    assert!((rib - 0.289).abs() < 1e-4, "stretched fold {rib}");
                    y = top;
                }
                assert!((n.last().unwrap()[2] - y).abs() < 1e-5);
            }
            Layout::Shell { sides, .. } => {
                let width = sides as usize;
                let end = n.len() - width;
                for i in 0..width {
                    if design == Design::Mobius {
                        joined((i + width / 2) % width, end + i);
                    } else {
                        joined(0, i);
                        joined(end, end + i);
                    }
                }
            }
            Layout::Light { steps, .. } if design == Design::Aurelia => {
                let steps = steps as usize;
                let stride = steps + 1;
                // Each horizontal hoop closes. All 40 ribs and every
                // fourth tentacle share exact vertices on the outer lip.
                let rim = 47 * stride;
                for ring in 40..48 {
                    joined(ring * stride, ring * stride + steps);
                }
                for rib in 0..40 {
                    joined(rib * stride + steps, rim + rib * steps / 40);
                }
                for root in (0..32).step_by(4) {
                    joined((48 + root) * stride, rim + root * steps / 32);
                }
            }
            Layout::Light { steps, strokes } if design == Design::Tesseract => {
                // Each of the 16 corners joins four edges, each with
                // a bright spine and two independently bending filaments.
                let mut corners = [None; 16];
                let mut degree = [0; 16];
                let stride = steps as usize + 1;
                for strand in 0..strokes as usize {
                    let edge = strand % 32;
                    let axis = 1usize << (edge / 8);
                    let k = edge % 8;
                    let a = k % axis + (k / axis) * (2 * axis);
                    let start = strand * stride;
                    for (vertex, index) in [(a, start), (a + axis, start + stride - 1)] {
                        if let Some(first) = corners[vertex] {
                            joined(first, index);
                        } else {
                            corners[vertex] = Some(index);
                        }
                        degree[vertex] += 1;
                    }
                }
                assert_eq!(degree, [12; 16]);
            }
            Layout::Light { steps, .. }
                if matches!(
                    design,
                    Design::Oscillon | Design::Guilloche | Design::Hyperspace
                ) =>
            {
                let last = steps as usize;
                for i in (0..n.len()).step_by(last + 1) {
                    joined(i, i + last);
                }
            }
            _ => {}
        }
        n
    }
}
