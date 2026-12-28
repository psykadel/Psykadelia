//! Full-screen Specials have their own rendering passes. Compile them with
//! the rest of the show. Allocate working surfaces only on an actual visit.
use super::{group, ligature, models, pipeline, shaders, texture, Special, FORMAT};
use wgpu::{util::DeviceExt, *};

#[path = "specials/dendrite.rs"]
mod dendrite;
#[path = "specials/nightline.rs"]
mod nightline;

const LIGHT: TextureFormat = TextureFormat::Rgba16Float;
const DEPTH: TextureFormat = TextureFormat::Depth24Plus;
const SAMPLES: u32 = 4;

pub(super) struct Inputs<'a> {
    pub scene: &'a Buffer,
    pub music: &'a Buffer,
    pub sampler: &'a Sampler,
    pub materials: &'a BindGroup,
    pub hdr: TextureFormat,
    pub downsample: &'a RenderPipeline,
}

pub(super) struct Stage {
    press: ligature::Press,
    ziggurat: [Layer; 2],
    overdrive: [Layer; 4],
    syzygy: [Layer; 1],
    cinnabar: [Layer; 3],
    lamella: [Layer; 4],
    perpetuum: [Layer; 4],
    cradle: [Layer; 4],
    splice: [Layer; 5],
    echo: [Layer; 1],
    intaglio: [Layer; 2],
    nightline: [Layer; 3],
    remanence: [Layer; 3],
    kiln: [Layer; 3],
    dendrite: [Layer; 2],
    regolith: [Layer; 3],
    feedback: [Layer; 4],
    pascal: [Layer; 1],
    simulcast: [Layer; 2],
    klecks: [Layer; 1],
    ricochet: [Layer; 5],
    pursuit: [Layer; 3],
    silicon: [Layer; 4],
    pavo: [Layer; 3],
    glycerin: [Layer; 1],
    funambule: [Layer; 5],
    ochre: [Layer; 6],
    enfilade: [Layer; 4],
    formant: [Layer; 1],
    collider: [Layer; 4],
    whorl: [Layer; 2],
    develop: RenderPipeline,
    plate: Option<Plate>,
}

// Layers share the scene bindings. A painting uses strips on a single
// surface. Solid forms can combine indexed sculptures, instances and
// generated geometry with a depth-tested background.
struct Layer {
    program: RenderPipeline,
    vertices: u32,
    instances: u32,
    stream: Option<Buffer>,
    indices: Option<Buffer>,
}

impl Layer {
    fn new(program: RenderPipeline, vertices: u32, instances: u32) -> Self {
        Self {
            program,
            vertices,
            instances,
            stream: None,
            indices: None,
        }
    }

    fn draw(&self, pass: &mut RenderPass<'_>) {
        pass.set_pipeline(&self.program);
        if let Some(vertices) = &self.stream {
            pass.set_vertex_buffer(0, vertices.slice(..));
        }
        if let Some(indices) = &self.indices {
            pass.set_index_buffer(indices.slice(..), IndexFormat::Uint16);
            pass.draw_indexed(0..self.vertices, 0, 0..self.instances);
        } else {
            pass.draw(0..self.vertices, 0..self.instances);
        }
    }
}

// A bounded, antialiased HDR image. Keep the depth and color samples
// transient on tile-based GPUs. Only the resolve is ever read back in.
struct Plate {
    size: (u32, u32),
    samples: Option<(TextureView, TextureView)>,
    image: TextureView,
    #[cfg(test)]
    light: Texture,
    glow: [(TextureView, BindGroup); 2],
    inputs: BindGroup,
}

impl Plate {
    fn new(d: &Device, size: (u32, u32), develop: &RenderPipeline, inputs: &Inputs) -> Self {
        let (w, h) = size;
        let light = texture(d, w, h, LIGHT);
        let image = light.create_view(&Default::default());
        // Reuse the world's four-tap gather, but keep the source and both
        // low-frequency bands separate from any painting in a dissolve.
        let gather = |factor, source| {
            let view = texture(d, w.div_ceil(factor), h.div_ceil(factor), inputs.hdr)
                .create_view(&Default::default());
            let binding = group(
                d,
                inputs.downsample,
                &[
                    (2, BindingResource::TextureView(source)),
                    (3, BindingResource::Sampler(inputs.sampler)),
                ],
            );
            (view, binding)
        };
        let near = gather(4, &image);
        let far = gather(16, &near.0);
        let inputs = group(
            d,
            develop,
            &[
                (0, inputs.scene.as_entire_binding()),
                (2, BindingResource::TextureView(&image)),
                (3, BindingResource::Sampler(inputs.sampler)),
                (4, BindingResource::TextureView(&near.0)),
                (7, BindingResource::TextureView(&far.0)),
            ],
        );
        Self {
            size,
            image,
            #[cfg(test)]
            light,
            glow: [near, far],
            inputs,
            samples: None,
        }
    }

