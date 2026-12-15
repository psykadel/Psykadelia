//! Device-independent visual pass. Only the host creates the presentation surface.
use crate::analysis::{Music, BANDS, ROWS};
#[cfg(test)]
#[path = "pass_times.rs"]
mod pass_times;
#[path = "shaders.rs"]
mod shaders;

use bytemuck::{Pod, Zeroable};
use wgpu::util::DeviceExt;
use wgpu::*;

pub const FORMAT: TextureFormat = TextureFormat::Bgra8Unorm;
// The compute stage writes one position per node, shared by all adjoining
// line segments. No geometry readback or previous-frame color buffer.
const LOCAL_LIGHTS: u32 = 4816;
const NACRE_LIGHTS: u32 = 24576;
const DISK_STARS: u32 = 57344;
const ASHES_LIGHTS: u32 = 49152;
const MODE_LIGHTS: u32 = 67584;
const AXON_LIGHTS: u32 = 63488;
const SARI_LIGHTS: u32 = 20480;
const CORONA_LIGHTS: u32 = 57344;
const ARBOR_LIGHTS: u32 = 65536;
const FACET_LIGHTS: u32 = 38912;
const PLUME_LIGHTS: u32 = 114688;
const HELIX_LIGHTS: u32 = 81920;
const SEA_ROWS: u32 = 52;
const IRIS_ROWS: u32 = 15;
const ROW_COUNT: u32 = SEA_ROWS + IRIS_ROWS;
const SEA_STEPS: u32 = 384;
const IRIS_STEPS: u32 = SEA_STEPS;
const LONGITUDES: u32 = 32;
// Several fully three-dimensional instruments share an atmosphere, but
// each has its own contour and material. All other pictures have individual
// Metal entry points, so inactive illustrations cost no fragment work.
const BACKGROUNDS: [&str; crate::choreography::WORLDS - 5] = [
    "wings",
    "palace",
    "disk",
    "jellies",
    "flower",
    "vision",
    "turbulence",
    "nocturne",
    "hummingbird",
    "canticle",
    "atlas",
    "mycelium",
    "strix",
    "orrery",
    "koi",
    "vesper",
    "mercury",
    "breaker",
    "galaxy",
    "luna",
    "stillpoint",
    "julia",
    "neon",
    "draco",
    "helix",
    "plume",
    "diviner",
    "facet",
    "mirage",
    "labyrinth",
    "majestic",
    "leviathan",
    "arbor",
    "citadel",
    "corona",
    "ballet",
    "synapse",
    "opal",
    "mirror",
    "puma",
    "chladni",
    "grotto",
    "phoenix",
];
const BACKDROPS: usize = BACKGROUNDS.len();
const ATLAS_BYTES: u64 = ((ROWS + 1) * (BANDS * 8 + 16)) as u64;

fn active_form(music: &Music, style: Style) -> [f32; 4] {
    let j = &music.journey;
    if style.motion < 0.5 {
        [0.; 4]
    } else {
        [j.current as f32, j.next as f32, j.mix, j.depth]
    }
}

// Wide silhouettes need room for their moving extremities. Calculate
// the extra framing once per frame and ease it through the same transition.
// The backdrop retains depth in chapter.w. form.w carries this lens factor.
fn frame_fit([a, b, mix, _]: [f32; 4], width: u32, height: u32) -> f32 {
    let aspect = width as f32 / height.max(1) as f32;
    if aspect >= 1.47 {
        return 1.;
    }
    let inset = |id: f32| match id as u32 {
        0 => 0.18,
        8 | 19 | 25 | 40 | 44 => 0.13,
        24 => 0.295,
        29 | 31 => 0.217,
        35 => 0.271,
        36 => 0.179,
        47 => 0.311,
        _ => 0.,
    };
    let k = smooth(0.018, 0.982, mix);
    1. - ((1. - k) * inset(a) + k * inset(b)) * (1. - smooth(0.971, 1.47, aspect))
}

fn backdrop(id: f32) -> f32 {
    match id as u32 {
        7..=12 => 7.,
        13.. => id - 5.,
        _ => id,
    }
}

