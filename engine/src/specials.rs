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
// One edge per frequency bin. A finer screen grid reruns the same
// background shader on adjacent pixels of nearly every strip.
const INTERVALS: u32 = super::BANDS as u32 - 1;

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
    sounding: [Layer; 5],
    tether: [Layer; 4],
    khipu: [Layer; 6],
    dubplate: [Layer; 4],
    augury: [Layer; 4],
    coronet: [Layer; 4],
    lupine: [Layer; 3],
    terminus: [Layer; 1],
    equilibrium: [Layer; 2],
    radiograph: [Layer; 2],
    vitreous: [Layer; 2],
    sisyphus: [Layer; 1],
    conduit: [Layer; 1],
    mortise: [Layer; 3],
    spindrift: [Layer; 3],
    serpentine: [Layer; 4],
    scalata: [Layer; 1],
    cyclide: [Layer; 2],
    nightfall: [Layer; 1],
    maat: [Layer; 4],
    brewster: [Layer; 3],
    repartee: [Layer; 4],
    oculus: [Layer; 2],
    shigure: [Layer; 4],
    chladni: [Layer; 3],
    scatter: ComputePipeline,
    sand: Option<BindGroup>,
    chronos: [Layer; 1],
    plecotus: [Layer; 2],
    dodecaplex: [Layer; 2],
    knossos: [Layer; 2],
    meridian: [Layer; 3],
    lale: [Layer; 3],
    longwu: [Layer; 2],
    isobar: [Layer; 2],
    frustule: [Layer; 2],
    schlieren: [Layer; 2],
    caracole: [Layer; 4],
    marquetry: [Layer; 3],
    tangram: [Layer; 3],
    arcology: [Layer; 4],
    confocal: [Layer; 4],
    glissade: [Layer; 4],
    klein: [Layer; 2],
    matryoshka: [Layer; 2],
    leonis: [Layer; 5],
    arachne: [Layer; 5],
    miura: [Layer; 4],
    kineograph: [Layer; 4],
    faro: [Layer; 2],
    anura: [Layer; 4],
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
        Ziggurat | Silicon | Pascal | Intaglio | Vitreous | Conduit | Mortise | Marquetry => 2.,
        Syzygy | Lamella | Kiln | Collider | Whorl | Tether | Dubplate | Coronet | Equilibrium
        | Cyclide | Brewster | Oculus | Plecotus | Dodecaplex | Meridian | Longwu => 3.,
        Cradle | Splice | Dendrite | Klecks | Lupine | Scalata | Nightfall | Repartee | Shigure
        | Chronos | Isobar => 4.,
        Nightline | Pursuit | Overdrive | Funambule | Feedback | Augury | Radiograph
        | Spindrift | Knossos | Lale | Frustule | Arcology | Klein | Leonis
        | Arachne | Kineograph | Faro | Anura => 5.,
        Cinnabar | Ochre | Glycerin | Remanence | Sounding | Sisyphus | Serpentine | Chladni
        | Schlieren | Glissade | Matryoshka | Miura => 6.,
        Perpetuum | Ricochet | Pavo | Khipu | Caracole | Tangram | Confocal => 7.,
        Simulcast | Formant | Echo | Terminus => 8.,
        Enfilade => 9.,
        Maat => 10.,
    }
}

