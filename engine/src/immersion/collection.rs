//! A single painting and a single set of note positions feed both eyes.
//! The Windows artwork worker builds this on the headset's device, never
//! on the OpenXR frame thread. No surface, compositor copy or CPU readback.
use crate::gpu::{self, instruments::Layout, shaders, Design, Frame, Music, SpectralTide, Style};
use std::fmt::Write;
use wgpu::{util::DeviceExt, *};

pub(crate) struct Collection {
    player: SpectralTide,
    clock: gpu::currents::Clock,
    clear_trace: bool,
    painting: TextureView,
    solo: TextureView,
    relief: RenderPipeline,
    relief_groups: [[BindGroup; 2]; 2],
    voices: Vec<Voice>,
    controls: BindGroup,
    eyes: [BindGroup; 2],
}

struct Voice {
    draw: RenderPipeline,
    index: Option<Buffer>,
    vertices: u32,
    copies: u32,
}

fn shader(d: &Device, source: &str, entry: &str) -> shaders::Stages {
    let mut module = naga::front::wgsl::parse_str(source)
        .unwrap_or_else(|e| panic!("{}", e.emit_to_string(source)));
    module.entry_points.retain(|e| e.name.starts_with(entry));
    shaders::link(module)
        .map(|(name, stage)| {
            let shader = d.create_shader_module(ShaderModuleDescriptor {
                label: Some(&name),
                source: ShaderSource::Naga(std::borrow::Cow::Owned(stage)),
            });
            (name, shader)
        })
        .collect()
}

fn program(
    d: &Device,
    format: TextureFormat,
    stages: &shaders::Stages,
    layout: Option<&PipelineLayout>,
    vertex: &str,
    fragment: &str,
    solid: bool,
) -> RenderPipeline {
    d.create_render_pipeline(&RenderPipelineDescriptor {
        label: Some(vertex),
        layout,
        vertex: VertexState {
            module: &stages[vertex],
            entry_point: Some(vertex),
            buffers: &[],
            compilation_options: Default::default(),
        },
        fragment: Some(FragmentState {
            module: &stages[fragment],
            entry_point: Some(fragment),
            targets: &[Some(ColorTargetState {
                format,
                blend: Some(if solid || fragment == "vrPigment" {
                    BlendState::ALPHA_BLENDING
                } else {
                    BlendState {
                        color: BlendComponent {
                            src_factor: BlendFactor::SrcAlpha,
                            dst_factor: BlendFactor::One,
                            operation: BlendOperation::Add,
                        },
                        alpha: BlendComponent::OVER,
                    }
                }),
                write_mask: ColorWrites::ALL,
            })],
            compilation_options: Default::default(),
        }),
        primitive: Default::default(),
        depth_stencil: Some(DepthStencilState {
            format: TextureFormat::Depth32Float,
            depth_write_enabled: solid,
            depth_compare: CompareFunction::LessEqual,
            stencil: Default::default(),
            bias: Default::default(),
        }),
        multisample: Default::default(),
        multiview: None,
        cache: None,
    })
}

// Preserve the exact original lathe and shell profiles. The native
// projections are discarded before the OpenXR eye projection is applied.
fn notes_source() -> String {
    let mut source = gpu::shader_source();
    source.push_str(include_str!("response.wgsl"));
    source.push_str(include_str!("resonance.wgsl"));
    source.push_str(include_str!("gallery.wgsl"));
    source.push_str(include_str!("orchestra.wgsl"));
    for design in Design::ALTERNATES {
        let (shape, count) = match design.layout() {
            Layout::Solid { copies, .. } => (
                format!(
                    "{}Lathe(id, serial%{copies}u)",
                    format!("{design:?}").to_lowercase()
                ),
                copies,
            ),
            Layout::Shell { sides, rings } => (
                format!(
                    "shellVertex(id,{sides}u,{rings}u,{})",
                    design == Design::Mobius
                ),
                1,
            ),
            _ => continue,
        };
        let finish = format!("{design:?}").to_ascii_lowercase();
        writeln!(source,"@vertex fn vr{design:?}(@builtin(vertex_index) id:u32,@builtin(instance_index) serial:u32)->ConcertNote {{
            return vrSurface({shape},serial/{count}u);
        }}
        @fragment fn vrLight{design:?}(x:ConcertNote)->@location(0) vec4f {{
            let material=vrMaterial(x);
            let colour={finish}Finish(material,material.normal,vrReflection(x));
            let clear=smoothstep(1.01,1.84,length(viewer.listener.xyz-x.position));
            if clear<.002 {{discard;}}
            return vec4f(viewer.eye.w*colour.rgb,clear);
        }}").unwrap();
    }
    source
}