    fn expose<'a>(&mut self, d: &Device, encoder: &'a mut CommandEncoder) -> RenderPass<'a> {
        let (w, h) = self.size;
        let (light, depth) = self.samples.get_or_insert_with(|| {
            let attachment = |format| {
                d.create_texture(&TextureDescriptor {
                    label: Some("Special samples"),
                    size: Extent3d {
                        width: w,
                        height: h,
                        depth_or_array_layers: 1,
                    },
                    mip_level_count: 1,
                    sample_count: SAMPLES,
                    dimension: TextureDimension::D2,
                    format,
                    usage: TextureUsages::RENDER_ATTACHMENT,
                    view_formats: &[],
                })
                .create_view(&Default::default())
            };
            (attachment(LIGHT), attachment(DEPTH))
        });
        encoder.begin_render_pass(&RenderPassDescriptor {
            label: Some("Special"),
            color_attachments: &[Some(RenderPassColorAttachment {
                view: light,
                resolve_target: Some(&self.image),
                ops: Operations {
                    load: LoadOp::Clear(Color::TRANSPARENT),
                    store: StoreOp::Discard,
                },
            })],
            depth_stencil_attachment: Some(RenderPassDepthStencilAttachment {
                view: depth,
                depth_ops: Some(Operations {
                    load: LoadOp::Clear(1.),
                    store: StoreOp::Discard,
                }),
                stencil_ops: None,
            }),
            timestamp_writes: None,
            occlusion_query_set: None,
        })
    }
}

// Paint one sector of each glaze band at five resolutions. The turner
// can then bend and illuminate the pattern without evaluating all the
// flowers and their outlines for every fragment of every passing ring.
pub(super) fn underglaze(d: &Device, queue: &Queue, stages: &shaders::Stages) -> TextureView {
    let format = TextureFormat::Rgba8Unorm;
    let paint = pipeline(d, stages, "screen", "kilnSwatch", format, false, None);
    let sheet = d.create_texture(&TextureDescriptor {
        label: Some("Kiln underglaze"),
        size: Extent3d {
            width: 384,
            height: 768,
            depth_or_array_layers: 1,
        },
        mip_level_count: 5,
        sample_count: 1,
        dimension: TextureDimension::D2,
        format,
        usage: TextureUsages::RENDER_ATTACHMENT | TextureUsages::TEXTURE_BINDING,
        view_formats: &[],
    });
    let mut encoder = d.create_command_encoder(&CommandEncoderDescriptor::default());
    for i in 0..sheet.mip_level_count() {
        let view = sheet.create_view(&TextureViewDescriptor {
            base_mip_level: i,
            mip_level_count: Some(1),
            ..Default::default()
        });
        let mut pass = super::render_pass(
            &mut encoder,
            &view,
            "Underglaze",
            #[cfg(test)]
            &None,
        );
        pass.set_pipeline(&paint);
        pass.draw(0..3, 0..1);
    }
    queue.submit([encoder.finish()]);
    sheet.create_view(&Default::default())
}

// Codes passed in special.w to specialCoverage. The code stays
// constant during an interrupted entrance, including its release.
pub(super) fn exposure(kind: Special) -> f32 {
    use Special::*;
    match kind {
        Ligature => 0., // Its type columns have their own pass.
        Regolith => 1.,
        Ziggurat | Silicon | Pascal | Intaglio => 2.,
        Syzygy | Lamella | Kiln | Collider | Whorl => 3.,
        Cradle | Splice | Dendrite | Klecks => 4.,
        Nightline | Pursuit | Overdrive | Funambule | Feedback => 5.,
        Cinnabar | Ochre | Glycerin | Remanence => 6.,
        Perpetuum | Ricochet | Pavo => 7.,
        Simulcast | Formant | Echo => 8.,
        Enfilade => 9.,
    }
}

const PIN_COLUMNS: usize = 119;
const PIN_ROWS: usize = 111;
const PINS: &[u8; PIN_ROWS * PIN_COLUMNS * 8] = include_bytes!("sculptures/intaglio.pins");
const TRAVERTINE: &[u8] = include_bytes!("sculptures/whorl.mesh");
const STAVE: &[u8] = include_bytes!("sculptures/collider.mesh");
const LEAF: &[u8] = include_bytes!("sculptures/enfilade.mesh");
const DANCER: &[u8] = include_bytes!("sculptures/funambule.mesh");
const PEACOCK: &[u8] = include_bytes!("sculptures/pavo.mesh");
const CHIP: &[u8] = include_bytes!("sculptures/silicon.mesh");
const CAT: &[u8] = include_bytes!("sculptures/pursuit.mesh");
const POST: &[u8] = include_bytes!("sculptures/ricochet.mesh");
const RECEIVER: &[u8] = include_bytes!("sculptures/simulcast.mesh");
const GUITAR: &[u8] = include_bytes!("sculptures/feedback.mesh");
const TAPE: &[u8] = include_bytes!("sculptures/splice.mesh");
const BOTTLE: &[u8] = include_bytes!("sculptures/kiln.mesh");
const HAND: &[u8] = include_bytes!("sculptures/cradle.mesh");
const COUPE: &[u8] = include_bytes!("sculptures/overdrive.mesh");
const BRICKS: &[u8] = include_bytes!("sculptures/ziggurat.cells");