const STARLING: &[u8] = include_bytes!("sculptures/augury.mesh");
const PENDANT: &[u8] = include_bytes!("sculptures/coronet.mesh");
const MOONSTONES: &[u8] = include_bytes!("sculptures/lupine.mesh");
const DOMINO: &[u8] = include_bytes!("sculptures/equilibrium.mesh");
const SHARK: &[u8] = include_bytes!("sculptures/radiograph.mesh");
const PRISMS: &[u8] = include_bytes!("sculptures/vitreous.mesh");
const TIMBERS: &[u8] = include_bytes!("sculptures/mortise.mesh");
const CLIPPER: &[u8] = include_bytes!("sculptures/spindrift.mesh");
const TAPER: &[u8] = include_bytes!("sculptures/serpentine.mesh");
const SCALES: &[u8] = include_bytes!("sculptures/maat.mesh");
const CLOCKWORK: &[u8] = include_bytes!("sculptures/brewster.mesh");
const NEON: &[u8] = include_bytes!("sculptures/repartee.mesh");
const COFFERS: &[u8] = include_bytes!("sculptures/oculus.mesh");
const SOUNDING_PLATE: &[u8] = include_bytes!("sculptures/chladni.mesh");
const LONG_EARS: &[u8] = include_bytes!("sculptures/plecotus.mesh");
const TWELVE_RINGS: &[u8] = include_bytes!("sculptures/dodecaplex.mesh");
const VAULT: &[u8] = include_bytes!("sculptures/knossos.mesh");
const MAP_TILES: &[u8] = include_bytes!("sculptures/meridian.mesh");
const PARADE: &[u8] = include_bytes!("sculptures/longwu.mesh");
const DELTAS: &[u8] = include_bytes!("sculptures/schlieren.mesh");
const CHARGER: &[u8] = include_bytes!("sculptures/caracole.mesh");
const TANS: &[u8] = include_bytes!("sculptures/tangram.mesh");
const STATION: &[u8] = include_bytes!("sculptures/arcology.mesh");
const MIRRORS: &[u8] = include_bytes!("sculptures/confocal.mesh");
const SKATER: &[u8] = include_bytes!("sculptures/glissade.mesh");
const DOLL: &[u8] = include_bytes!("sculptures/matryoshka.mesh");
const SUN_LION: &[u8] = include_bytes!("sculptures/leonis.mesh");
const WEAVER: &[u8] = include_bytes!("sculptures/arachne.mesh");
const PROBE: &[u8] = include_bytes!("sculptures/miura.mesh");
const DECK: &[u8] = include_bytes!("sculptures/faro.mesh");
const FROG: &[u8] = include_bytes!("sculptures/anura.mesh");
// Three vec4s in ChGrain. One coarse and one smaller grain per seed.
const GRAIN_STRIDE: u64 = 48;
const DUST: u32 = super::chladni::GRAINS as u32 * 2;
const PIN_COLUMNS: usize = 119;
const PIN_ROWS: usize = 111;
const PINS: &[u8; PIN_ROWS * PIN_COLUMNS * 8] = include_bytes!("sculptures/intaglio.pins");
const ORCA: &[u8] = include_bytes!("sculptures/sounding.mesh");
const EVA: &[u8] = include_bytes!("sculptures/tether.mesh");
const BIGHT: &[u8] = include_bytes!("sculptures/khipu.mesh");
const PLINTH: &[u8] = include_bytes!("sculptures/dubplate.mesh");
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
        // The dust field becomes an instanced vertex buffer in the
        // same submission. Only a visit to Chladni needs the storage.
        let grains = surface(
            "chGrain",
            "chGlitter",
            strip,
            &[VertexBufferLayout {
                array_stride: GRAIN_STRIDE,
                step_mode: VertexStepMode::Instance,
                attributes: &vertex_attr_array![0=>Float32x4,1=>Float32x4,2=>Float32x4],
            }],
        );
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
            sounding: [
                ribbon("soFleck", "soSpray", 1, 512),
                ribbon("soCurl", "soBarrel", 48, 24 * 6),
                ribbon("soSea", "soWater", 448, 6),
                sculpture("soBreach", "soPrint", ORCA, Some(Face::Back)),
                solid("specialSky", "soSun", 3, 1),
            ],
            tether: [
                sculpture("teSuit", "teFabric", EVA, Some(Face::Back)),
                ribbon("teLifeline", "teSignal", 320, 9),
                ribbon("teCorona", "teVeil", 416, 2),
                solid("specialSky", "teSpace", 3, 1),
            ],
            khipu: [
                Layer {
                    instances: 32 * 5,
                    ..sculpture("khTie", "khFiber", BIGHT, Some(Face::Back))
                },
                ribbon("khPly", "khFiber", 96, 32 * 4),
                ribbon("khHeader", "khFiber", 512, 5),
                ribbon("khTassel", "khFiber", 16, 32 * 9),
                ribbon("khLink", "khFiber", 48, 32 * 4),
                solid("specialSky", "khIndigo", 3, 1),
            ],
            dubplate: [
                sculpture("dbDeck", "dbCase", PLINTH, Some(Face::Back)),
                ribbon("dbTrack", "dbCut", 160, 64),
                ribbon("dbTrace", "dbScope", 255, 2),
                solid("specialSky", "dbRoom", 3, 1),
            ],
            augury: [
                Layer {
                    instances: 55,
                    ..sculpture("muStarling", "muPlumage", STARLING, Some(Face::Back))
                },
                ribbon("muWire", "muCopper", 384, 5),
                ribbon("muVic", "muGlint", 6, 128 * 16),
                solid("specialSky", "muTwilight", 3, 1),
            ],
            coronet: [
                sculpture("cnPear", "cnGlass", PENDANT, Some(Face::Back)),
                ribbon("cnJet", "cnSpray", 1, 20 * 8),
                ribbon("cnSheet", "cnFluid", 240, 36 * 2),
                solid("specialSky", "cnLake", 3, 1),
            ],
            lupine: [
                sculpture("lyStone", "lyHematite", MOONSTONES, Some(Face::Back)),
                ribbon("lyBreath", "lySteam", 128, 39),
                solid("specialSky", "lyMoon", 3, 1),
            ],
            terminus: [layer("screen", "tmPrint", 3, 1)],
            equilibrium: [
                Layer {
                    instances: 31 * 31,
                    ..sculpture("eqDomino", "eqLacquer", DOMINO, Some(Face::Back))
                },
                solid("specialSky", "eqSlate", 3, 1),
            ],
            radiograph: [
                sculpture("xrShark", "xrExpose", SHARK, None),
                solid("xrWater", "xrTrench", 3, 1),
            ],
            vitreous: [
                sculpture("viPrism", "viDevelop", PRISMS, Some(Face::Back)),
                solid("specialSky", "viAfterglow", 3, 1),
            ],
            sisyphus: [layer("sbStage", "sbClay", 4, 2)],
            conduit: [layer("cdtValves", "cdtVein", 130, 128)],
            mortise: [
                Layer {
                    instances: 3,
                    ..sculpture("moTimber", "moInlay", TIMBERS, Some(Face::Back))
                },
                ribbon("moFiligree", "moFlux", 52, 2 * 6 * 3),
                solid("specialSky", "moChamber", 3, 1),
            ],
            spindrift: [
                sculpture("sdClipper", "sdType", CLIPPER, None),
                ribbon("sdWave", "sdOcean", 192, 72),
                solid("specialSky", "sdGale", 3, 1),
            ],
            serpentine: [
                sculpture("seMask", "seBrass", TAPER, Some(Face::Back)),
                ribbon("seShawl", "seSilk", 94, 2 * 67),
                solid("seSpark", "seFirefly", 6, 576),
                solid("specialSky", "seLamp", 3, 1),
            ],
            scalata: [ribbon("scPleat", "scPrint", 64, 96)],
            cyclide: [
                ribbon("cyLoop", "cyFire", 192, 96),
                solid("specialSky", "cySpace", 3, 1),
            ],
            nightfall: [layer("nfSeam", "nfPostcard", 130, 128)],
            maat: [
                sculpture("maWeigh", "maGlaze", SCALES, Some(Face::Back)),
                ribbon("maFlight", "maFlightInk", 26, 104),
                solid("maMote", "maMoteInk", 6, 512),
                solid("specialSky", "maVault", 3, 1),
            ],
            brewster: [
                sculpture("brWheel", "brStress", CLOCKWORK, Some(Face::Back)),
                ribbon("brRay", "brSpectrum", 72, 36),
                solid("specialSky", "brScope", 3, 1),
            ],
            repartee: [
                Layer {
                    instances: 2,
                    ..sculpture("rpTube", "rpGlass", NEON, Some(Face::Back))
                },
                ribbon("rpAir", "rpRibbon", 128, 5),
                solid("rpSpark", "rpNote", 6, 64),
                solid("specialSky", "rpStreet", 3, 1),
            ],
            oculus: [
                sculpture("qaRaise", "qaPaint", COFFERS, Some(Face::Back)),
                solid("specialSky", "qaNight", 3, 1),
            ],
            shigure: [
                layer("specialSky", "sgPavement", 3, 1),
                layer("sgWalk", "sgFeet", 4, 60 * 16),
                // A last canopy rises through the centre of the crossing.
                layer("sgWalk", "sgUmbrella", 4, 60 * 16 + 1),
                layer("sgDrop", "sgRain", 4, 1739),
            ],
            scatter: d.create_compute_pipeline(&ComputePipelineDescriptor {
                label: Some("Chladni grains"),
                layout: None,
                module: &stages["chScatter"],
                entry_point: Some("chScatter"),
                compilation_options: Default::default(),
                cache: None,
            }),
            sand: None,
            chladni: [
                sculpture("chInstrument", "chBrass", SOUNDING_PLATE, Some(Face::Back)),
                Layer::new(grains, 6, DUST),
                solid("specialSky", "chRoom", 3, 1),
            ],
            chronos: [layer("csShutter", "csTime", 2 * 769, 1)],
            plecotus: [
                sculpture("pcFly", "pcFur", LONG_EARS, Some(Face::Back)),
                ribbon("pcScan", "pcGlow", INTERVALS, 1),
            ],
            dodecaplex: [
                Layer {
                    instances: 10,
                    ..sculpture("dpLift", "dpCut", TWELVE_RINGS, Some(Face::Back))
                },
                ribbon("dpLamp", "dpVoid", 240, 1),
            ],
            knossos: [
                sculpture("knVault", "knGild", VAULT, Some(Face::Back)),
                ribbon("knFrieze", "knPlaster", INTERVALS, 1),
            ],
            meridian: [
                sculpture("mrTurn", "mrChart", MAP_TILES, Some(Face::Back)),
                ribbon("mrPath", "mrBeacon", 96, 24),
                ribbon("mrSpace", "mrSky", INTERVALS + 2, 1),
            ],
            lale: [
                layer("laRake", "laPool", 2 * (INTERVALS + 1), 1),
                layer("laHead", "laGarden", 4, 8),
                layer("laPage", "laLeaf", 4, 1),
            ],
            longwu: [
                sculpture("lwPlayer", "lwPaint", PARADE, Some(Face::Back)),
                ribbon("lwCourt", "lwVelvet", INTERVALS, 1),
            ],
            isobar: [
                layer("ibScope", "ibSky", 4, 1),
                layer("ibPoint", "ibDial", 4, 4),
            ],
            frustule: [
                layer("ftScope", "ftField", 4, 1),
                // A lead specimen and two trailing pairs of 276 valves.
                layer("ftLens", "ftSilica", 4, 5 * 276),
            ],
            schlieren: [
                Layer {
                    instances: 2,
                    ..sculpture("slFly", "slPaint", DELTAS, Some(Face::Back))
                },
                solid("slFlow", "slShadow", 3, 1),
            ],
            caracole: [
                Layer {
                    instances: 4,
                    ..sculpture("caCanter", "caGilt", CHARGER, Some(Face::Back))
                },
                solid("caSquare", "caMarble", 36, 64),
                ribbon("caTop", "caCanvas", 128, 7),
                solid("specialSky", "caMidway", 3, 1),
            ],
            marquetry: [
                ribbon("mkCrown", "mkHead", 1, 1),
                ribbon("mkFold", "mkInlay", 12, 2 * 10 * 13 * 13),
                solid("specialSky", "mkResin", 3, 1),
            ],
            tangram: [
                sculpture("tgCut", "tgFacet", TANS, Some(Face::Back)),
                solid("tgUnder", "tgLight", 6, 7),
                solid("specialSky", "tgNight", 3, 1),
            ],
            arcology: [
                solid("acBlock", "acTower", 24, 64 * 20 * 2),
                ribbon("acLand", "acRoad", 64, 1),
                sculpture("acDeploy", "acHull", STATION, Some(Face::Back)),
                solid("specialSky", "acDawn", 3, 1),
            ],
            confocal: [
                sculpture("cfReflect", "cfSilver", MIRRORS, Some(Face::Back)),
                ribbon("cfRoute", "cfWire", 21, 256),
                ribbon("cfShot", "cfPearl", 1, 2 * 128 * 4),
                solid("specialSky", "cfAurora", 3, 1),
            ],
            glissade: [
                Layer {
                    instances: 2,
                    ..sculpture("gsDance", "gsGlass", SKATER, None)
                },
                ribbon("gsCut", "gsEtch", 1380, 3),
                ribbon("gsSpray", "gsSnow", 1, 256),
                solid("specialSky", "gsLake", 3, 1),
            ],
            klein: [
                ribbon("klSurface", "klPhosphor", 128, 64),
                solid("specialSky", "klSpace", 3, 1),
            ],
            matryoshka: [
                Layer {
                    instances: 4,
                    ..sculpture("mtTurn", "mtVarnish", DOLL, Some(Face::Back))
                },
                solid("specialSky", "mtStage", 3, 1),
            ],
            leonis: [
                sculpture("lnMask", "lnBronze", SUN_LION, Some(Face::Back)),
                ribbon("lnTube", "lnBrass", 256, 12),
                ribbon("lnJet", "lnFire", 18, 256),
                ribbon("lnAsh", "lnSpark", 1, 640),
                solid("specialSky", "lnSmoke", 3, 1),
            ],
            arachne: [
                sculpture("arWeaver", "arEnamel", WEAVER, Some(Face::Back)),
                ribbon("arDew", "arLens", 1, 608),
                ribbon("arSpiral", "arThread", 4, 608),
                ribbon("arRadial", "arThread", 27, 32),
                solid("specialSky", "arBower", 3, 1),
            ],
            miura: [
                sculpture("miCraft", "miCoating", PROBE, Some(Face::Back)),
                ribbon("miFold", "miCell", 1, 512),
                ribbon("miLoop", "miHydrogen", 48, 96),
                solid("specialSky", "miSun", 3, 1),
            ],
            kineograph: [
                layer("kgSheet", "kgPaper", 4, 1),
                layer("kgPose", "kgPrint", 4, 9),
                layer("kgDrop", "kgSplash", 4, 288),
                layer("kgSheet", "kgBinding", 4, 1),
            ],
            faro: [
                Layer {
                    instances: 52,
                    ..sculpture("faDeal", "faEngrave", DECK, Some(Face::Back))
                },
                solid("specialSky", "faVelvet", 3, 1),
            ],
            anura: [
                sculpture("anChange", "anGlaze", FROG, Some(Face::Back)),
                ribbon("anPad", "anLily", 1, 6),
                ribbon("anPearl", "anBubble", 1, 423),
                solid("specialSky", "anPool", 3, 1),
            ],
            develop: pipeline(d, stages, "screen", "specialDevelop", FORMAT, true, None),
            plate: None,
        }
    }

    // On a large display the four-sample attachments alone can exceed
    // 60 MB. Keep the pipelines and carved vertices. Release the images
    // and generated grain buffer after the last frame of a visit.
    pub(super) fn release(&mut self) {
        self.plate = None;
        self.sand = None;
        self.chladni[1].stream = None;
        self.press.release();
    }

    #[cfg(test)]
    pub(super) fn loaded(&self) -> bool {
        assert_eq!(self.sand.is_some(), self.chladni[1].stream.is_some());
        self.plate.is_some() || self.sand.is_some() || self.press.loaded()
    }

    #[cfg(test)]
    pub(super) fn light(&self) -> &Texture {
        &self.plate.as_ref().expect("render a Special first").light
    }

    // Share the flight, spectral response and lighting across all
    // six vertices. The pass ends before the layer reads its buffer.
    fn scatter_grains(&mut self, d: &Device, encoder: &mut CommandEncoder, inputs: &Inputs) {
        let bind = self.sand.get_or_insert_with(|| {
            let buffer = d.create_buffer(&BufferDescriptor {
                label: Some("Chladni sand"),
                size: u64::from(DUST) * GRAIN_STRIDE,
                usage: BufferUsages::STORAGE | BufferUsages::VERTEX,
                mapped_at_creation: false,
            });
            let bind = d.create_bind_group(&BindGroupDescriptor {
                label: Some("Chladni plate"),
                layout: &self.scatter.get_bind_group_layout(0),
                entries: &[
                    BindGroupEntry {
                        binding: 0,
                        resource: inputs.scene.as_entire_binding(),
                    },
                    BindGroupEntry {
                        binding: 1,
                        resource: inputs.music.as_entire_binding(),
                    },
                    BindGroupEntry {
                        binding: 22,
                        resource: buffer.as_entire_binding(),
                    },
                ],
            });
            self.chladni[1].stream = Some(buffer);
            bind
        });
        let mut pass = encoder.begin_compute_pass(&ComputePassDescriptor {
            label: Some("Lift the sand"),
            timestamp_writes: None,
        });
        pass.set_pipeline(&self.scatter);
        pass.set_bind_group(0, &*bind, &[]);
        pass.dispatch_workgroups(DUST.div_ceil(64), 1, 1);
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
            Special::Sounding => (&self.sounding, true),
            Special::Tether => (&self.tether, true),
            Special::Khipu => (&self.khipu, true),
            Special::Augury => (&self.augury, true),
            Special::Coronet => (&self.coronet, true),
            Special::Lupine => (&self.lupine, true),
            Special::Terminus => (&self.terminus, false),
            Special::Equilibrium => (&self.equilibrium, true),
            Special::Radiograph => (&self.radiograph, true),
            Special::Vitreous => (&self.vitreous, true),
            Special::Sisyphus => (&self.sisyphus, false),
            Special::Conduit => (&self.conduit, false),
            Special::Mortise => (&self.mortise, true),
            Special::Spindrift => (&self.spindrift, true),
            Special::Serpentine => (&self.serpentine, true),
            Special::Scalata => (&self.scalata, true),
            Special::Cyclide => (&self.cyclide, true),
            Special::Nightfall => (&self.nightfall, false),
            Special::Maat => (&self.maat, true),
            Special::Brewster => (&self.brewster, true),
            Special::Repartee => (&self.repartee, true),
            Special::Oculus => (&self.oculus, true),
            Special::Shigure => (&self.shigure, false),
            Special::Chladni => {
                self.scatter_grains(d, encoder, &inputs);
                (&self.chladni, true)
            }
            Special::Chronos => (&self.chronos, false),
            Special::Plecotus => (&self.plecotus, true),
            Special::Dodecaplex => (&self.dodecaplex, true),
            Special::Knossos => (&self.knossos, true),
            Special::Meridian => (&self.meridian, true),
            Special::Lale => (&self.lale, false),
            Special::Longwu => (&self.longwu, true),
            Special::Isobar => (&self.isobar, false),
            Special::Frustule => (&self.frustule, false),
            Special::Schlieren => (&self.schlieren, true),
            Special::Caracole => (&self.caracole, true),
            Special::Marquetry => (&self.marquetry, true),
            Special::Tangram => (&self.tangram, true),
            Special::Arcology => (&self.arcology, true),
            Special::Confocal => (&self.confocal, true),
            Special::Glissade => (&self.glissade, true),
            Special::Klein => (&self.klein, true),
            Special::Matryoshka => (&self.matryoshka, true),
            Special::Leonis => (&self.leonis, true),
            Special::Arachne => (&self.arachne, true),
            Special::Miura => (&self.miura, true),
            Special::Kineograph => (&self.kineograph, false),
            Special::Faro => (&self.faro, true),
            Special::Anura => (&self.anura, true),
            Special::Dubplate => (&self.dubplate, true),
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

#[test]
fn sounding_keeps_each_paddle_and_fluke_articulated() {
    models::check_mesh("Sounding", ORCA);
    let (points, _) = models::decode(ORCA);
    let mut pieces = [[false; 2]; 4];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        pieces[p[13] as usize][p[14] as usize] = true;
    }
    assert_eq!(pieces, [[true, false], [true, false], [true; 2], [true; 2]]);
}