const SIZE: (u32, u32) = (800, 500);
impl Collection {
    pub(crate) fn new(
        d: &Device,
        q: &Queue,
        uniforms: &[Buffer; 2],
        format: TextureFormat,
        ready: impl Fn() -> bool + Sync,
    ) -> Option<Self> {
        let player = SpectralTide::build_layers(d, q, &ready, false)?;
        let material =
            |format| gpu::texture(d, SIZE.0, SIZE.1, format).create_view(&Default::default());
        let painting = material(player.hdr);
        let solo = material(gpu::FORMAT);
        let stages = shader(
            d,
            concat!(
                include_str!("response.wgsl"),
                include_str!("resonance.wgsl"),
                include_str!("relief.wgsl")
            ),
            "vr",
        );
        let relief = program(d, format, &stages, None, "vrRelief", "vrPigment", false);
        let relief_groups = [&painting, &solo].map(|image| {
            std::array::from_fn(|i| {
                gpu::group(
                    d,
                    &relief,
                    &[
                        (0, uniforms[i].as_entire_binding()),
                        (1, BindingResource::TextureView(image)),
                        (2, BindingResource::Sampler(&player.sampler)),
                    ],
                )
            })
        });
        if !ready() {
            return None;
        }
        let stages = shader(d, &notes_source(), "vr");
        let binding = |binding, ty| BindGroupLayoutEntry {
            binding,
            visibility: ShaderStages::VERTEX_FRAGMENT,
            ty: BindingType::Buffer {
                ty,
                has_dynamic_offset: false,
                min_binding_size: None,
            },
            count: None,
        };
        let uniform = binding(0, BufferBindingType::Uniform);
        let storage = |i| binding(i, BufferBindingType::Storage { read_only: true });
        let score = d.create_bind_group_layout(&BindGroupLayoutDescriptor {
            label: None,
            entries: &[
                uniform.clone(),
                storage(1),
                BindGroupLayoutEntry {
                    binding: 2,
                    visibility: ShaderStages::FRAGMENT,
                    ty: BindingType::Texture {
                        sample_type: TextureSampleType::Float { filterable: true },
                        view_dimension: TextureViewDimension::D2,
                        multisampled: false,
                    },
                    count: None,
                },
                BindGroupLayoutEntry {
                    binding: 3,
                    visibility: ShaderStages::FRAGMENT,
                    ty: BindingType::Sampler(SamplerBindingType::Filtering),
                    count: None,
                },
                storage(6),
                storage(17),
            ],
        });
        let eye = d.create_bind_group_layout(&BindGroupLayoutDescriptor {
            label: None,
            entries: &[uniform],
        });
        let layout = d.create_pipeline_layout(&PipelineLayoutDescriptor {
            label: None,
            bind_group_layouts: &[&score, &eye],
            push_constant_ranges: &[],
        });
        fn entry(binding: u32, buffer: &Buffer) -> BindGroupEntry<'_> {
            BindGroupEntry {
                binding,
                resource: buffer.as_entire_binding(),
            }
        }
        let controls = d.create_bind_group(&BindGroupDescriptor {
            label: None,
            layout: &score,
            entries: &[
                entry(0, &player.scene),
                entry(1, &player.music),
                BindGroupEntry {
                    binding: 2,
                    resource: BindingResource::TextureView(&painting),
                },
                BindGroupEntry {
                    binding: 3,
                    resource: BindingResource::Sampler(&player.sampler),
                },
                entry(6, &player.points),
                entry(17, &player.instruments.notes),
            ],
        });
        let eyes = std::array::from_fn(|i| {
            d.create_bind_group(&BindGroupDescriptor {
                label: None,
                layout: &eye,
                entries: &[entry(0, &uniforms[i])],
            })
        });
        let light = program(
            d,
            format,
            &stages,
            Some(&layout),
            "vrTrace",
            "vrGlow",
            false,
        );
        let dust = program(d, format, &stages, Some(&layout), "vrDust", "vrGlow", false);
        let mut voices = Vec::new();
        for design in std::iter::once(Design::Tide).chain(Design::ALTERNATES) {
            if !ready() {
                return None;
            }
            let surface = |sides, rings, copies| {
                let data = gpu::instruments::revolutions(sides, rings);
                Voice {
                    draw: program(
                        d,
                        format,
                        &stages,
                        Some(&layout),
                        &format!("vr{design:?}"),
                        &format!("vrLight{design:?}"),
                        true,
                    ),
                    index: Some(d.create_buffer_init(&util::BufferInitDescriptor {
                        label: Some("Spatial instrument"),
                        contents: bytemuck::cast_slice(&data),
                        usage: BufferUsages::INDEX,
                    })),
                    vertices: data.len() as u32,
                    copies: copies * 2,
                }
            };
            let voice = match design.layout() {
                Layout::Fold => Voice {
                    draw: program(d, format, &stages, Some(&layout), "vrSea", "vrGlow", false),
                    index: None,
                    vertices: 6,
                    copies: gpu::SEA_STEPS * gpu::SEA_ROWS,
                },
                Layout::Light { strokes, steps } => Voice {
                    draw: light.clone(),
                    index: None,
                    vertices: 6,
                    copies: 2 * strokes * steps,
                },
                Layout::Dust { columns, rows } => Voice {
                    draw: dust.clone(),
                    index: None,
                    vertices: 6,
                    copies: 2 * columns * rows,
                },
                Layout::Solid {
                    copies,
                    sides,
                    rings,
                } => surface(sides, rings, copies),
                Layout::Shell { sides, rings } => surface(sides, rings, 1),
            };
            assert_eq!(voices.len(), design as usize);
            voices.push(voice);
        }
        Some(Self {
            player,
            clock: Default::default(),
            clear_trace: false,
            painting,
            solo,
            relief,
            relief_groups,
            voices,
            controls,
            eyes,
        })
    }

    pub(crate) fn prepare(
        &mut self,
        d: &Device,
        q: &Queue,
        cmd: &mut CommandEncoder,
        m: &Music,
        time: f32,
        motion: f32,
    ) -> Option<Vec<u32>> {
        let player = &mut self.player;
        let frame = Frame {
            width: SIZE.0,
            height: SIZE.1,
            time,
            target: &self.solo,
            style: Style::default(),
        };
        // Only authored world and Special passes. No simulated desktop
        // camera, recoil, screen-space feedback or final desktop compositing.
        self.clock.advance(m, frame.style, time);
        let mut scene = gpu::scene_snapshot(m, &frame, Default::default(), None);
        scene.camera = [0.; 4];
        scene.pressure = [[0.; 4]; 3];
        scene.flight = [0.; 4];
        scene.descent = [0.; 4];
        scene.framing = [0., 0., 1., 1.];
        // Keep the selected painting even when Windows motion is disabled.
        scene.transport[3] = motion;
        scene.orbit[0] *= motion;
        scene.orbit[1] *= motion;
        scene.kit = scene.kit.map(|v| v * motion);
        scene.solo = m.journey.instrument.uniform(self.clock.trace_step);
        let relief = player.upload_snapshot(q, m, scene, frame.style.motion);
        if let Some(cue) = m.journey.special {
            player.specials.prepare(
                cue.kind,
                d,
                cmd,
                SIZE,
                gpu::specials::Inputs {
                    scene: &player.scene,
                    music: &player.music,
                    sampler: &player.sampler,
                    materials: &player.materials,
                    hdr: player.hdr,
                    downsample: &player.downsample,
                },
            );
            let mut pass = gpu::render_pass(
                cmd,
                &self.solo,
                "Spatial Special",
                #[cfg(test)]
                &None,
            );
            player.specials.present(cue.kind, &mut pass);
            return relief;
        }
        player.specials.release();
        let id = scene.chapter[0] as u32;
        let design = m.journey.instrument.design;
        let sheet = matches!(id, 7 | 9 | 35 | 42);
        if sheet || design == Design::Tide {
            let mut pass = cmd.begin_compute_pass(&Default::default());
            pass.set_pipeline(&player.weave[0]);
            pass.set_bind_group(0, &player.build[0], &[]);
            pass.dispatch_workgroups(gpu::SHEET_NODES.div_ceil(64), 1, 1);
        }
        player.instruments.prepare(cmd, design);
        // A sculpture has its own stereo pass. Only the procedural trace
        // paintings need a projected layer. Clear it for real mesh scenes.
        if super::has_sculpture(m.journey.current) {
            if self.clear_trace {
                player.models.clear_projection(cmd);
            }
            self.clear_trace = false;
        } else {
            player.models.paint(cmd, [id; 2]);
            self.clear_trace = true;
        }
        let mut pass = gpu::render_pass(
            cmd,
            &self.painting,
            "Spatial pigment",
            #[cfg(test)]
            &None,
        );
        pass.set_pipeline(&player.worlds[id as usize]);
        pass.set_bind_group(0, &player.materials, &[]);
        pass.draw(0..3, id..id + 1);
        if sheet {
            pass.set_pipeline(&player.film);
            pass.set_bind_group(0, &player.film_inputs, &[]);
            pass.draw(0..2 * (gpu::SEA_STEPS + 1), 0..gpu::SEA_ROWS - 1);
        }
        None
    }

    pub(crate) fn surround(
        &self,
        pass: &mut RenderPass<'_>,
        eye: usize,
        special: bool,
        grid: &Buffer,
    ) {
        pass.set_pipeline(&self.relief);
        pass.set_bind_group(0, &self.relief_groups[special as usize][eye], &[]);
        pass.set_index_buffer(grid.slice(..), IndexFormat::Uint16);
        pass.draw_indexed(0..6 * 256 * 64, 0, 0..2);
    }
    pub(crate) fn instrument(&self, pass: &mut RenderPass<'_>, eye: usize, design: Design) {
        let v = &self.voices[design as usize];
        pass.set_pipeline(&v.draw);
        pass.set_bind_group(0, &self.controls, &[]);
        pass.set_bind_group(1, &self.eyes[eye], &[]);
        if let Some(index) = &v.index {
            pass.set_index_buffer(index.slice(..), IndexFormat::Uint16);
            pass.draw_indexed(0..v.vertices, 0, 0..v.copies);
        } else {
            pass.draw(0..v.vertices, 0..v.copies);
        }
    }
}
