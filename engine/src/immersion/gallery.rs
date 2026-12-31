//! Reuse the desktop rigs, materials, mesh buffers and music bindings.
//! Only the projection changes. No second animation timeline.
use super::{group, models, shader_source, shaders, SpectralTide};
use wgpu::*;

pub(crate) fn has_sculpture(world: u32) -> bool {
    models::ART.iter().any(|&(id, _)| id == world)
}

pub(crate) struct Gallery {
    pipeline: RenderPipeline,
    show: BindGroup,
    viewer: [BindGroup; 2],
}
impl Gallery {
    pub(crate) fn new(
        d: &Device,
        visual: &SpectralTide,
        eyes: &[Buffer; 2],
        format: TextureFormat,
    ) -> Self {
        let mut source = shader_source();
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
        let show = group(
            d,
            &pipeline,
            &[
                (0, visual.scene.as_entire_binding()),
                (1, visual.music.as_entire_binding()),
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
        Self {
            pipeline,
            show,
            viewer,
        }
    }

    pub(crate) fn draw(
        &self,
        pass: &mut RenderPass<'_>,
        visual: &SpectralTide,
        index: usize,
        id: u32,
    ) {
        pass.set_pipeline(&self.pipeline);
        pass.set_bind_group(0, &self.show, &[]);
        pass.set_bind_group(1, &self.viewer[index], &[]);
        visual
            .models
            .exhibit(pass, super::backdrop(id as f32) as u32);
    }
}