#[test]
fn tether_keeps_the_visor_limbs_and_live_meters_separate() {
    models::check_mesh("Tether", EVA);
    let (points, _) = models::decode(EVA);
    let mut lights = [false; 16];
    let mut limbs = [[false; 2]; 4];
    let mut helmet = [false; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        match p[13] {
            0 if p[15] == 1 => lights[p[14] as usize] = true,
            0 => {}
            1 | 2 => helmet[p[13] as usize - 1] = true,
            3..=6 => limbs[p[13] as usize - 3][p[14] as usize] = true,
            _ => panic!("unknown pressure suit joint"),
        }
    }
    assert!(lights
        .into_iter()
        .chain(helmet)
        .chain(limbs.into_iter().flatten())
        .all(|x| x));
}

#[test]
fn khipu_uses_one_closed_loop_per_impression() {
    models::check_mesh("Khipu", BIGHT);
    let (points, _) = models::decode(BIGHT);
    // Each crossing has relief in both directions.
    let mut extent = [0i16; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let z = i16::from_le_bytes([p[4], p[5]]);
        extent[0] = extent[0].min(z);
        extent[1] = extent[1].max(z);
    }
    assert!(extent[0] < -4000 && extent[1] > 4000);
}

#[test]
fn dubplate_keeps_the_player_and_pickup_off_the_rotor() {
    models::check_mesh("Dubplate", PLINTH);
    let (points, _) = models::decode(PLINTH);
    let mut groups = [false; 3];
    let mut meter = [false; 24];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        groups[p[13] as usize] = true;
        if p[15] == 1 {
            assert_eq!(p[13], 0);
            meter[p[14] as usize] = true;
        }
    }
    assert!(groups.into_iter().chain(meter).all(|x| x));
}