fn shader_source() -> String {
    // One list supplies both embedded production sources and the optional
    // hot-reload studio. A normal app never reads shader files from disk.
    let mut text=format!(
        "const STEPS = {SEA_STEPS}u;\nconst ROWS = {SEA_ROWS}u;\nconst ORBITS = {IRIS_ROWS}u;\nconst LONGITUDES = {LONGITUDES}u;\n"
    );
    #[cfg(test)]
    let dir = std::env::var_os("TIDE_SHADER_DIR");
    macro_rules! include_shader {
        ($($name:literal),+ $(,)?) => {
            $(
                let body = include_str!($name);
                #[cfg(test)]
                let replacement=dir.as_ref().map(|d|std::fs::read_to_string(std::path::Path::new(d).join($name)).unwrap());
                #[cfg(test)]
                let body = replacement.as_deref().unwrap_or(body);
                text.push_str(body);
                text.push('\n');
            )+
        }
    }
    include_shader!(
        "tide.wgsl",
        "folds.wgsl",
        "emission.wgsl",
        "prism.wgsl",
        "dream.wgsl",
        "nature.wgsl",
        "worlds/skyward.wgsl",
        "worlds/seraph.wgsl",
        "worlds/enamel.wgsl",
        "worlds/quasar.wgsl",
        "worlds/drift.wgsl",
        "worlds/lotus.wgsl",
        "worlds/oracle.wgsl",
        "worlds/marble.wgsl",
        "worlds/hummingbird.wgsl",
        "worlds/canticle.wgsl",
        "worlds/atlas.wgsl",
        "worlds/mycelium.wgsl",
        "worlds/strix.wgsl",
        "worlds/orrery.wgsl",
        "worlds/koi.wgsl",
        "worlds/vesper.wgsl",
        "worlds/mercury.wgsl",
        "worlds/breaker.wgsl",
        "worlds/galaxy.wgsl",
        "worlds/luna.wgsl",
        "worlds/stillpoint.wgsl",
        "worlds/julia.wgsl",
        "worlds/neon.wgsl",
        "worlds/draco.wgsl",
        "worlds/helix.wgsl",
        "worlds/plume.wgsl",
        "worlds/diviner.wgsl",
        "worlds/facet.wgsl",
        "worlds/mirage.wgsl",
        "worlds/labyrinth.wgsl",
        "worlds/majestic.wgsl",
        "worlds/leviathan.wgsl",
        "worlds/arbor.wgsl",
        "worlds/citadel.wgsl",
        "worlds/corona.wgsl",
        "worlds/ballet.wgsl",
        "worlds/synapse.wgsl",
        "worlds/opal.wgsl",
        "worlds/mirror.wgsl",
        "worlds/puma.wgsl",
        "worlds/chladni.wgsl",
        "worlds/grotto.wgsl",
        "worlds/phoenix.wgsl",
    );
    text
}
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
    rhythm: [f32; 4],
    rhythm2: [f32; 4],
    stereo: [f32; 4],
    orbit: [f32; 4],
    chapter: [f32; 4],
    feeling: [f32; 4],
    rings: [f32; 4],
    weights: [f32; 4],
    form: [f32; 4],
    lead: [f32; 4],
    diction: [f32; 4],
    gesture: [f32; 4],
    poise: [f32; 4],
    chord: [f32; 4],
    tonality: [f32; 4],
    notes: [[f32; 4]; 3],
    inks: crate::color::Pigments,
    marks: [[f32; 4]; 6],
    side: [[f32; 4]; 3],
    glint: [f32; 4],
    pose: [f32; 4],
    tone: [f32; 4],
    kit: [f32; 4],
    sync: [f32; 4],
    dynamics: [f32; 4],
    melody: [f32; 4],
    climate: [f32; 4],
    variant: [f32; 4],
    wheel: [f32; 4],
    clouds: [u32; 4],
    // Also consumed as DrawIndirectArgs. Keep it in the same queue write
    // as the scene, after acquiring the newest complete analysis snapshot.
    particles: [u32; 4],
}
/// Two non-overlapping ranges in the same draw. A scene never pays for
/// another's particles unless the two are actually dissolving together.
fn cloud_draw(form: [f32; 4]) -> ([u32; 4], [u32; 4]) {
    let lights = |id| match id {
        9 => NACRE_LIGHTS,
        23 => DISK_STARS,
        47 => ASHES_LIGHTS,
        45 => MODE_LIGHTS,
        41 => AXON_LIGHTS,
        40 => SARI_LIGHTS,
        39 => CORONA_LIGHTS,
        37 => ARBOR_LIGHTS,
        32 => FACET_LIGHTS,
        30 => PLUME_LIGHTS,
        29 => HELIX_LIGHTS,
        _ => 0,
    };
    let a = form[0] as u32;
    let b = form[1] as u32;
    let n = lights(a);
    let m = if a == b { 0 } else { lights(b) };
    ([a, n, b, m], [4, LOCAL_LIGHTS + n + m, 0, 0])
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
    /// Only changes to this key require a different command buffer.
    type Plan: Copy + Eq;
    fn plan(music: &Music, style: Style) -> Self::Plan;
    fn encode(
        &mut self,
        device: &Device,
        encoder: &mut CommandEncoder,
        frame: &Frame,
        plan: Self::Plan,
    );
    fn upload(&self, queue: &Queue, music: &Music, frame: &Frame);
}
struct Targets {
    size: (u32, u32),
    deep: TextureView,
    light: TextureView,
    veil: TextureView,
    diffuse: BindGroup,
    down: BindGroup,
    finish: BindGroup,
}
pub struct SpectralTide {
    hdr: TextureFormat,
    worlds: [RenderPipeline; BACKDROPS],
    materials: BindGroup,
    weave: ComputePipeline,
    build: BindGroup,
    film: RenderPipeline,
    film_inputs: BindGroup,
    trace: RenderPipeline,
    trace_inputs: BindGroup,
    wires: RenderPipeline,
    plume: RenderPipeline,
    plume_inputs: BindGroup,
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
    #[cfg(test)]
    points: Buffer,
    #[cfg(test)]
    pub counters: Option<pass_times::Counters>,
}
fn pipeline(
    device: &Device,
    modules: &shaders::Stages,
    vert: &str,
    frag: &str,
    format: TextureFormat,
    mesh: bool,
    layout: Option<&PipelineLayout>,
) -> RenderPipeline {
    let over = BlendComponent {
        src_factor: BlendFactor::One,
        dst_factor: if vert == "world_surface" {
            BlendFactor::One
        } else {
            BlendFactor::OneMinusSrcAlpha
        },
        operation: BlendOperation::Add,
    };
    device.create_render_pipeline(&RenderPipelineDescriptor {
        label: Some(frag),
        layout,
        vertex: VertexState {
            module: &modules[vert],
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
            module: &modules[frag],
            entry_point: Some(frag),
            compilation_options: Default::default(),
            targets: &[Some(ColorTargetState {
                format,
                blend: (mesh || vert == "world_surface").then_some(BlendState {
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
// Two adjacent layers of a periodic grid in R and G. A single filtered
// fetch gives both endpoints of an interpolation through the third axis.
// This immutable 128 KiB tile is generated only when the device is opened.
fn lattice() -> Vec<u8> {
    let mut state = 0x6ecf7a11u32;
    let mut bytes = vec![0; 256 * 256 * 2];
    for pair in bytes.chunks_exact_mut(2) {
        state ^= state << 13;
        state ^= state >> 17;
        state ^= state << 5;
        pair[0] = (state >> 24) as u8;
    }
    for y in 0..256 {
        for x in 0..256 {
            let z = 256 * ((y + 17) % 256) + (x + 37) % 256;
            bytes[2 * (256 * y + x) + 1] = bytes[2 * z];
        }
    }
    bytes
}
fn material_layout(d: &Device) -> (BindGroupLayout, PipelineLayout) {
    let resource = |binding, ty| BindGroupLayoutEntry {
        binding,
        ty,
        visibility: ShaderStages::VERTEX_FRAGMENT,
        count: None,
    };
    let buffer = |ty| BindingType::Buffer {
        ty,
        has_dynamic_offset: false,
        min_binding_size: None,
    };
    let bindings = d.create_bind_group_layout(&BindGroupLayoutDescriptor {
        label: Some("Material inputs"),
        entries: &[
            resource(0, buffer(BufferBindingType::Uniform)),
            resource(1, buffer(BufferBindingType::Storage { read_only: true })),
            resource(
                8,
                BindingType::Texture {
                    sample_type: TextureSampleType::Float { filterable: true },
                    view_dimension: TextureViewDimension::D2,
                    multisampled: false,
                },
            ),
            resource(9, BindingType::Sampler(SamplerBindingType::Filtering)),
        ],
    });
    let layout = d.create_pipeline_layout(&PipelineLayoutDescriptor {
        label: Some("Materials"),
        bind_group_layouts: &[&bindings],
        push_constant_ranges: &[],
    });
    (bindings, layout)
}
fn material_inputs(
    d: &Device,
    queue: &Queue,
    layout: &BindGroupLayout,
    scene: &Buffer,
    music: &Buffer,
) -> BindGroup {
    let tile = d
        .create_texture_with_data(
            queue,
            &TextureDescriptor {
                label: Some("Spatial grain"),
                size: Extent3d {
                    width: 256,
                    height: 256,
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: TextureDimension::D2,
                format: TextureFormat::Rg8Unorm,
                usage: TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            &lattice(),
        )
        .create_view(&Default::default());
    let repeat = d.create_sampler(&SamplerDescriptor {
        label: Some("Seamless grain"),
        address_mode_u: AddressMode::Repeat,
        address_mode_v: AddressMode::Repeat,
        mag_filter: FilterMode::Linear,
        min_filter: FilterMode::Linear,
        ..Default::default()
    });
    d.create_bind_group(&BindGroupDescriptor {
        label: Some("Materials"),
        layout,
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
                binding: 8,
                resource: BindingResource::TextureView(&tile),
            },
            BindGroupEntry {
                binding: 9,
                resource: BindingResource::Sampler(&repeat),
            },
        ],
    })
}
impl SpectralTide {
    pub fn new(d: &Device, queue: &Queue) -> Self {
        let hdr = if d.features().contains(Features::RG11B10UFLOAT_RENDERABLE) {
            TextureFormat::Rg11b10Ufloat
        } else {
            TextureFormat::Rgba16Float
        };
        let stages = shaders::compile(d, &shader_source());
        let film = pipeline(d, &stages, "membrane", "thinfilm", hdr, true, None);
        let trace = pipeline(d, &stages, "trace", "filament", FORMAT, true, None);
        let wires = pipeline(d, &stages, "strand", "filament", FORMAT, true, None);
        let plume = pipeline(d, &stages, "eject", "ember", FORMAT, true, None);
        let accents = pipeline(d, &stages, "spark", "point_light", FORMAT, true, None);
        let downsample = pipeline(d, &stages, "screen", "down", hdr, false, None);
        let diffuse = pipeline(d, &stages, "screen", "diffuse", hdr, false, None);
        let compose = pipeline(d, &stages, "screen", "finish", FORMAT, false, None);
        let scene = d.create_buffer(&BufferDescriptor {
            label: Some("Scene"),
            size: std::mem::size_of::<Scene>() as u64,
            usage: BufferUsages::UNIFORM | BufferUsages::COPY_DST | BufferUsages::INDIRECT,
            mapped_at_creation: false,
        });
        let music = d.create_buffer(&BufferDescriptor {
            label: Some("Spectra"),
            size: ATLAS_BYTES,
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
            size: NODES as u64 * 48,
            usage: if cfg!(test) {
                BufferUsages::STORAGE | BufferUsages::COPY_SRC
            } else {
                BufferUsages::STORAGE
            },
            mapped_at_creation: false,
        });
        let weave = d.create_compute_pipeline(&ComputePipelineDescriptor {
            label: Some("Spectrum to geometry"),
            layout: None,
            module: &stages["weave"],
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
        // Individual entry points let Metal remove unrelated material code
        // before execution. Only the active pair will be encoded for a frame.
        let (bindings, layout) = material_layout(d);
        let materials = material_inputs(d, queue, &bindings, &scene, &music);
        let worlds = BACKGROUNDS.map(|entry| {
            pipeline(
                d,
                &stages,
                "world_surface",
                entry,
                hdr,
                false,
                Some(&layout),
            )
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
                (1, music.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let plume_inputs = group(
            d,
            &plume,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        Self {
            hdr,
            worlds,
            materials,
            weave,
            build,
            wires,
            plume,
            plume_inputs,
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
            #[cfg(test)]
            points,
            #[cfg(test)]
            counters: pass_times::Counters::new(d),
        }
    }
    /// Test-only probe of the exact vertices consumed by the final native
    /// triangle strip. Production never copies geometry back to the CPU.
    #[cfg(test)]
    pub fn live_contour(&self, d: &Device, queue: &Queue) -> Vec<[f32; 3]> {
        let size = (SEA_STEPS + 1) as u64 * 48;
        let dest = d.create_buffer(&BufferDescriptor {
            label: Some("Spectral response probe"),
            size,
            usage: BufferUsages::COPY_DST | BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut cmd = d.create_command_encoder(&Default::default());
        cmd.copy_buffer_to_buffer(&self.points, 0, &dest, 0, size);
        queue.submit([cmd.finish()]);
        dest.slice(..).map_async(MapMode::Read, |r| r.unwrap());
        d.poll(Maintain::Wait);
        let nodes = dest.slice(..).get_mapped_range();
        let profile = bytemuck::cast_slice::<u8, f32>(&nodes)
            .chunks_exact(12)
            .map(|n| [n[0], n[1], n[7]])
            .collect();
        drop(nodes);
        dest.unmap();
        profile
    }
    fn resize(&mut self, d: &Device, w: u32, h: u32) {
        let scale = (1_075_000.0_f32 / (w as f32 * h as f32)).sqrt().min(1.);
        let deep = texture(
            d,
            (w as f32 * scale).round().max(1.) as u32,
            (h as f32 * scale).round().max(1.) as u32,
            self.hdr,
        )
        .create_view(&Default::default());
        let light =
            texture(d, (w / 4).max(1), (h / 4).max(1), self.hdr).create_view(&Default::default());
        let veil =
            texture(d, (w / 6).max(1), (h / 6).max(1), self.hdr).create_view(&Default::default());
        let down = group(
            d,
            &self.downsample,
            &[
                (2, BindingResource::TextureView(&deep)),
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
                (2, BindingResource::TextureView(&deep)),
                (3, BindingResource::Sampler(&self.sampler)),
                (4, BindingResource::TextureView(&light)),
                (7, BindingResource::TextureView(&veil)),
            ],
        );
        self.targets = Some(Targets {
            size: (w, h),
            deep,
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
    #[cfg(test)] counters: &Option<pass_times::Counters>,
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
        #[cfg(not(test))]
        timestamp_writes: None,
        #[cfg(test)]
        timestamp_writes: counters.as_ref().map(|c| c.render(label)),
        occlusion_query_set: None,
    })
}

impl Visual for SpectralTide {
    type Plan = [u32; 2];

    fn plan(music: &Music, style: Style) -> Self::Plan {
        // The two active illustrations are additive. Keep a stable order
        // when they trade places. Sculptures can share a single sky.
        let [current, next, ..] = active_form(music, style);
        let a = backdrop(current) as u32;
        let b = backdrop(next) as u32;
        [a.min(b), a.max(b)]
    }

    fn upload(&self, q: &Queue, m: &Music, f: &Frame) {
        let (w, h) = (f.width, f.height);
        let a = m.meter;
        let s = f.style;
        let activity = activity(m, f.time, s.motion);
        let r = m.rhythm;
        let j = m.journey;
        let v = m.voice;
        let h0 = m.harmony;
        let motion = s.motion;
        let form = active_form(m, s);
        let (clouds, particles) = cloud_draw(form);
        let scene = Scene {
            clouds,
            particles,
            view: [w as f32, h as f32, f.time, activity.drive],
            spectrum: [a.bass, a.mid, a.treble, a.onset],
            transport: [m.next as f32, m.fraction, a.energy, s.motion],
            style: [s.curl, s.hue, s.bloom, s.trails],
            balance: activity.balance,
            path: activity.path,
            timbre: activity.timbre,
            passage: activity.passage,
            rhythm: [r.sub, r.body, r.kick, r.snap],
            rhythm2: [r.air, r.glitter, r.phase, r.lock],
            stereo: [r.pan, r.width, r.pattern, r.turn],
            orbit: [r.travel * motion, r.phrase * motion, r.life, r.bpm / 120.],
            chapter: [backdrop(form[0]), backdrop(form[1]), form[2], form[3]],
            form: [form[0], form[1], form[2], frame_fit(form, w, h)],
            feeling: [j.pitch, j.warmth, j.arousal, j.bow],
            rings: j.ripples,
            weights: j.weights,
            lead: [v.register, v.lead, v.presence, v.opening],
            diction: [v.brilliance, v.articulation, v.breath, v.pan],
            gesture: [v.vibrato, v.bend, v.phrase, m.pitch_track[0][0]],
            poise: j.poise,
            chord: [h0.quality, h0.tension, h0.change, h0.release],
            tonality: [h0.tint[0], h0.tint[1], h0.tonal, j.unison * motion],
            notes: bytemuck::cast(h0.chroma),
            inks: crate::color::palette(m, motion >= 0.5),
            marks: j.movement.marks,
            side: j.movement.side,
            glint: j.movement.glint,
            pose: j.movement.pose,
            tone: j.movement.tone,
            wheel: if motion < 0.5 {
                [0.; 4]
            } else {
                j.movement.wheel
            },
            kit: [
                r.percussion[0],
                r.percussion[1],
                r.percussion[2],
                r.groove.fill,
            ],
            sync: [
                r.groove.certainty,
                r.groove.beats as f32,
                r.groove.swing,
                r.groove.syncopation,
            ],
            dynamics: [
                r.dynamics.level,
                r.dynamics.swell,
                r.dynamics.drop,
                r.dynamics.confidence,
            ],
            climate: if motion < 0.5 { [0.; 4] } else { j.climate },
            variant: if motion < 0.5 {
                [0.; 4]
            } else {
                [
                    (j.appearance[0] % 96) as f32,
                    (j.appearance[1] % 96) as f32,
                    j.bridge[0],
                    j.bridge[1],
                ]
            },
            melody: [
                v.inflection.register,
                v.inflection.direction,
                v.inflection.emphasis,
                v.inflection.release,
            ],
        };
        q.write_buffer(&self.scene, 0, bytemuck::bytes_of(&scene));
        // A single mapped transfer for the whole FFT atlas. No staging
        // allocation per slice and no persistent copy of an earlier frame.
        let mut transfer = q
            .write_buffer_with(&self.music, 0, BufferSize::new(ATLAS_BYTES).unwrap())
            .expect("music atlas upload");
        let mut dest = transfer.as_mut();
        for bytes in [
            bytemuck::cast_slice(&m.edge),
            bytemuck::cast_slice(&m.history),
            bytemuck::cast_slice(&m.detail),
            bytemuck::cast_slice(&m.retained),
            bytemuck::cast_slice(&m.pitch_track),
        ] {
            let (head, rest) = dest.split_at_mut(bytes.len());
            head.copy_from_slice(bytes);
            dest = rest;
        }
        debug_assert!(dest.is_empty());
    }

    fn encode(&mut self, d: &Device, encoder: &mut CommandEncoder, f: &Frame, plan: Self::Plan) {
        let size = (f.width, f.height);
        if self.targets.as_ref().map(|t| t.size) != Some(size) {
            self.resize(d, f.width, f.height);
        }
        let targets = self.targets.as_ref().unwrap();
        {
            let mut pass = encoder.begin_compute_pass(&ComputePassDescriptor {
                label: Some("Weave"),
                #[cfg(not(test))]
                timestamp_writes: None,
                #[cfg(test)]
                timestamp_writes: self.counters.as_ref().map(pass_times::Counters::weave),
            });
            pass.set_pipeline(&self.weave);
            pass.set_bind_group(0, &self.build, &[]);
            pass.dispatch_workgroups(NODES.div_ceil(64), 1, 1);
        }
        {
            let mut pass = render_pass(
                encoder,
                &targets.deep,
                "Dream",
                #[cfg(test)]
                &self.counters,
            );
            pass.set_bind_group(0, &self.materials, &[]);
            let [a, b] = plan;
            pass.set_pipeline(&self.worlds[a as usize]);
            pass.draw(0..3, a..a + 1);
            if b != a {
                pass.set_pipeline(&self.worlds[b as usize]);
                pass.draw(0..3, b..b + 1);
            }
            // Let the moving folds illuminate the surrounding material
            // before bloom. Only the fine threads need native resolution.
            pass.set_pipeline(&self.film);
            pass.set_bind_group(0, &self.film_inputs, &[]);
            pass.draw(0..2 * (SEA_STEPS + 1), 0..SEA_ROWS - 1);
        }
        for (label, target, pipe, bind) in [
            ("Gather", &targets.light, &self.downsample, &targets.down),
            ("Diffuse", &targets.veil, &self.diffuse, &targets.diffuse),
        ] {
            let mut pass = render_pass(
                encoder,
                target,
                label,
                #[cfg(test)]
                &self.counters,
            );
            pass.set_pipeline(pipe);
            pass.set_bind_group(0, bind, &[]);
            pass.draw(0..3, 0..1);
        }
        // Tone-map the reduced HDR field and blend native geometry directly
        // into the drawable. No second full-resolution texture or blit.
        {
            let mut pass = render_pass(
                encoder,
                f.target,
                "Spectral Tide",
                #[cfg(test)]
                &self.counters,
            );
            pass.set_pipeline(&self.compose);
            pass.set_bind_group(0, &targets.finish, &[]);
            pass.draw(0..3, 0..1);
            // Far to near. The grid has two resolutions, plus 32 cross-lines.
            // The first row is drawn separately over the other light.
            pass.set_pipeline(&self.wires);
            pass.set_bind_group(0, &self.input, &[]);
            let overlaps = ROW_COUNT - 1;
            pass.draw(0..2 * (IRIS_STEPS + 1), 0..IRIS_ROWS);
            pass.draw(0..2 * (SEA_STEPS + 1), IRIS_ROWS..overlaps);
            pass.draw(0..2 * SEA_ROWS, overlaps..overlaps + LONGITUDES);

            pass.set_pipeline(&self.plume);
            pass.set_bind_group(0, &self.plume_inputs, &[]);
            // 3 strike registers, 4 simultaneous events, 64 filaments each.
            pass.draw(0..2 * 19, 0..3 * 4 * 64);
            pass.set_pipeline(&self.accents);
            pass.set_bind_group(0, &self.stars, &[]);
            pass.draw_indirect(&self.scene, std::mem::offset_of!(Scene, particles) as u64);
            pass.set_pipeline(&self.trace);
            pass.set_bind_group(0, &self.trace_inputs, &[]);
            pass.draw(0..2 * (SEA_STEPS * 4 + 1), 0..2);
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
    fn embedded_program_and_scene_registry_are_consistent() {
        use wgpu::naga::valid::{Capabilities, ValidationFlags, Validator};
        let source = shader_source();
        let module = naga::front::wgsl::parse_str(&source)
            .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&source)));
        Validator::new(ValidationFlags::all(), Capabilities::empty())
            .validate(&module)
            .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&source)));
        let mut seen = [false; BACKDROPS];
        for i in 0..crate::choreography::WORLDS {
            let index = backdrop(i as f32) as usize;
            let name = BACKGROUNDS[index];
            seen[index] = true;
            assert!(
                module
                    .entry_points
                    .iter()
                    .any(|p| p.name == name && p.stage == naga::ShaderStage::Fragment),
                "no fragment entry for {name}"
            );
        }
        assert!(seen.into_iter().all(|active| active));
        assert_eq!(std::mem::size_of::<Scene>() % 16, 0);
    }

    #[test]
    fn each_stage_stands_alone_without_unrelated_paintings() {
        use wgpu::naga::valid::{Capabilities, ValidationFlags, Validator};
        let module = naga::front::wgsl::parse_str(&shader_source()).unwrap();
        let original = module.functions.len();
        let entries = module.entry_points.len();
        let mut checked = 0;
        for (label, part) in shaders::link(module) {
            Validator::new(ValidationFlags::all(), Capabilities::all())
                .validate(&part)
                .unwrap_or_else(|error| panic!("{label} failed validation: {error:?}"));
            assert_eq!(part.entry_points.len(), 1);
            assert!(part.functions.len() < original);
            if label == "screen" {
                assert_eq!(part.functions.len(), 0);
            }
            if label == "weave" {
                assert!(part.functions.len() > 40);
            }
            checked += 1;
        }
        assert_eq!(checked, entries);
    }

    #[test]
    fn portrait_framing_eases_into_the_next_silhouette() {
        let fit = |a, b, mix, (w, h)| frame_fit([a, b, mix, 0.44], w, h);
        let tall = (570, 980);
        assert!(fit(47., 47., 0., tall) < 0.72);
        assert_eq!(fit(3., 3., 0., tall), 1.);
        for a in 0..crate::choreography::WORLDS {
            for b in 0..crate::choreography::WORLDS {
                let (a, b) = (a as f32, b as f32);
                let start = fit(a, a, 0., tall);
                let end = fit(b, b, 0., tall);
                assert_eq!(fit(a, b, 0.0001, tall), start);
                assert_eq!(fit(a, b, 0.9999, tall), end);
                assert!((fit(a, b, 0.5, tall) - 0.5 * (start + end)).abs() < 1e-6);
                assert_eq!(fit(a, b, 0.46, (3420, 2146)), 1.);
                assert_eq!(fit(a, b, 0.53, (1920, 1080)), 1.);
            }
        }
    }

    #[test]
    fn any_two_worlds_share_a_stable_drawing_order() {
        let mut m = Music::default();
        let mut style = Style {
            motion: 1.,
            curl: 1.,
            hue: 0.,
            bloom: 1.,
            trails: 1.,
        };
        for a in 0..crate::choreography::WORLDS as u32 {
            for b in 0..crate::choreography::WORLDS as u32 {
                m.journey.current = a;
                m.journey.next = b;
                style.motion = 1.;
                let plan = SpectralTide::plan(&m, style);
                assert!(plan[0] <= plan[1]);
                assert!(plan.contains(&(backdrop(a as f32) as u32)));
                assert!(plan.contains(&(backdrop(b as f32) as u32)));
                if (7..=12).contains(&a) && (7..=12).contains(&b) {
                    assert_eq!(plan, [7, 7]);
                }
                m.journey.current = b;
                m.journey.next = a;
                assert_eq!(SpectralTide::plan(&m, style), plan);
                style.motion = 0.;
                assert_eq!(SpectralTide::plan(&m, style), [0, 0]);
            }
        }
    }

    #[test]
    fn only_visible_worlds_summon_extra_lights() {
        assert_eq!(
            std::mem::offset_of!(Scene, particles) + 16,
            std::mem::size_of::<Scene>()
        );
        for a in 0..crate::choreography::WORLDS as u32 {
            for b in 0..crate::choreography::WORLDS as u32 {
                let (clouds, args) = cloud_draw([a as f32, b as f32, 0.47, 0.]);
                assert_eq!([clouds[0], clouds[2]], [a, b]);
                assert_eq!(args, [4, 4816 + clouds[1] + clouds[3], 0, 0]);
                if a == b {
                    assert_eq!(clouds[3], 0);
                }
                let mut count = 0;
                for (world, n) in [
                    (9, NACRE_LIGHTS),
                    (23, DISK_STARS),
                    (47, ASHES_LIGHTS),
                    (45, MODE_LIGHTS),
                    (41, AXON_LIGHTS),
                    (40, SARI_LIGHTS),
                    (39, CORONA_LIGHTS),
                    (37, ARBOR_LIGHTS),
                    (32, FACET_LIGHTS),
                    (30, PLUME_LIGHTS),
                    (29, HELIX_LIGHTS),
                ] {
                    if a == world || b == world {
                        count += n;
                    }
                }
                assert_eq!(args[1], 4816 + count);
            }
        }
    }

    #[test]
    fn neighboring_layers_share_the_same_values_on_every_seam() {
        let tile = lattice();
        assert_eq!(tile.len(), 131072);
        let mut buckets = [0usize; 16];
        for y in 0..256 {
            for x in 0..256 {
                let i = 2 * (256 * y + x);
                let (u, v) = ((x + 37) & 255, (y + 17) & 255);
                assert_eq!(tile[i + 1], tile[2 * (256 * v + u)]);
                buckets[(tile[i] >> 4) as usize] += 1;
            }
        }
        assert!(buckets.iter().all(|&n| (3500..4700).contains(&n)));
    }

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