impl Stage {
    pub(super) fn new(
        d: &Device,
        queue: &Queue,
        stages: &shaders::Stages,
        layout: &PipelineLayout,
        scene: &Buffer,
        music: &Buffer,
    ) -> Self {
        let triangles = PrimitiveState::default();
        let strip = PrimitiveState {
            topology: PrimitiveTopology::TriangleStrip,
            ..triangles
        };
        let program =
            |vert: &str, frag: &str, primitive, buffers: &[VertexBufferLayout], depth: bool| {
                d.create_render_pipeline(&RenderPipelineDescriptor {
                    label: Some(frag),
                    layout: Some(layout),
                    vertex: VertexState {
                        module: &stages[vert],
                        entry_point: Some(vert),
                        buffers,
                        compilation_options: Default::default(),
                    },
                    primitive,
                    depth_stencil: depth.then_some(DepthStencilState {
                        format: DEPTH,
                        depth_write_enabled: true,
                        depth_compare: CompareFunction::LessEqual,
                        stencil: Default::default(),
                        bias: Default::default(),
                    }),
                    multisample: MultisampleState {
                        count: if depth { SAMPLES } else { 1 },
                        ..Default::default()
                    },
                    fragment: Some(FragmentState {
                        module: &stages[frag],
                        entry_point: Some(frag),
                        compilation_options: Default::default(),
                        targets: &[Some(ColorTargetState {
                            format: LIGHT,
                            blend: (!depth).then_some(BlendState::PREMULTIPLIED_ALPHA_BLENDING),
                            write_mask: ColorWrites::ALL,
                        })],
                    }),
                    multiview: None,
                    cache: None,
                })
            };
        let surface = |vert: &str, frag: &str, primitive, buffers: &[VertexBufferLayout]| {
            program(vert, frag, primitive, buffers, true)
        };
        let layer = |vertex: &str, fragment: &str, vertices, instances| {
            Layer::new(
                pipeline(d, stages, vertex, fragment, LIGHT, true, Some(layout)),
                vertices,
                instances,
            )
        };
        let solid = |vertex: &str, fragment: &str, vertices, instances| {
            Layer::new(
                surface(vertex, fragment, triangles, &[]),
                vertices,
                instances,
            )
        };
        let ribbon = |vertex: &str, fragment: &str, segments: u32, instances| {
            Layer::new(
                surface(vertex, fragment, strip, &[]),
                2 * (segments + 1),
                instances,
            )
        };
        let buffer = |label: &str, contents: &[u8], usage| {
            d.create_buffer_init(&util::BufferInitDescriptor {
                label: Some(label),
                usage,
                contents,
            })
        };
        let sculpture = |vert: &str, frag: &str, data: &[u8], cull_mode| {
            let (vertices, faces) = models::decode(data);
            Layer {
                program: surface(
                    vert,
                    frag,
                    PrimitiveState {
                        cull_mode,
                        ..triangles
                    },
                    &[models::CARVING],
                ),
                vertices: (faces.len() / 2) as u32,
                instances: 1,
                stream: Some(buffer(vert, vertices, BufferUsages::VERTEX)),
                indices: Some(buffer(vert, faces, BufferUsages::INDEX)),
            }
        };
        let strokes = |entry: &str, ink: &str, mode, data: &[[f32; 8]], depth| {
            let program = program(
                entry,
                ink,
                strip,
                &[VertexBufferLayout {
                    array_stride: 32,
                    step_mode: mode,
                    attributes: &vertex_attr_array![0 => Float32x4, 1 => Float32x4],
                }],
                depth,
            );
            let n = data.len() as u32;
            Layer {
                stream: Some(buffer(
                    entry,
                    bytemuck::cast_slice(data),
                    BufferUsages::VERTEX,
                )),
                ..if mode == VertexStepMode::Instance {
                    Layer::new(program, 4, n)
                } else {
                    Layer::new(program, n, 1)
                }
            }
        };
        let (tracks, stops) = nightline::plan();
        let pins = surface(
            "intaglioPin",
            "intaglioBrass",
            strip,
            &[VertexBufferLayout {
                array_stride: 12,
                step_mode: VertexStepMode::Vertex,
                attributes: &vertex_attr_array![0 => Sint8x4, 1 => Unorm8x4, 2 => Sint16x2],
            }],
        );
        let pins = {
            // Join adjacent caps by the length of exposed shaft. Repeating
            // the endpoints joins rows without drawing across the board.
            let mut strip = Vec::with_capacity(PIN_ROWS * (4 * PIN_COLUMNS + 2) * 12);
            let mut corner = |pin: &[u8], x: i16, y: i16| {
                strip.extend_from_slice(pin);
                strip.extend_from_slice(bytemuck::bytes_of(&[x, y]));
            };
            for row in PINS.chunks_exact(PIN_COLUMNS * 8) {
                corner(&row[..8], -1, -1);
                for pin in row.chunks_exact(8) {
                    corner(pin, -1, -1);
                    corner(pin, -1, 1);
                    corner(pin, 1, -1);
                    corner(pin, 1, 1);
                }
                corner(&row[row.len() - 8..], 1, 1);
            }
            Layer {
                stream: Some(buffer("Intaglio", &strip, BufferUsages::VERTEX)),
                ..Layer::new(pins, (strip.len() / 12) as u32, 1)
            }
        };
        let ziggurat = surface(
            "zigguratBrick",
            "zigguratGlaze",
            triangles,
            &[VertexBufferLayout {
                array_stride: 16,
                step_mode: VertexStepMode::Instance,
                attributes: &vertex_attr_array![0 => Sint8x4, 1 => Uint8x4, 2 => Uint32x2],
            }],
        );
        Self {
            press: ligature::Press::new(d, queue, stages, scene, music),
            ziggurat: [
                // Only three faces of each brick face the camera.
                Layer {
                    stream: Some(buffer("Ziggurat", BRICKS, BufferUsages::VERTEX)),
                    ..Layer::new(ziggurat, 18, (BRICKS.len() / 16) as u32)
                },
                solid("specialSky", "zigguratVault", 3, 1),
            ],
            overdrive: [
                sculpture("overdriveCar", "overdrivePaint", COUPE, None),
                solid("overdriveGate", "overdriveTube", 6 * 3, 22),
                solid("overdriveCity", "overdriveTower", 6 * 3, 128),
                solid("specialSky", "overdriveNight", 3, 1),
            ],
            syzygy: [layer("syzygyRow", "syzygyPaint", 2 * 1025, 1)],
            cinnabar: [
                layer("cinnabarRange", "cinnabarPaper", 2 * 513, 1),
                layer("cinnabarBamboo", "cinnabarInk", 14, 10 * 8 * 12),
                layer("cinnabarFlight", "cinnabarInk", 26, 144 + 128),
            ],
            lamella: [
                layer("specialSky", "lamellaField", 3, 1),
                layer("lamellaShoal", "lamellaPearl", 4, 273),
                layer("lamellaDivide", "lamellaFilm", 4, 17),
                layer("lamellaSpray", "lamellaPearl", 4, 59),
            ],
            perpetuum: [
                solid("perpetuumStep", "perpetuumPress", 3 * 18, 24 * 3),
                solid("perpetuumOrb", "perpetuumFoil", 3 * 48, 4 * 3),
                solid("perpetuumTrace", "perpetuumPearl", 6, 4 * 17 * 3),
                solid("specialSky", "perpetuumPrint", 3, 1),
            ],
            cradle: [
                Layer {
                    instances: 2,
                    ..sculpture("cradleHand", "cradleEnamel", HAND, None)
                },
                ribbon("cradleThread", "cradleWire", 52, 5 * 13),
                ribbon("cradleCord", "cradleWire", 32, 2 * 7),
                solid("specialSky", "cradleNight", 3, 1),
            ],
            splice: [
                sculpture("spliceMachine", "spliceFinish", TAPE, None),
                ribbon("spliceFlange", "spliceAfterglow", 192, 2 * 4),
                ribbon("spliceFeed", "spliceCoating", 20, 2),
                ribbon("spliceRibbon", "spliceCoating", 128, 48),
                solid("specialSky", "spliceRoom", 3, 1),
            ],
            echo: [layer("echoColumn", "echoType", 2 * 513, 1)],
            intaglio: [pins, solid("specialSky", "intaglioBed", 3, 1)],
            nightline: [
                strokes(
                    "nightStop",
                    "nightPlatform",
                    VertexStepMode::Instance,
                    &stops,
                    true,
                ),
                strokes(
                    "nightRoad",
                    "nightExpress",
                    VertexStepMode::Vertex,
                    &tracks,
                    true,
                ),
                ribbon("nightBlocks", "nightCity", 112, 64),
            ],
            remanence: [
                layer("specialSky", "remanencePaper", 3, 1),
                layer("remanenceFiling", "remanenceIron", 4, 144 * 96),
                layer("remanencePole", "remanenceCap", 4, 4),
            ],
            kiln: [
                sculpture("kilnThrow", "kilnFire", BOTTLE, Some(Face::Back)),
                ribbon("kilnSprout", "kilnBlossom", 24, 144),
                solid("specialSky", "kilnStudio", 3, 1),
            ],
            dendrite: [
                layer("dendriteFilm", "dendriteGround", 2 * 385, 4),
                strokes(
                    "dendriteTrace",
                    "dendriteResin",
                    VertexStepMode::Instance,
                    &dendrite::plate(),
                    false,
                ),
            ],
            regolith: [
                layer("specialSky", "regolithHorizon", 3, 1),
                layer("regolithStrike", "regolithHalo", 4, 3 * 4),
                layer("regolithEjecta", "regolithSpark", 4, 3 * 4 * 64),
            ],
            feedback: [
                sculpture("feedbackWood", "feedbackVarnish", GUITAR, Some(Face::Back)),
                ribbon("feedbackString", "feedbackSteel", 112, 6),
                ribbon("feedbackPlume", "feedbackFire", 28, 2 * 96),
                solid("specialSky", "feedbackSmoke", 3, 1),
            ],
            pascal: [layer("specialSky", "pascalCloth", 3, 1)],
            simulcast: [
                Layer {
                    instances: 35,
                    ..sculpture(
                        "simulcastSet",
                        "simulcastSignal",
                        RECEIVER,
                        Some(Face::Back),
                    )
                },
                solid("specialSky", "simulcastRoom", 3, 1),
            ],
            klecks: [layer("specialSky", "klecksPrint", 3, 1)],
            ricochet: [
                Layer {
                    instances: super::ricochet::PINS as u32,
                    ..sculpture("rcPost", "rcStrike", POST, Some(Face::Back))
                },
                ribbon("rcDrop", "rcGlass", 10, super::ricochet::BEADS as u32),
                solid("rcGate", "rcMetal", 36, 36),
                ribbon("rcBelt", "rcBrocade", 144, 1),
                solid("specialSky", "rcLight", 3, 1),
            ],
            pursuit: [
                Layer {
                    instances: 5,
                    ..sculpture("puRun", "puExpose", CAT, Some(Face::Back))
                },
                ribbon("puRibbon", "puSilver", 64, 12),
                solid("specialSky", "puScreen", 3, 1),
            ],
            silicon: [
                sculpture("siDie", "siPlate", CHIP, Some(Face::Back)),
                ribbon("siElectron", "siSpark", 8, 127),
                ribbon("siConductor", "siCharge", 12, 127),
                solid("specialSky", "siLab", 3, 1),
            ],
            pavo: [
                sculpture("pvBird", "pvCloisonne", PEACOCK, Some(Face::Back)),
                ribbon("pvPane", "pvStain", 24, 128),
                solid("specialSky", "pvNave", 3, 1),
            ],
            glycerin: [layer("glSlide", "glProjection", 2 * 129, 48)],
            funambule: [
                sculpture("fuMotion", "fuEnamel", DANCER, Some(Face::Back)),
                ribbon("fuPin", "fuLens", 5, 32 * 40),
                ribbon("fuCord", "fuStrand", 128, 1),
                ribbon("fuVeil", "fuStrand", 48, 2 * 24),
                solid("specialSky", "fuStage", 3, 1),
            ],
            ochre: [
                layer("ocStone", "ocCave", 3, 1),
                layer("ocHand", "ocPrint", 4, 14),
                layer("ocEmber", "ocPaint", 4, 128),
                layer("ocSky", "ocIncise", 2 * 41, 128),
                layer("ocPanel", "ocStroke", 2 * 65, 17),
                layer("ocFleece", "ocIncise", 2 * 29, 2 * 128),
            ],
            enfilade: [
                Layer {
                    instances: 12,
                    ..sculpture("enLeft", "enCarving", LEAF, Some(Face::Back))
                },
                Layer {
                    instances: 12,
                    ..sculpture("enRight", "enCarving", LEAF, Some(Face::Front))
                },
                solid("enFloor", "enTiling", 6, 12),
                solid("specialSky", "enHeaven", 3, 1),
            ],
            formant: [layer("foColumn", "foPrint", 2 * 513, 1)],
            collider: [
                Layer {
                    instances: 32,
                    ..sculpture("coBank", "coChamber", STAVE, Some(Face::Back))
                },
                ribbon("coTrack", "coIon", 48, 128),
                ribbon("coBeam", "coIon", 96, 24),
                solid("specialSky", "coStar", 3, 1),
            ],
            whorl: [
                sculpture("whRaise", "whMineral", TRAVERTINE, Some(Face::Back)),
                solid("specialSky", "whAir", 3, 1),
            ],
            develop: pipeline(d, stages, "screen", "specialDevelop", FORMAT, true, None),
            plate: None,
        }
    }