#[test]
fn augury_keeps_each_primary_on_its_own_wing() {
    models::check_mesh("Augury", STARLING);
    let (points, _) = models::decode(STARLING);
    let mut primaries = [[false; 8]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if p[13] == 3 {
            primaries[p[14] as usize][p[15] as usize] = true;
        }
    }
    assert!(primaries.into_iter().flatten().all(|x| x));
}

#[test]
fn coronet_pendant_has_one_tip_and_one_smooth_pole() {
    models::check_mesh("Coronet", PENDANT);
    let (points, _) = models::decode(PENDANT);
    let poles: Vec<_> = points
        .chunks_exact(models::CARVING.array_stride as usize)
        .filter(|p| p[0..2] == [0, 0] && p[4..6] == [0, 0])
        .map(|p| i16::from_le_bytes([p[2], p[3]]))
        .collect();
    assert_eq!(poles.len(), 2);
    assert!(poles.iter().any(|&y| y > 20500));
    assert!(poles.iter().any(|&y| y < -16000));
}

#[test]
fn lupine_keeps_the_two_profiles_on_one_set_of_stones() {
    models::check_mesh("Lupine", MOONSTONES);
    let (points, _) = models::decode(MOONSTONES);
    let mut stones = [[0u8; 64]; 128];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let row = p[13] as usize;
        let y = i16::from_le_bytes([p[2], p[3]]) as f32 * 2. / 32767.;
        let center = -0.855 + (row as f32 + 0.5) * (1.69 / 128.);
        assert!((y - center).abs() < 1.69 / 128.);
        stones[row][p[15] as usize] += 1;
    }
    for course in stones {
        assert!(course.iter().any(|&count| count != 0));
        assert!(course.iter().all(|&count| count == 0 || count == 6));
    }
}

