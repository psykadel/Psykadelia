#[path = "collection.rs"]
mod collection;
pub(crate) use collection::Collection;
// Reuse the desktop rigs, materials, mesh buffers and music bindings.
// Only the projection changes. No second animation timeline.
use super::{group, models, shader_source, shaders, Frame, HistoryStamp, Music};
use wgpu::*;

pub(crate) fn instances(id: u32) -> u32 {
    models::instances(id)
}

pub(crate) fn has_sculpture(world: u32) -> bool {
    models::ART.iter().any(|&(id, _)| id == world)
}

// Use the original Special's plate modes, spectrum history and grain seeds.
// This is evaluated once for both eyes, only during its chapter.
pub(crate) const GRAINS: u32 = super::chladni::GRAINS as u32;
pub(crate) fn sand(music: &Music, age: f32) -> Vec<u32> {
    super::chladni::scatter(music, age, 0)
}

pub(crate) struct Gallery {
    scene: Buffer,
    music: Buffer,
    uploaded: HistoryStamp,
    meshes: Vec<models::Mesh>,
    pipeline: RenderPipeline,
    show: BindGroup,
    viewer: [BindGroup; 2],
}
impl Gallery {
    pub(crate) fn new(
        d: &Device,
        queue: &Queue,
        eyes: &[Buffer; 2],
        format: TextureFormat,
        include: impl Fn(u32) -> bool,
        ready: impl Fn() -> bool,
    ) -> Option<Self> {
        if !ready() {
            return None;
        }
        let mut source = shader_source();
        source.push_str(include_str!("response.wgsl"));
        source.push_str(include_str!("resonance.wgsl"));
        source.push_str(include_str!("gallery.wgsl"));
        let mut library = naga::front::wgsl::parse_str(&source)
            .unwrap_or_else(|err| panic!("{}", err.emit_to_string(&source)));
        library
            .entry_points
            .retain(|e| matches!(e.name.as_str(), "galleryPose" | "galleryLight"));
        let stages: shaders::Stages = shaders::link(library)
            .map(|(name, m)| {
                let module = d.create_shader_module(ShaderModuleDescriptor {
                    label: Some(&name),
                    source: ShaderSource::Naga(std::borrow::Cow::Owned(m)),
                });
                (name, module)
            })
            .collect();
        if !ready() {
            return None;
        }
        let pipeline = d.create_render_pipeline(&RenderPipelineDescriptor {
            label: Some("Immersion sculptures"),
            layout: None,
            vertex: VertexState {
                module: &stages["galleryPose"],
                entry_point: Some("galleryPose"),
                buffers: &[models::CARVING],
                compilation_options: Default::default(),
            },
            fragment: Some(FragmentState {
                module: &stages["galleryLight"],
                entry_point: Some("galleryLight"),
                targets: &[Some(ColorTargetState {
                    format,
                    blend: Some(BlendState::ALPHA_BLENDING),
                    write_mask: ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: PrimitiveState {
                cull_mode: Some(Face::Back),
                ..Default::default()
            },
            depth_stencil: Some(DepthStencilState {
                format: TextureFormat::Depth32Float,
                depth_write_enabled: true,
                depth_compare: CompareFunction::Less,
                stencil: Default::default(),
                bias: Default::default(),
            }),
            multisample: Default::default(),
            multiview: None,
            cache: None,
        });
        if !ready() {
            return None;
        }
        let (scene, music) = super::score_buffers(d, queue);
        let show = group(
            d,
            &pipeline,
            &[
                (0, scene.as_entire_binding()),
                (1, music.as_entire_binding()),
            ],
        );
        let viewer = eyes.each_ref().map(|eye| {
            d.create_bind_group(&BindGroupDescriptor {
                label: None,
                layout: &pipeline.get_bind_group_layout(1),
                entries: &[BindGroupEntry {
                    binding: 0,
                    resource: eye.as_entire_binding(),
                }],
            })
        });
        Some(Self {
            scene,
            music,
            uploaded: HistoryStamp::default(),
            meshes: models::meshes(d, include),
            pipeline,
            show,
            viewer,
        })
    }

    pub(crate) fn upload(&mut self, q: &Queue, m: &Music, f: &Frame) {
        let mut scene = super::scene_snapshot(m, f, Default::default(), None);
        // Keep camera travel, lens distortion and beat recoil out of LOCAL space.
        scene.camera = [0.; 4];
        scene.flight = [0.; 4];
        scene.descent = [0.; 4];
        scene.pressure = [[0.; 4]; 3];
        q.write_buffer(&self.scene, 0, bytemuck::bytes_of(&scene));
        q.write_buffer(
            &self.music,
            super::WAVE_OFFSET,
            bytemuck::cast_slice(&m.waveform),
        );
        super::upload_history(&self.music, q, m, &mut self.uploaded);
    }

    pub(crate) fn draw(&self, pass: &mut RenderPass<'_>, index: usize, id: u32) {
        let backdrop = super::backdrop(id as f32) as u32;
        if let Some(mesh) = self.meshes.iter().find(|m| m.backdrop == backdrop) {
            pass.set_pipeline(&self.pipeline);
            pass.set_bind_group(0, &self.show, &[]);
            pass.set_bind_group(1, &self.viewer[index], &[]);
            // Stagger the existing rigs along the length of the route.
            let copies = match id {
                230 => 7,
                135 => 4, // each flight already contains three balloons
                94 => 1,  // a flock already has 672 birds
                _ => 3,
            };
            mesh.draw_copies(pass, copies);
        }
    }
}