    // On a large display the four-sample attachments alone can exceed
    // 60 MB. Keep the pipelines and carved vertices, release the images.
    pub(super) fn release(&mut self) {
        self.plate = None;
        self.press.release();
    }

    #[cfg(test)]
    pub(super) fn loaded(&self) -> bool {
        self.plate.is_some() || self.press.loaded()
    }

    #[cfg(test)]
    pub(super) fn light(&self) -> &Texture {
        &self.plate.as_ref().expect("render a Special first").light
    }

    pub(super) fn prepare(
        &mut self,
        kind: Special,
        d: &Device,
        encoder: &mut CommandEncoder,
        size: (u32, u32),
        inputs: Inputs,
    ) {
        let (layers, depth): (&[Layer], bool) = match kind {
            Special::Ligature => {
                return self
                    .press
                    .imprint(d, encoder, inputs.scene, inputs.music, inputs.sampler)
            }
            Special::Ziggurat => (&self.ziggurat, true),
            Special::Syzygy => (&self.syzygy, false),
            Special::Cinnabar => (&self.cinnabar, false),
            Special::Overdrive => (&self.overdrive, true),
            Special::Lamella => (&self.lamella, false),
            Special::Perpetuum => (&self.perpetuum, true),
            Special::Cradle => (&self.cradle, true),
            Special::Splice => (&self.splice, true),
            Special::Echo => (&self.echo, false),
            Special::Intaglio => (&self.intaglio, true),
            Special::Nightline => (&self.nightline, true),
            Special::Remanence => (&self.remanence, false),
            Special::Kiln => (&self.kiln, true),
            Special::Dendrite => (&self.dendrite, false),
            Special::Regolith => (&self.regolith, false),
            Special::Feedback => (&self.feedback, true),
            Special::Pascal => (&self.pascal, false),
            Special::Simulcast => (&self.simulcast, true),
            Special::Klecks => (&self.klecks, false),
            Special::Ricochet => (&self.ricochet, true),
            Special::Pursuit => (&self.pursuit, true),
            Special::Silicon => (&self.silicon, true),
            Special::Pavo => (&self.pavo, true),
            Special::Glycerin => (&self.glycerin, false),
            Special::Funambule => (&self.funambule, true),
            Special::Ochre => (&self.ochre, false),
            Special::Enfilade => (&self.enfilade, true),
            Special::Formant => (&self.formant, false),
            Special::Collider => (&self.collider, true),
            Special::Whorl => (&self.whorl, true),
        };
        let (w, h) = (size.0 as f32, size.1 as f32);
        // Shade one sample per pixel of the lunar panorama. Use
        // integer magnification to preserve its dithered gradients.
        let scale = if kind == Special::Regolith {
            let pitch = (w.min(h) / 224.).round().max(1.);
            1. / pitch.max((w.max(h) / 544.).ceil())
        } else {
            (1_280_000. / (w * h)).sqrt().min(1.)
        };
        let size = (
            (w * scale).round().max(1.) as u32,
            (h * scale).round().max(1.) as u32,
        );
        if self.plate.as_ref().map(|p| p.size) != Some(size) {
            self.plate = Some(Plate::new(d, size, &self.develop, &inputs));
        }
        let plate = self.plate.as_mut().unwrap();
        {
            let mut pass = if depth {
                plate.expose(d, encoder)
            } else {
                super::render_pass(
                    encoder,
                    &plate.image,
                    "Special paper",
                    #[cfg(test)]
                    &None,
                )
            };
            pass.set_bind_group(0, inputs.materials, &[]);
            for layer in layers {
                layer.draw(&mut pass);
            }
        }
        for (view, binding) in &plate.glow {
            let mut pass = super::render_pass(
                encoder,
                view,
                "Special glow",
                #[cfg(test)]
                &None,
            );
            pass.set_pipeline(inputs.downsample);
            pass.set_bind_group(0, binding, &[]);
            pass.draw(0..3, 0..1);
        }
    }