#[test]
fn equilibrium_can_pivot_about_either_foot() {
    models::check_mesh("Equilibrium", DOMINO);
    let (points, _) = models::decode(DOMINO);
    // Both top corners must reach the opposite face at the same angle.
    let mut corners = [[false; 2]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let decode = |i| i16::from_le_bytes([p[i], p[i + 1]]) as f32 * 2. / 32767.;
        let (x, y, z) = (decode(0), decode(2), decode(4));
        if (z.abs() - 0.11).abs() < 0.0001 && x > 0.37 && (y - 0.9).abs() > 0.8999 {
            corners[(z > 0.) as usize][(y > 0.9) as usize] = true;
        }
        assert!(x.abs() < 0.5);
    }
    assert!(corners.into_iter().flatten().all(|touched| touched));
}

#[test]
fn radiograph_has_a_continuous_spine_and_two_sensory_lobes() {
    models::check_mesh("Radiograph", SHARK);
    let (points, _) = models::decode(SHARK);
    let mut lobes = [false; 2];
    let mut spine = [false; 32];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let decode = |i| i16::from_le_bytes([p[i], p[i + 1]]) as f32 * 2. / 32767.;
        let (x, z) = (decode(0), decode(4));
        match p[13] {
            3 => {
                assert!(x < -1.3 && z.abs() > 0.43);
                lobes[(z > 0.) as usize] = true;
            }
            8 if (-1.1..1.).contains(&x) => spine[((x + 1.1) * (32. / 2.1)) as usize] = true,
            _ => {}
        }
    }
    assert_eq!(lobes, [true, true]);
    assert!(spine.into_iter().all(|present| present));
}

#[test]
fn vitreous_reassembles_the_two_sides_of_every_shard() {
    models::check_mesh("Vitreous", PRISMS);
    let (points, _) = models::decode(PRISMS);
    let mut faces = [[0; 2]; 241];
    let mut centers = [None; 241];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let i = p[15] as usize;
        let position = (p[13], p[14]);
        let pivot = centers[i].get_or_insert(position);
        assert_eq!(*pivot, position);
        if (p[10] as i8).unsigned_abs() == 127 {
            faces[i][(p[10] == 127) as usize] += 1;
        }
    }
    for [a, b] in faces {
        assert!(a >= 3 && a == b);
    }
    assert_eq!(centers[0], Some((128, 128)));
}

#[test]
fn mortise_has_one_timber_for_each_direction() {
    models::check_mesh("Mortise", TIMBERS);
    let (points, _) = models::decode(TIMBERS);
    let mut ends = [[false; 2]; 6];
    let mut pulls = [None; 6];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let piece = p[13] as usize;
        let axis = p[14] as usize;
        let direction = p[15] as i8 - 3;
        assert!(axis < 3 && (1..=3).contains(&direction.abs()));
        assert_eq!(*pulls[piece].get_or_insert(direction), direction);
        let x = i16::from_le_bytes([p[2 * axis], p[2 * axis + 1]]);
        if x.abs() > 16000 {
            ends[piece][usize::from(x > 0)] = true;
        }
    }
    assert!(ends.iter().all(|e| *e == [true, true]));
    assert_eq!(pulls.map(Option::unwrap), [1, -2, -3, -1, 2, 3]);
}

#[test]
fn spindrift_keeps_all_four_corners_of_each_letter() {
    models::check_mesh("Spindrift", CLIPPER);
    let (points, _) = models::decode(CLIPPER);
    let mut cloth = [0; 17];
    let mut letters = std::collections::BTreeMap::new();
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if p[13] < 16 {
            continue;
        }
        let sail = p[14] as usize;
        cloth[sail] += 1;
        let column = p[15] >> 2;
        let corner = p[15] & 3;
        let mask = letters.entry((sail, p[13], column)).or_insert(0u8);
        assert_eq!(*mask & (1 << corner), 0);
        *mask |= 1 << corner;
    }
    assert!(cloth.into_iter().all(|n| n > 0));
    assert_eq!(letters.len(), 1956);
    assert!(letters.values().all(|&mask| mask == 15));
}

#[test]
fn serpentine_has_two_complete_batons() {
    models::check_mesh("Serpentine", TAPER);
    let (points, _) = models::decode(TAPER);
    let mut joints = [[false; 3]; 2];
    let mut tips = [false; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if !(2..=4).contains(&p[13]) {
            continue;
        }
        let side = p[14] as usize;
        let x = i16::from_le_bytes([p[0], p[1]]);
        assert_eq!(x > 0, side == 1);
        joints[side][p[13] as usize - 2] = true;
        if p[13] == 4 && x.abs() > 16_320 {
            tips[side] = true;
        }
    }
    assert_eq!(joints, [[true; 3]; 2]);
    assert_eq!(tips, [true, true]);
}

#[test]
fn maat_has_two_pans_and_a_full_plume() {
    models::check_mesh("Maat", SCALES);
    let (points, _) = models::decode(SCALES);
    let mut pans = [false; 2];
    let mut barbs = [false; 53];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let x = i16::from_le_bytes([p[0], p[1]]);
        match p[13] {
            0 | 1 => (),
            2 => {
                assert_eq!(x > 0, p[14] == 1);
                pans[p[14] as usize] = true;
            }
            3 => assert!(x < 0),
            4 => {
                assert!(x > 0);
                barbs[p[15] as usize] = true;
            }
            _ => panic!("unknown attachment"),
        }
    }
    assert!(pans.iter().chain(&barbs).all(|&v| v));
}

#[test]
fn brewster_mesh_has_a_sun_six_satellites_and_an_annulus() {
    models::check_mesh("Brewster", CLOCKWORK);
    let (points, _) = models::decode(CLOCKWORK);
    let mut wheels = [0; 8];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let i = p[13] as usize;
        assert!(wheels[i] == 0 || wheels[i] == p[14]);
        wheels[i] = p[14];
    }
    assert_eq!(wheels, [36, 18, 18, 18, 18, 18, 18, 72]);
    // Both meshes share one pitch module, and equally spaced
    // pinions can all seat simultaneously.
    assert_eq!(wheels[0] + 2 * wheels[1], wheels[7]);
    assert_eq!((wheels[0] + wheels[7]) % 6, 0);
}

