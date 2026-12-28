//! Ligature prints a moving depth-tested surface in a tiny bitmap alphabet.
//! Shade the folds at a few samples per letter, then set the actual type
//! at drawable resolution. Neither stage runs during ordinary playback.
use super::{group, pipeline, shaders, texture, FORMAT};
use wgpu::util::DeviceExt;
use wgpu::*;

const INK: TextureFormat = TextureFormat::Rgba16Float;
const DEPTH: TextureFormat = TextureFormat::Depth24Plus;

// Five inked columns with a one-texel gutter on all sides. The rows
// run from the cap line to the baseline, high bit on the left.
const TYPE: [[u8; 7]; 32] = [
    [0, 0, 0, 0, 0, 0, 4],        // .
    [4, 4, 0, 0, 0, 0, 0],        // '
    [0, 0, 0, 0, 0, 4, 8],        // ,
    [0, 4, 0, 0, 0, 4, 0],        // :
    [0, 0, 0, 14, 0, 0, 0],       // -
    [0, 0, 0, 0, 0, 0, 31],       // _
    [1, 1, 2, 4, 8, 16, 16],      // /
    [16, 16, 8, 4, 2, 1, 1],      // \
    [4, 4, 4, 4, 4, 0, 4],        // !
    [0, 0, 4, 14, 4, 0, 0],       // +
    [0, 0, 31, 0, 31, 0, 0],      // =
    [0, 0, 9, 21, 18, 0, 0],      // ~
    [2, 4, 8, 8, 8, 4, 2],        // (
    [8, 4, 2, 2, 2, 4, 8],        // )
    [0, 0, 17, 10, 4, 10, 17],    // x
    [0, 4, 21, 14, 21, 4, 0],     // *
    [2, 4, 4, 8, 4, 4, 2],        // {
    [8, 4, 4, 2, 4, 4, 8],        // }
    [4, 12, 4, 4, 4, 4, 14],      // 1
    [0, 0, 14, 17, 17, 17, 14],   // o
    [17, 17, 10, 4, 10, 17, 17],  // X
    [14, 17, 21, 21, 17, 17, 14], // 0
    [31, 17, 1, 2, 4, 8, 8],      // 7
    [17, 17, 17, 31, 17, 17, 17], // H
    [17, 27, 21, 21, 17, 17, 17], // M
    [17, 17, 17, 21, 21, 27, 17], // W
    [14, 17, 17, 14, 17, 17, 14], // 8
    [30, 17, 17, 30, 17, 17, 30], // B
    [25, 25, 2, 4, 8, 19, 19],    // %
    [4, 15, 20, 14, 5, 30, 4],    // $
    [10, 10, 31, 10, 31, 10, 10], // #
    [14, 17, 23, 21, 23, 16, 15], // @
];

fn alphabet(d: &Device, queue: &Queue) -> TextureView {
    const WIDTH: usize = TYPE.len() * 7;
    let mut pixels = [0; WIDTH * 9];
    for (i, letter) in TYPE.iter().enumerate() {
        for (y, bits) in letter.iter().enumerate() {
            for x in 0..5 {
                if bits & (16 >> x) != 0 {
                    pixels[(y + 1) * WIDTH + 7 * i + x + 1] = 255;
                }
            }
        }
    }
    d.create_texture_with_data(
        queue,
        &TextureDescriptor {
            label: Some("Ligature type"),
            size: Extent3d {
                width: WIDTH as u32,
                height: 9,
                depth_or_array_layers: 1,
            },
            mip_level_count: 1,
            sample_count: 1,
            dimension: TextureDimension::D2,
            format: TextureFormat::R8Unorm,
            usage: TextureUsages::TEXTURE_BINDING,
            view_formats: &[],
        },
        Default::default(),
        &pixels,
    )
    .create_view(&Default::default())
}

pub(super) struct Press {
    surface: RenderPipeline,
    score: BindGroup,
    typeface: TextureView,
    print: RenderPipeline,
    spray: RenderPipeline,
    plate: Option<Plate>,
}

struct Plate {
    ink: TextureView,
    depth: TextureView,
    block: BindGroup,
    letters: BindGroup,
}