    pub(super) fn present(&self, kind: Special, pass: &mut RenderPass<'_>) {
        match kind {
            Special::Ligature => self.press.present(pass),
            _ => {
                pass.set_pipeline(&self.develop);
                pass.set_bind_group(0, &self.plate.as_ref().unwrap().inputs, &[]);
                pass.draw(0..3, 0..1);
            }
        }
    }
}

#[test]
fn overdrive_has_two_banks_of_sixteen_playable_lamps() {
    models::check_mesh("Overdrive", COUPE);
    let (points, _) = models::decode(COUPE);
    let mut lamps = [[None; 16]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if p[13] == 5 {
            let x = i16::from_le_bytes([p[0], p[1]]);
            lamps[usize::from(x > 0)][p[15] as usize] = Some(p[14]);
        }
    }
    assert_eq!(lamps[0], lamps[1]);
    assert!(lamps[0].iter().all(Option::is_some));
    assert!(lamps[0].windows(2).all(|a| a[0] < a[1]));
}

#[test]
fn cradle_has_three_moving_links_and_one_pickup_per_digit() {
    models::check_mesh("Cradle", HAND);
    let (points, _) = models::decode(HAND);
    let mut links = [[false; 3]; 5];
    let mut sensors = [false; 5];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let finger = p[13] as usize;
        if finger == 0 {
            continue;
        }
        let joint = p[14] as usize;
        links[finger - 1][joint] = true;
        if p[12] == 3 && p[15] == 1 {
            assert_eq!(joint, 2);
            sensors[finger - 1] = true;
        }
    }
    assert_eq!(links, [[true; 3]; 5]);
    assert_eq!(sensors, [true; 5]);
}