#[test]
fn brewster_glass_is_sealed_at_the_root_of_every_tooth() {
    // The bevel has split normals. Use the baked positions to pair
    // edges on either side of each seam.
    let (points, faces) = models::decode(CLOCKWORK);
    let stride = models::CARVING.array_stride as usize;
    let mut edges = std::collections::HashSet::new();
    let mut glass = [false; 8];
    for triangle in faces.chunks_exact(6) {
        let [a, b, c] = [0, 2, 4].map(|i| {
            let id = u16::from_le_bytes([triangle[i], triangle[i + 1]]);
            &points[id as usize * stride..][..stride]
        });
        if a[15] != 0 {
            continue;
        }
        glass[a[13] as usize] = true;
        for (from, to) in [(a, b), (b, c), (c, a)] {
            assert_eq!(from[12..16], a[12..16]);
            assert!(edges.insert((a[13], &from[..6], &to[..6])));
        }
    }
    assert_eq!(glass, [true; 8]);
    for &(wheel, a, b) in &edges {
        assert!(
            edges.contains(&(wheel, b, a)),
            "Open tooth on wheel {wheel}"
        );
    }
}

#[test]
fn repartee_has_distinct_glass_runs_for_every_key_and_valve() {
    models::check_mesh("Repartee", NEON);
    let (points, _) = models::decode(NEON);
    let mut lit = [false; 17];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if p[15] == 255 {
            lit[p[13] as usize] = true;
        }
    }
    for tube in [0, 1, 2, 3, 4, 6, 8, 10, 12, 14, 16, 5, 7, 9] {
        assert!(lit[tube]);
    }
}

#[test]
fn oculus_has_all_six_projections_of_the_unit_square() {
    use std::collections::BTreeSet;
    models::check_mesh("Oculus", COFFERS);
    let (points, _) = models::decode(COFFERS);
    let mut cells = BTreeSet::new();
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let (a, b) = (p[13] / 4, p[13] % 4);
        assert!(a < b);
        assert_eq!(p[12] == 8, b - a == 2);
        cells.insert((p[13], p[14], p[15]));
    }
    let mut faces = [0; 12];
    for (direction, _, _) in cells {
        faces[direction as usize] += 1;
    }
    assert_eq!(faces, [0, 54, 80, 54, 0, 0, 54, 80, 0, 0, 0, 54]);
}

#[test]
fn chladni_bow_meets_the_plate() {
    models::check_mesh("Chladni", SOUNDING_PLATE);
    let (points, _) = models::decode(SOUNDING_PLATE);
    let mut edge = i16::MIN;
    let mut hair = i16::MAX;
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let x = i16::from_le_bytes([p[0], p[1]]);
        match p[13] {
            1 => edge = edge.max(x),
            3 if p[12] == 6 => hair = hair.min(x), // Silver bow hair, excluding the frog.
            _ => (),
        }
    }
    assert_eq!(edge, hair);
}

#[test]
fn plecotus_has_two_identical_sets_of_wing_sails_and_digits() {
    models::check_mesh("Plecotus", LONG_EARS);
    let (points, _) = models::decode(LONG_EARS);
    let mut counts = [[[0; 8]; 2]; 2];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        if matches!(p[13], 3 | 4) {
            counts[(p[13] - 3) as usize][p[14] as usize][p[15] as usize] += 1;
        }
    }
    for [left, right] in counts {
        assert_eq!(left, right);
        assert!(left[..7].iter().all(|&n| n > 50));
    }
    assert!(counts[0][0][7] > 50);
}

#[test]
fn dodecaplex_tiles_the_three_sphere_in_twelve_cycles_of_ten() {
    // Decode the ring representatives from the Blender masters. Each cell
    // should find exactly twelve nearest neighbours, one across each face.
    models::check_mesh("Dodecaplex", TWELVE_RINGS);
    let (points, _) = models::decode(TWELVE_RINGS);
    let mut seeds = [None; 12];
    let a = (1. + 5_f64.sqrt()) / 4.;
    let c = a - 0.5;
    let digit = [-1., -a, -0.5, -c, 0., c, 0.5, a, 1.];
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        let ring = &mut seeds[p[13] as usize];
        let (i, j) = (p[14] as usize, p[15] as usize);
        let seed = [digit[i / 9], digit[i % 9], digit[j / 9], digit[j % 9]];
        assert_eq!(*ring.get_or_insert(seed), seed);
    }
    let mut sites = Vec::new();
    for start in seeds.map(Option::unwrap) {
        let mut v = start;
        for _ in 0..10 {
            sites.push(v);
            let [x, y, z, w] = v;
            v = [
                a * x + c * y - 0.5 * z,
                a * y + 0.5 * w - c * x,
                a * z + c * w + 0.5 * x,
                a * w - 0.5 * y - c * z,
            ];
        }
        assert!(v.iter().zip(start).all(|(x, y)| (x - y).abs() < 1e-9));
    }
    for (i, p) in sites.iter().enumerate() {
        let mut neighbors = 0;
        for (j, q) in sites.iter().enumerate() {
            if i == j {
                continue;
            }
            let angle = p.iter().zip(q).map(|(x, y)| x * y).sum::<f64>();
            assert!(angle <= a + 1e-9);
            neighbors += usize::from((angle - a).abs() < 1e-9);
        }
        assert_eq!(neighbors, 12);
    }
}

#[test]
fn knossos_has_four_articulated_hooves_and_two_reaching_hands() {
    models::check_mesh("Knossos", VAULT);
    let (vertices, _) = models::decode(VAULT);
    let mut hooves = [[false; 4]; 4];
    let mut limbs = [[false; 2]; 6];
    for p in vertices.chunks_exact(models::CARVING.array_stride as usize) {
        match p[13] {
            i @ 3..=6 => hooves[(i - 3) as usize][p[14] as usize] = true,
            i @ 13..=18 => limbs[(i - 13) as usize][p[14] as usize] = true,
            _ => {}
        }
    }
    assert!(hooves.into_iter().flatten().all(|x| x));
    assert!(limbs.into_iter().flatten().all(|x| x));
}

#[test]
fn meridian_turns_complete_slices_without_swapping_tiles() {
    models::check_mesh("Meridian", MAP_TILES);
    let (vertices, _) = models::decode(MAP_TILES);
    let mut turns = [None; 64];
    let mut charts = [0_u8; 64];
    for v in vertices.chunks_exact(models::CARVING.array_stride as usize) {
        let i = v[14] as usize;
        let mask = (v[13] as u16) | (((v[15] & 15) as u16) << 8);
        assert_eq!(*turns[i].get_or_insert(mask), mask);
        if v[15] & 16 != 0 {
            let n = v[8..11].iter().position(|x| *x != 0).unwrap();
            charts[i] |= 1 << n;
        }
    }
    let mut positions =
        std::array::from_fn::<_, 64, _>(|i| [i / 16, i / 4 % 4, i % 4].map(|v| 2 * v as i32 - 3));
    for (i, point) in positions.iter().enumerate() {
        for (j, x) in point.iter().enumerate() {
            assert_eq!(charts[i] & (1 << j) != 0, x.abs() == 3);
        }
    }
    let turns = turns.map(Option::unwrap);
    for step in 0..12 {
        let axis = step % 3;
        let mut slice = None;
        let mut moving = 0;
        for (position, mask) in positions.iter_mut().zip(turns) {
            if mask & (1 << step) == 0 {
                continue;
            }
            assert_eq!(*slice.get_or_insert(position[axis]), position[axis]);
            moving += 1;
            let (a, b) = ((axis + 1) % 3, (axis + 2) % 3);
            let sign = if step % 2 == 0 { 1 } else { -1 };
            (position[a], position[b]) = (-sign * position[b], sign * position[a]);
        }
        assert_eq!(moving, 16);
        for i in 0..64 {
            assert!(!positions[..i].contains(&positions[i]));
        }
    }
}