impl Press {
    pub(super) fn new(
        d: &Device,
        q: &Queue,
        stages: &shaders::Stages,
        scene: &Buffer,
        music: &Buffer,
    ) -> Self {
        let surface = d.create_render_pipeline(&RenderPipelineDescriptor {
            label: Some("Ligature fins"),
            layout: None,
            vertex: VertexState {
                module: &stages["ligatureMesh"],
                entry_point: Some("ligatureMesh"),
                buffers: &[],
                compilation_options: Default::default(),
            },
            primitive: PrimitiveState {
                topology: PrimitiveTopology::TriangleStrip,
                ..Default::default()
            },
            depth_stencil: Some(DepthStencilState {
                format: DEPTH,
                depth_write_enabled: true,
                depth_compare: CompareFunction::Less,
                stencil: Default::default(),
                bias: Default::default(),
            }),
            multisample: Default::default(),
            fragment: Some(FragmentState {
                module: &stages["ligatureInk"],
                entry_point: Some("ligatureInk"),
                compilation_options: Default::default(),
                targets: &[Some(INK.into())],
            }),
            multiview: None,
            cache: None,
        });
        let score = group(
            d,
            &surface,
            &[
                (0, scene.as_entire_binding()),
                (1, music.as_entire_binding()),
            ],
        );
        let print = pipeline(d, stages, "screen", "ligatureType", FORMAT, true, None);
        let spray = pipeline(
            d,
            stages,
            "ligatureCast",
            "ligatureSpray",
            FORMAT,
            true,
            None,
        );
        Self {
            surface,
            score,
            typeface: alphabet(d, q),
            print,
            spray,
            plate: None,
        }
    }

    pub(super) fn release(&mut self) {
        self.plate = None;
    }

    #[cfg(test)]
    pub(super) fn loaded(&self) -> bool {
        self.plate.is_some()
    }

    pub(super) fn imprint(
        &mut self,
        d: &Device,
        encoder: &mut CommandEncoder,
        scene: &Buffer,
        music: &Buffer,
        sampler: &Sampler,
    ) {
        // Most sessions never draw this Special. Reserve the two large
        // textures for this visit and reuse them across resizes.
        let plate = self.plate.get_or_insert_with(|| {
            let view = |format| texture(d, 704, 440, format).create_view(&Default::default());
            let ink = view(INK);
            let depth = view(DEPTH);
            let inputs = [
                (0, scene.as_entire_binding()),
                (2, BindingResource::TextureView(&ink)),
                (3, BindingResource::Sampler(sampler)),
                (4, BindingResource::TextureView(&self.typeface)),
                (1, music.as_entire_binding()),
            ];
            let block = group(d, &self.print, &inputs[..4]);
            let letters = group(d, &self.spray, &inputs);
            Plate {
                ink,
                depth,
                block,
                letters,
            }
        });
        let mut pass = encoder.begin_render_pass(&RenderPassDescriptor {
            label: Some("Ligature"),
            color_attachments: &[Some(RenderPassColorAttachment {
                view: &plate.ink,
                resolve_target: None,
                ops: Operations {
                    load: LoadOp::Clear(Color::TRANSPARENT),
                    store: StoreOp::Store,
                },
            })],
            depth_stencil_attachment: Some(RenderPassDepthStencilAttachment {
                view: &plate.depth,
                depth_ops: Some(Operations {
                    load: LoadOp::Clear(1.),
                    store: StoreOp::Discard,
                }),
                stencil_ops: None,
            }),
            timestamp_writes: None,
            occlusion_query_set: None,
        });
        pass.set_pipeline(&self.surface);
        pass.set_bind_group(0, &self.score, &[]);
        // 48 intervals from root to edge. Strips around the body, a
        // 128-ray tail, dorsal, anal, two pelvic and two pectoral fins,
        // then both eyes. See ligatureMesh for the strip boundaries.
        pass.draw(0..2 * 49, 0..448);
    }

    pub(super) fn present(&self, pass: &mut RenderPass<'_>) {
        let plate = self.plate.as_ref().unwrap();
        pass.set_pipeline(&self.print);
        pass.set_bind_group(0, &plate.block, &[]);
        pass.draw(0..3, 0..1);
        pass.set_pipeline(&self.spray);
        pass.set_bind_group(0, &plate.letters, &[]);
        pass.draw(0..4, 0..128 * 12);
    }
}