#[test]
fn splice_has_two_reels_with_independent_meters_and_lamps() {
    models::check_mesh("Splice", TAPE);
    let (points, _) = models::decode(TAPE);
    let mut reels = [[false; 3]; 2];
    let mut lamps = [[false; 3]; 2];
    let mut meters = [false; 2];
    let mut keys = [false; 7];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let i = p[14] as usize;
        match p[13] {
            1..=3 => reels[i][p[13] as usize - 1] = true,
            6 => meters[i] = true,
            8 => keys[i] = true,
            9 => lamps[i][p[15] as usize] = true,
            _ => {}
        }
    }
    assert_eq!(reels, [[true; 3]; 2]);
    assert_eq!(lamps, [[true; 3]; 2]);
    assert_eq!(meters, [true; 2]);
    assert_eq!(keys, [true; 7]);
}

#[test]
fn kiln_has_twelve_closed_double_walled_collars() {
    models::check_mesh("Kiln", BOTTLE);
    let (points, faces) = models::decode(BOTTLE);
    let mut sides = [[false; 2]; 12];
    let stride = models::CARVING.array_stride as usize;
    let mut edges = std::collections::HashSet::new();
    for tri in faces.chunks_exact(6) {
        let [a, b, c] = [0, 2, 4].map(|i| u16::from_le_bytes([tri[i], tri[i + 1]]));
        let p = &points[a as usize * stride..];
        if p[13] != 1 {
            continue;
        }
        for (from, to) in [(a, b), (b, c), (c, a)] {
            let v = &points[from as usize * stride..];
            assert_eq!(v[13..=14], p[13..=14]);
            sides[p[14] as usize][usize::from(v[15] > 127)] = true;
            if !edges.remove(&(to, from)) {
                assert!(edges.insert((from, to)));
            }
        }
    }
    assert_eq!(sides, [[true; 2]; 12]);
    assert!(edges.is_empty());
}