#[test]
fn longwu_has_a_carrier_and_staff_for_every_hoop_and_the_lantern() {
    models::check_mesh("Longwu", PARADE);
    let (points, _) = models::decode(PARADE);
    let mut staff = [false; 12];
    let mut people = [0u8; 12];
    let mut rings = [false; 11];
    for v in points.chunks_exact(models::CARVING.array_stride as usize) {
        let i = v[14] as usize;
        match v[13] {
            5 => rings[i] = true,
            6 => staff[i] = true,
            9 => staff[11] = true,
            10 => people[i] |= 1,
            11 => people[i] |= 2 << v[15],
            12 => people[i] |= 8 << v[15],
            _ => {}
        }
    }
    assert!(rings.into_iter().all(|v| v));
    assert!(staff.into_iter().all(|v| v));
    assert_eq!(people, [31; 12]);
}

#[test]
fn schlieren_has_two_engines_and_two_hinged_flaps() {
    models::check_mesh("Schlieren", DELTAS);
    let (points, _) = models::decode(DELTAS);
    let mut pair = [0u8; 2];
    for q in points.chunks_exact(models::CARVING.array_stride as usize) {
        if q[13] >= 2 {
            let side = q[14] as usize;
            assert_eq!(i16::from_le_bytes([q[4], q[5]]) > 0, side == 1);
            pair[side] |= 1 << (q[13] - 2);
        }
    }
    assert_eq!(pair, [63; 2]);
}

#[test]
fn caracole_knights_can_complete_a_tour_in_formation() {
    models::check_mesh("Caracole", CHARGER);
    // The second half of the route is the first half, rotated 180 degrees.
    let data = include_str!("specials/caracole.wgsl")
        .split_once("const CA_TOUR")
        .unwrap()
        .1
        .split_once('(')
        .unwrap()
        .1;
    let half: Vec<i32> = data
        .split_once(");")
        .unwrap()
        .0
        .split(',')
        .map(|x| x.trim().trim_end_matches('u').parse().unwrap())
        .collect();
    assert_eq!(half.len(), 32);
    let square = |k: usize| {
        let s = half[k % 32];
        if k % 64 < 32 {
            s
        } else {
            63 - s
        }
    };
    let mut visited = 0u64;
    for k in 0..64 {
        let i = square(k);
        let j = square(k + 1);
        visited |= 1 << i;
        assert_eq!((i % 8 - j % 8).pow(2) + (i / 8 - j / 8).pow(2), 5);
        // Closest separation during a simultaneous jump. All four
        // use the same easing curve between consecutive squares.
        for lead in [16, 32, 48] {
            let a = square(k + lead);
            let b = square(k + lead + 1);
            let dx = (i % 8 - a % 8) as f32;
            let dz = (i / 8 - a / 8) as f32;
            let vx = (j % 8 - b % 8) as f32 - dx;
            let vz = (j / 8 - b / 8) as f32 - dz;
            let t = (-(dx * vx + dz * vz) / (vx * vx + vz * vz).max(1.)).clamp(0., 1.);
            assert!((dx + t * vx).hypot(dz + t * vz) > 1.14);
        }
    }
    assert_eq!(visited, u64::MAX);
}

#[test]
fn tangram_has_seven_tans_with_a_jewel_for_each_band() {
    models::check_mesh("Tangram", TANS);
    let (points, _) = models::decode(TANS);
    let mut roles = [0u8; 7];
    let mut jewels = [0u8; 128];
    for q in points.chunks_exact(models::CARVING.array_stride as usize) {
        let i = q[13] as usize;
        roles[i] |= 1 << q[14];
        if q[14] == 2 {
            let band = q[15] as usize;
            assert!((128 * i / 7..128 * (i + 1) / 7).contains(&band));
            jewels[band] |= 1 << (i16::from_le_bytes([q[4], q[5]]) > 0) as u8;
        }
    }
    assert_eq!(roles, [7; 7]);
    assert_eq!(jewels, [3; 128]);
}

#[test]
fn arcology_has_mirrored_rims_and_eight_paired_wings() {
    models::check_mesh("Arcology", STATION);
    let (vertices, _) = models::decode(STATION);
    let mut parts = [[0u16; 5]; 2];
    for q in vertices.chunks_exact(models::CARVING.array_stride as usize) {
        let side = q[14] as usize;
        let part = q[13] as usize;
        let bay = q[15];
        assert!(bay < 16);
        if part > 0 {
            assert_eq!(side == 1, i16::from_le_bytes([q[4], q[5]]) > 0);
        }
        parts[side][part] |= 1u16 << bay;
    }
    assert_eq!(parts, [[65535, 65535, 0x5555, 0x5555, 0x5555]; 2]);
}

#[test]
fn confocal_reflectors_join_the_same_two_foci() {
    models::check_mesh("Confocal", MIRRORS);
    let (vertices, _) = models::decode(MIRRORS);
    let mut floor = [f32::MAX; 128];
    let mut roles = [0u8; 128];
    for q in vertices.chunks_exact(models::CARVING.array_stride as usize) {
        let id = q[14] as usize;
        if q[13] > 2 {
            assert!(id < 2);
            continue;
        }
        roles[id] |= 1 << q[13];
        if q[13] == 0 {
            let coord = |i: usize| f32::from(i16::from_le_bytes([q[i], q[i + 1]])) * 2. / 32767.;
            let (x, y) = (coord(0), coord(2));
            let path = (x + 1.12).hypot(y) + (x - 1.12).hypot(y);
            floor[id] = floor[id].min(path);
        }
    }
    assert_eq!(roles, [7; 128]);
    for length in floor {
        assert!((length - 2.8).abs() < 0.002);
    }
}