#[test]
fn feedback_has_two_octaves_six_strings_and_two_double_coils() {
    models::check_mesh("Feedback", GUITAR);
    let (points, _) = models::decode(GUITAR);
    let mut frets = [false; 25];
    let mut pegs = [false; 6];
    let mut coils = [[[false; 6]; 2]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let j = p[14] as usize;
        let x = i16::from_le_bytes([p[0], p[1]]) as f32 * (2. / 32767.);
        match p[13] {
            3 => {
                let width = if j == 0 { 0.0111 } else { 0.0042 };
                let stop = -0.89 + 1.92 * (-(j as f32) / 12.).exp2();
                assert!((x - stop).abs() < width, "Misplaced fret {j}");
                frets[j] = true;
            }
            5 => pegs[j] = true,
            6 if p[15] != 0 => {
                let right = x > [-0.758, -0.531][j];
                coils[j][usize::from(right)][(p[15] - 1) as usize] = true;
            }
            _ => {}
        }
    }
    assert_eq!(frets, [true; 25]);
    assert_eq!(pegs, [true; 6]);
    assert_eq!(coils, [[[true; 6]; 2]; 2]);
}

#[test]
fn simulcast_has_a_bowed_screen_and_two_tunable_dials() {
    models::check_mesh("Simulcast", RECEIVER);
    let (points, _) = models::decode(RECEIVER);
    let mut dials = [false; 2];
    let mut lamps = [false; 3];
    let (mut center, mut rim) = (false, false);
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let j = p[14] as usize;
        match p[13] {
            4 => {
                let [x, y, z] =
                    [0, 2, 4].map(|i| i16::from_le_bytes([p[i], p[i + 1]]) as f32 * (2. / 32767.));
                let radius = (x + 0.137).hypot(y);
                center |= radius < 0.05 && z > 0.601;
                rim |= radius > 0.713 && z < 0.51;
            }
            6 => dials[j] = true,
            7 => lamps[j] = true,
            _ => {}
        }
    }
    assert!(center && rim);
    assert_eq!(dials, [true; 2]);
    assert_eq!(lamps, [true; 3]);
}

#[test]
fn ricochet_has_a_contact_lens_on_each_post() {
    models::check_mesh("Ricochet", POST);
    let (points, _) = models::decode(POST);
    let mut shaft = false;
    let mut lamp = false;
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let [x, y, z] =
            [0, 2, 4].map(|i| i16::from_le_bytes([p[i], p[i + 1]]) as f32 * (2. / 32767.));
        if p[13] == 3 {
            shaft = true;
            assert!((x.hypot(y) - 0.113).abs() < 0.0001);
        }
        lamp |= p[13] == 5 && z > 0.5;
    }
    assert!(shaft && lamp);
}

#[test]
fn pursuit_plants_each_paw_and_has_two_phases_of_flight() {
    models::check_mesh("Pursuit", CAT);
    let (points, _) = models::decode(CAT);
    let mut bound = [false; 128];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        bound[p[15] as usize] = true;
    }
    assert!(bound.iter().all(|b| *b));
    let anchor = |frame: usize, slot: usize| {
        let start = (frame % 32 * 128 + slot) * 8;
        let data = &super::GAIT[start..start + 8];
        let f = |i: usize| i16::from_le_bytes([data[i], data[i + 1]]) as f32 / 32767.;
        (f(0) * 2., f(2) * 2., f(4), f(6))
    };
    for frame in 0..32 {
        for slot in 0..128 {
            let (x, y, c, s) = anchor(frame, slot);
            let (u, v, a, b) = anchor(frame + 1, slot);
            assert!((c * c + s * s - 1.).abs() < 0.0001);
            assert!((x - u).hypot(y - v) < 0.253 && c * a + s * b > 0.57);
        }
    }
    // A paw moving backwards by one frame of ground speed is at rest
    // on the track. Two contacts on each side of the compressed pose.
    for (slot, start) in [(53, 19), (76, 21), (99, 4), (122, 6)] {
        for i in start..start + 4 {
            let (x, y, ..) = anchor(i, slot);
            let next = anchor(i + 1, slot);
            assert!((y - 0.05).abs() < 0.004);
            assert!((x - next.0 - 5.35 / 32.).abs() < 0.006);
        }
        for frame in [0, 16] {
            assert!(anchor(frame, slot).1 > 0.109);
        }
    }
    assert!(anchor(16, 7).1 > anchor(0, 7).1 + 0.081);
}

#[test]
fn silicon_has_a_sink_at_each_address_and_a_wire_to_every_lead() {
    models::check_mesh("Silicon", CHIP);
    let (points, _) = models::decode(CHIP);
    let mut cells = [[false; 64]; 3];
    let mut pins = [[false; 32]; 3];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let (tag, id) = (p[13] as usize, p[14] as usize);
        match tag {
            1 | 2 => (),
            3..=5 => pins[tag - 3][id] = true,
            6..=8 => {
                cells[tag - 6][id] = true;
                for axis in 0..2 {
                    let bit = |i: usize| (id >> (i - axis)) & 1;
                    let index = 4 * bit(5) + 2 * bit(3) + bit(1);
                    let expected = 0.2 * (index as f32 - 3.5);
                    let start = axis * 2;
                    let coordinate =
                        i16::from_le_bytes([p[start], p[start + 1]]) as f32 * 2. / 32767.;
                    assert!((coordinate - expected).abs() < 0.099);
                }
            }
            _ => panic!("unexpected die section {tag}"),
        }
    }
    assert!(pins.iter().flatten().all(|p| *p));
    assert!(cells.iter().flatten().all(|p| *p));
}

#[test]
fn pavo_has_one_plume_per_note_and_a_pair_of_moving_wings() {
    models::check_mesh("Pavo", PEACOCK);
    let (points, _) = models::decode(PEACOCK);
    let mut plumes = [false; 12];
    let mut wings = [[false; 13]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        match p[13] {
            0 | 1 => (),
            2 => plumes[p[14] as usize] = true,
            3 => wings[p[15] as usize][p[14] as usize] = true,
            tag => panic!("unexpected peacock part {tag}"),
        }
    }
    assert!(plumes.iter().all(|v| *v));
    assert!(wings.iter().flatten().all(|v| *v));
}

#[test]
fn funambule_has_matching_limbs_and_a_tongue_at_every_track() {
    models::check_mesh("Funambule", DANCER);
    let (points, _) = models::decode(DANCER);
    let mut teeth = [false; 32];
    let mut legs = [[false; 3]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let id = p[14] as usize;
        match p[13] {
            0 | 1 | 10..=12 => (),
            2 => {
                let x = i16::from_le_bytes([p[0], p[1]]) as f32 * 2. / 32767.;
                assert!((x - (id as f32 - 15.5) * 0.077).abs() < 0.031);
                teeth[id] = true;
            }
            13..=15 => legs[id][(p[13] - 13) as usize] = true,
            tag => panic!("unexpected movement {tag}"),
        }
    }
    assert!(teeth.iter().all(|v| *v));
    assert!(legs.iter().flatten().all(|v| *v));
}

#[test]
fn enfilade_has_a_twelve_note_rose_and_detachable_jambs() {
    models::check_mesh("Enfilade", LEAF);
    let (points, _) = models::decode(LEAF);
    let mut jewels = [false; 12];
    let mut parts = [false; 5];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        parts[p[13] as usize] = true;
        if p[13] == 1 && p[12] == 3 {
            jewels[p[14] as usize] = true;
        }
    }
    assert!(jewels.into_iter().chain(parts).all(|present| present));
}