#[test]
fn glissade_pairs_the_five_bones_from_boot_to_wrist() {
    models::check_mesh("Glissade", SKATER);
    let (vertices, _) = models::decode(SKATER);
    let mut parts = [0u8; 8];
    for q in vertices.chunks_exact(models::CARVING.array_stride as usize) {
        let part = q[13] as usize;
        if (1..=5).contains(&part) {
            assert_eq!(q[14] == 1, i16::from_le_bytes([q[0], q[1]]) > 0);
        }
        parts[part] |= 1 << q[14];
    }
    assert_eq!(parts, [1, 3, 3, 3, 3, 3, 1, 1]);
}

#[test]
fn matryoshka_turnings_clear_the_next_doll_at_the_waist() {
    models::check_mesh("Matryoshka", DOLL);
    let (points, _) = models::decode(DOLL);
    let mut rim = [f32::MAX; 2];
    let mut widest = 0f32;
    for q in points.chunks_exact(models::CARVING.array_stride as usize) {
        let [x, y, z] = std::array::from_fn(|i| {
            i16::from_le_bytes([q[2 * i], q[2 * i + 1]]) as f32 * (2. / 32767.)
        });
        let r = x.hypot(z);
        widest = widest.max(r);
        if y.abs() < 0.11 {
            let half = q[13] as usize;
            rim[half] = rim[half].min(r);
        }
    }
    // Allow for the flats of the 48-sided socket, even when
    // one turning is rotated by half a facet inside the other.
    for radius in rim {
        assert!(radius < 0.51);
        assert!(radius * 0.9978 > widest * 0.73 + 0.007);
    }
}

#[test]
fn leonis_has_two_eyes_and_a_full_crown_of_thirty_two_locks() {
    models::check_mesh("Leonis", SUN_LION);
    let (points, _) = models::decode(SUN_LION);
    let mut crown = 0u32;
    let mut eyes = 0;
    let mut hinges = 0;
    for p in points.chunks_exact(models::CARVING.array_stride as usize) {
        match p[13] {
            3 => crown |= 1 << p[14],
            2 => {
                eyes |= 1 << p[14];
                assert_eq!(i16::from_le_bytes([p[0], p[1]]) > 0, p[14] == 1);
            }
            1 => hinges += 1,
            0 => (),
            _ => unreachable!(),
        }
    }
    assert_eq!((crown, eyes), (u32::MAX, 3));
    assert!(hinges > 0);
}

#[test]
fn arachne_claws_touch_the_centres_of_eight_different_registers() {
    models::check_mesh("Arachne", WEAVER);
    let (body, _) = models::decode(WEAVER);
    // The cut stones have more facets above the girdle. Their two
    // opposed extremities mark the joint.
    let mut tips = [[(i16::MAX, i16::MIN); 3]; 8];
    for q in body.chunks_exact(models::CARVING.array_stride as usize) {
        if q[13] != 2 || q[12] != 3 {
            continue;
        }
        for ((low, high), v) in tips[q[14] as usize].iter_mut().zip(q.chunks_exact(2)) {
            let u = i16::from_le_bytes([v[0], v[1]]);
            *low = (*low).min(u);
            *high = (*high).max(u);
        }
    }
    let mut bands = [false; 8];
    for (i, tip) in tips.into_iter().enumerate() {
        let [x, y, z] = tip.map(|(lo, hi)| {
            assert!(lo < hi);
            (lo as f32 + hi as f32) * (0.16 / 32767.)
        });
        let j = [3usize, 7, 11, 15, 17, 21, 25, 29][i];
        let (u, v) = (std::f32::consts::TAU * j as f32 / 32.).sin_cos();
        assert!((x - 0.216 * u).hypot(y - 0.216 * v) < 0.00001 && z.abs() < 0.00001);
        let pitch = 16usize - ((j + 8) % 32).abs_diff(16);
        bands[pitch / 2] = true;
    }
    assert!(bands.into_iter().all(|b| b));
}

#[test]
fn miura_panels_maintain_their_angles_and_clear_their_neighbours() {
    models::check_mesh("Miura", PROBE);
    // Orthogonal projection onto the deployed plane. The horizontal
    // zigzag (s,v,0) and the vertical zigzag (0,l,h) meet on a hinge.
    let gamma = 0.391f32;
    for sample in 0..=1024 {
        let theta = 1.552 * sample as f32 / 1024.;
        let h = theta.sin() * (1. - gamma * gamma).sqrt();
        let l = (1. - h * h).sqrt();
        let v = gamma / l;
        let s = (1. - v * v).sqrt();
        assert!((s.hypot(v) - 1.).abs() < 0.00001);
        assert!((l.hypot(h) - 1.).abs() < 0.00001);
        assert!((v * l - gamma).abs() < 0.00001);
        // Four sheets pivot at radius 1.47 times the body scale.
        // Even a fully open wing cannot overlap a stowed neighbour.
        assert!(0.046 * 4. * l + 0.064 * v < 1.47 * 0.151);
    }
}

#[test]
fn faro_preserves_all_fifty_two_cards_when_it_builds_the_house() {
    models::check_mesh("Faro", DECK);
    let mut positions = [false; 52];
    let mut house = [false; 40];
    let mut arch = [false; 12];
    for i in 0..52 {
        // Two packets of 26. The outside cards retain their places.
        let k = 2 * (i % 26) + i / 26;
        assert!(!positions[k]);
        positions[k] = true;
        if i % 13 < 10 {
            house[k % 26 + 20 * (k / 26)] = true;
        } else {
            arch[k % 26 - 20 + 6 * (k / 26)] = true;
        }
    }
    assert!(house.into_iter().chain(arch).all(|p| p));
    // Every pair leans by 30 degrees. One card laid across
    // successive peaks is the exact width of the next pair.
    let mut slopes = 0;
    let mut floors = 0;
    for width in (1..=5).rev() {
        slopes += width * 2;
        floors += width - 1;
    }
    assert_eq!((slopes, floors), (30, 10));
}

#[test]
fn anura_has_two_pairs_of_voxel_feet_on_a_common_waterline() {
    models::check_mesh("Anura", FROG);
    let (points, _) = models::decode(FROG);
    let mut feet = [[f32::MAX; 2]; 2];
    let mut halves = [[false; 2]; 7];
    let mut tail = 0f32;
    for v in points.chunks_exact(models::CARVING.array_stride as usize) {
        let [_, y, z]: [f32; 3] = std::array::from_fn(|i| {
            i16::from_le_bytes([v[2 * i], v[2 * i + 1]]) as f32 * (2. / 32767.)
        });
        let part = v[13] as usize;
        let side = v[14] as usize;
        if part == 2 {
            tail = tail.min(z);
        }
        if part >= 3 {
            halves[part - 3][side] = true;
        }
        if part == 6 || part == 9 {
            let contact = &mut feet[part / 3 - 2][side];
            *contact = contact.min(y);
        }
    }
    assert!(tail < -1.89);
    assert!(halves.into_iter().flatten().all(|p| p));
    assert!(feet
        .into_iter()
        .flatten()
        .all(|y| (y + 0.3705).abs() < 0.0001));
}
