//! Project Blender sculptures and spectral traces. Draw only the active ones, in the same sorted
//! order as the two world passes. Each projection has its own color layer so
//! our full-screen refraction, music and transitions can bend both pictures.
#[path = "attractor.rs"]
mod attractor;
use super::{group, shaders};
use wgpu::{util::DeviceExt, *};

const COLOR: TextureFormat = TextureFormat::Rgba8Unorm;
const DEPTH: TextureFormat = TextureFormat::Depth24Plus;
const STRIDE: usize = 16;
pub(super) const CARVING: VertexBufferLayout<'static> = VertexBufferLayout {
    array_stride: STRIDE as u64,
    step_mode: VertexStepMode::Vertex,
    // Naga 24 swaps each Snorm16 pair in Metal vertex pulling.
    // Preserve the baked XYZ order on both platforms and scale in WGSL.
    attributes: &vertex_attr_array![0 => Sint16x4, 1 => Snorm8x4, 2 => Uint8x4],
};
const WIDTH: u32 = 960;
const HEIGHT: u32 = 768;
const TRACES: [u32; 11] = [75, 78, 81, 91, 99, 105, 113, 115, 119, 129, 136];
pub(super) const ART: &[(u32, &[u8])] = &[
    (17, include_bytes!("sculptures/strix.mesh")),
    (28, include_bytes!("sculptures/draco.mesh")),
    (29, include_bytes!("sculptures/viper.mesh")),
    (35, include_bytes!("sculptures/majestic.mesh")),
    (50, include_bytes!("sculptures/barque.mesh")),
    (53, include_bytes!("sculptures/censer.mesh")),
    (55, include_bytes!("sculptures/arcade.mesh")),
    (60, include_bytes!("sculptures/beacon.mesh")),
    (64, include_bytes!("sculptures/reliquary.mesh")),
    (67, include_bytes!("sculptures/rill.mesh")),
    (68, include_bytes!("sculptures/palmette.mesh")),
    (71, include_bytes!("sculptures/choir.mesh")),
    (73, include_bytes!("sculptures/lantern.mesh")),
    (76, include_bytes!("sculptures/nautilus.mesh")),
    (77, include_bytes!("sculptures/sandglass.mesh")),
    (80, include_bytes!("sculptures/scorpio.mesh")),
    (85, include_bytes!("sculptures/khepri.mesh")),
    (87, include_bytes!("sculptures/octave.mesh")),
    (90, include_bytes!("sculptures/hart.mesh")),
    (93, include_bytes!("sculptures/offering.mesh")),
    (94, include_bytes!("sculptures/starling.mesh")),
    (97, include_bytes!("sculptures/hypnos.mesh")),
    (100, include_bytes!("sculptures/zephyr.mesh")),
    (101, include_bytes!("sculptures/villarceau.mesh")),
    (102, include_bytes!("sculptures/minogame.mesh")),
    (103, include_bytes!("sculptures/foxfire.mesh")),
    (106, include_bytes!("sculptures/pagoda.mesh")),
    (108, include_bytes!("sculptures/odonata.mesh")),
    (111, include_bytes!("sculptures/radiolaria.mesh")),
    (112, include_bytes!("sculptures/tessera.mesh")),
    (114, include_bytes!("sculptures/nocturne.mesh")),
    (117, include_bytes!("sculptures/chiroptera.mesh")),
    (118, include_bytes!("sculptures/walker.mesh")),
    (120, include_bytes!("sculptures/dionaea.mesh")),
    (121, include_bytes!("sculptures/redwood.mesh")),
    (122, include_bytes!("sculptures/systole.mesh")),
    (123, include_bytes!("sculptures/organ.mesh")),
    (125, include_bytes!("sculptures/whirl.mesh")),
    (126, include_bytes!("sculptures/habitat.mesh")),
    (127, include_bytes!("sculptures/vinyl.mesh")),
    (128, include_bytes!("sculptures/hippocampus.mesh")),
    (130, include_bytes!("sculptures/ascent.mesh")),
    (132, include_bytes!("sculptures/memento.mesh")),
    (133, include_bytes!("sculptures/actinia.mesh")),
    (135, include_bytes!("sculptures/aerostat.mesh")),
    (137, include_bytes!("sculptures/ophanim.mesh")),
    (218, include_bytes!("sculptures/naja.mesh")),
    (220, include_bytes!("sculptures/ignition.mesh")),
    (223, include_bytes!("sculptures/kaleidocycle.mesh")),
    (224, include_bytes!("sculptures/tyrant.mesh")),
    (226, include_bytes!("sculptures/thermal.mesh")),
    (229, include_bytes!("sculptures/turbofan.mesh")),
    (230, include_bytes!("sculptures/sepia.mesh")),
    (232, include_bytes!("sculptures/velodrome.mesh")),
    (233, include_bytes!("sculptures/anabasis.mesh")),
];

pub(super) struct Mesh {
    pub(super) backdrop: u32,
    instances: u32,
    vertices: Buffer,
    indices: Buffer,
    count: u32,
}

impl Mesh {
    fn draw(&self, pass: &mut RenderPass<'_>) {
        self.draw_copies(pass, 1);
    }
    pub(super) fn draw_copies(&self, pass: &mut RenderPass<'_>, copies: u32) {
        pass.set_vertex_buffer(0, self.vertices.slice(..));
        pass.set_index_buffer(self.indices.slice(..), IndexFormat::Uint16);
        debug_assert!(self.instances * copies <= super::MODEL_INSTANCES);
        let base = self.backdrop * super::MODEL_INSTANCES;
        pass.draw_indexed(0..self.count, 0, base..base + self.instances * copies);
    }
}

pub(super) struct Models {
    meshes: Vec<Mesh>,
    pipeline: RenderPipeline,
    inputs: BindGroup,
    pens: RenderPipeline,
    history: BindGroup,
    pub(super) projections: TextureView,
    layers: [TextureView; 2],
    depth: TextureView,
    multisampled: TextureView,
}

// PSY1 stores signed position and normal, then four integer material/rig keys.
// No paths, external textures or runtime asset loader. See script/sculpture.
pub(super) fn decode(data: &[u8]) -> (&[u8], &[u8]) {
    assert_eq!(&data[..4], b"PSY1");
    let vertices = u32::from_le_bytes(data[4..8].try_into().unwrap()) as usize;
    let (points, faces) = data[8..].split_at(vertices * STRIDE);
    assert!(!faces.is_empty() && faces.len() % 6 == 0);
    (points, faces)
}

pub(super) fn instances(world: u32) -> u32 {
    match world {
        55 => 8,
        71 => 12,
        94 => 672,
        103 => 12,
        121 => 23,
        128 => 2,
        135 => 3,
        220 => 4,
        223 => 8,
        226 => 3,
        _ => 1,
    }
}

pub(super) fn meshes(d: &Device, include: impl Fn(u32) -> bool) -> Vec<Mesh> {
    let buffer = |contents: &[u8], usage| {
        d.create_buffer_init(&util::BufferInitDescriptor {
            label: Some("Carving"),
            usage,
            contents,
        })
    };
    ART.iter()
        .filter(|&&(world, _)| include(world))
        .map(|&(world, data)| {
            let (points, faces) = decode(data);
            Mesh {
                backdrop: super::backdrop(world as f32) as u32,
                instances: instances(world),
                vertices: buffer(points, BufferUsages::VERTEX),
                indices: buffer(faces, BufferUsages::INDEX),
                count: (faces.len() / 2) as u32,
            }
        })
        .collect()
}

impl Models {
    pub(super) fn new(
        d: &Device,
        stages: &shaders::Stages,
        scene: &Buffer,
        music: &Buffer,
        projected_meshes: bool,
    ) -> Self {
        let meshes = meshes(d, |_| projected_meshes);
        let pipeline = d.create_render_pipeline(&RenderPipelineDescriptor {
            label: Some("Carved surfaces"),
            layout: None,
            vertex: VertexState {
                module: &stages["sculpt"],
                entry_point: Some("sculpt"),
                buffers: &[CARVING],
                compilation_options: Default::default(),
            },
            primitive: PrimitiveState {
                cull_mode: Some(Face::Back),
                ..Default::default()
            },
            depth_stencil: Some(DepthStencilState {
                format: DEPTH,
                depth_write_enabled: true,
                depth_compare: CompareFunction::Less,
                stencil: StencilState::default(),
                bias: Default::default(),
            }),
            multisample: MultisampleState {
                count: 4,
                ..Default::default()
            },
            fragment: Some(FragmentState {
                module: &stages["gilding"],
                entry_point: Some("gilding"),
                compilation_options: Default::default(),
                targets: &[Some(COLOR.into())],
            }),
            multiview: None,
            cache: None,
        });
        let motion = [
            (0, scene.as_entire_binding()),
            (1, music.as_entire_binding()),
        ];
        let inputs = group(d, &pipeline, &motion);
        // Keep the cost of supersampling fine wirework bounded at any window size.
        let target = |format, depth_or_array_layers, sample_count, usage| {
            d.create_texture(&TextureDescriptor {
                label: Some("Carving"),
                size: Extent3d {
                    width: WIDTH,
                    height: HEIGHT,
                    depth_or_array_layers,
                },
                mip_level_count: 1,
                sample_count,
                dimension: TextureDimension::D2,
                format,
                view_formats: &[],
                usage: TextureUsages::RENDER_ATTACHMENT | usage,
            })
        };
        let color = target(COLOR, 2, 1, TextureUsages::TEXTURE_BINDING);
        let projections = color.create_view(&Default::default());
        let layers = std::array::from_fn(|i| {
            color.create_view(&TextureViewDescriptor {
                dimension: Some(TextureViewDimension::D2),
                base_array_layer: i as u32,
                array_layer_count: Some(1),
                ..Default::default()
            })
        });
        let multisampled =
            target(COLOR, 1, 4, TextureUsages::empty()).create_view(&Default::default());
        let depth = target(DEPTH, 1, 4, TextureUsages::empty()).create_view(&Default::default());
        let pens = super::pipeline(d, stages, "drawSound", "silverInk", COLOR, true, None);
        let path = d.create_buffer_init(&util::BufferInitDescriptor {
            label: Some("Attractor"),
            contents: bytemuck::cast_slice(&attractor::trajectory()),
            usage: BufferUsages::STORAGE,
        });
        let history = group(
            d,
            &pens,
            &[
                (0, scene.as_entire_binding()),
                (1, music.as_entire_binding()),
                (15, path.as_entire_binding()),
            ],
        );
        Self {
            meshes,
            pens,
            history,
            pipeline,
            inputs,
            projections,
            layers,
            depth,
            multisampled,
        }
    }

    #[cfg(any(test, all(windows, feature = "windows-app")))]
    pub(super) fn clear_projection(&self, encoder: &mut CommandEncoder) {
        drop(encoder.begin_render_pass(&RenderPassDescriptor {
            label: Some("Clear flat sculpture"),
            color_attachments: &[Some(RenderPassColorAttachment {
                view: &self.layers[0],
                resolve_target: None,
                ops: Operations {
                    load: LoadOp::Clear(Color::TRANSPARENT),
                    store: StoreOp::Store,
                },
            })],
            ..Default::default()
        }));
    }

    pub(super) fn paint(&self, encoder: &mut CommandEncoder, plan: [u32; 2]) {
        for (slot, id) in plan.into_iter().enumerate() {
            if slot != 0 && id == plan[0] {
                break;
            }
            if TRACES
                .iter()
                .any(|&scene| id == super::backdrop(scene as f32) as u32)
            {
                // Plot 48 paths from the same spectral history as the live sheet.
                // The pen controls its own coverage. Reuse the resolved layer
                // without an extra buffer, depth attachment or MSAA pass.
                let mut pen = encoder.begin_render_pass(&RenderPassDescriptor {
                    label: Some("Spectral traces"),
                    color_attachments: &[Some(RenderPassColorAttachment {
                        view: &self.layers[slot],
                        resolve_target: None,
                        ops: Operations {
                            load: LoadOp::Clear(Color::TRANSPARENT),
                            store: StoreOp::Store,
                        },
                    })],
                    ..Default::default()
                });
                pen.set_pipeline(&self.pens);
                pen.set_bind_group(0, &self.history, &[]);
                let first = id * 64;
                pen.draw(0..2 * 513, first..first + 48);
                continue;
            }
            let Some(mesh) = self.meshes.iter().find(|mesh| mesh.backdrop == id) else {
                continue;
            };
            let mut pass = encoder.begin_render_pass(&RenderPassDescriptor {
                label: Some("Sculpture"),
                color_attachments: &[Some(RenderPassColorAttachment {
                    view: &self.multisampled,
                    resolve_target: Some(&self.layers[slot]),
                    ops: Operations {
                        load: LoadOp::Clear(Color::TRANSPARENT),
                        store: StoreOp::Discard,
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
            pass.set_pipeline(&self.pipeline);
            pass.set_bind_group(0, &self.inputs, &[]);
            mesh.draw(&mut pass);
        }
    }
}

#[test]
fn baked_models_have_complete_faces_and_unit_normals() {
    let mut registered = std::collections::HashSet::from(TRACES);
    for &(id, data) in ART {
        assert!(registered.insert(id), "Two projections for {id}");
        assert!((13..crate::choreography::WORLDS as u32).contains(&id));
        check_mesh(id, data);
    }
}

#[cfg(test)]
pub(super) fn check_mesh(id: impl std::fmt::Display, data: &[u8]) {
    let (points, faces) = decode(data);
    for point in points.chunks_exact(STRIDE) {
        let normal = point[8..11]
            .iter()
            .map(|&q| (q as i8 as f32 / 127.).powi(2))
            .sum::<f32>();
        assert!((normal - 1.).abs() < 0.018);
        assert!(point[12] < 9);
    }
    let mut used = vec![false; points.len() / STRIDE];
    for triangle in faces.chunks_exact(6) {
        let corners: [[i32; 3]; 3] = std::array::from_fn(|i| {
            let index = u16::from_le_bytes(triangle[2 * i..][..2].try_into().unwrap()) as usize;
            used[index] = true;
            let p = &points[STRIDE * index..];
            std::array::from_fn(|j| i16::from_le_bytes([p[j * 2], p[j * 2 + 1]]) as i32)
        });
        let [a, b, c] = corners;
        let area = |i: usize, j: usize| {
            (b[i] - a[i]) as i64 * (c[j] - a[j]) as i64
                - (c[i] - a[i]) as i64 * (b[j] - a[j]) as i64
        };
        assert!(
            area(0, 1) != 0 || area(0, 2) != 0 || area(1, 2) != 0,
            "collapsed face in mesh {id}"
        );
    }
    assert!(used.into_iter().all(|v| v));
}

#[test]
#[ignore = "GPU verification of packed Blender coordinates and vertex pulling"]
fn sculpture_projection() {
    // The central crystal is taller than it is wide, with both tips clear
    // of the ring. Test the GPU output, not just decoded file coordinates.
    let mut r = unsafe { crate::renderer::Renderer::new(std::ptr::null_mut()).unwrap() };
    let image = super::texture(&r.device, WIDTH, HEIGHT, COLOR);
    let m = &mut r.visual.models;
    let id = super::backdrop(64.) as u32;
    let (points, faces) = decode(ART.iter().find(|p| p.0 == 64).unwrap().1);
    let crystal: Vec<u8> = faces
        .chunks_exact(6)
        .filter(|triangle| {
            let i = u16::from_le_bytes([triangle[0], triangle[1]]) as usize;
            points[i * STRIDE + 13] == 1
        })
        .flatten()
        .copied()
        .collect();
    let mesh = m.meshes.iter_mut().find(|x| x.backdrop == id).unwrap();
    mesh.indices = r.device.create_buffer_init(&util::BufferInitDescriptor {
        label: Some("Prism silhouette"),
        usage: BufferUsages::INDEX,
        contents: &crystal,
    });
    mesh.count = (crystal.len() / 2) as u32;
    m.layers[0] = image.create_view(&Default::default());
    let mut encoder = r.device.create_command_encoder(&Default::default());
    m.paint(&mut encoder, [id, id]);
    r.queue.submit([encoder.finish()]);
    let pixels = r.readback(&image);
    let mut lo = [WIDTH, HEIGHT];
    let mut hi = [0, 0];
    for (i, pixel) in pixels.chunks_exact(4).enumerate() {
        if pixel[3] > 127 {
            let p = [i as u32 % WIDTH, i as u32 / WIDTH];
            for axis in 0..2 {
                lo[axis] = lo[axis].min(p[axis]);
                hi[axis] = hi[axis].max(p[axis]);
            }
        }
    }
    let [w, h] = [hi[0].saturating_sub(lo[0]), hi[1].saturating_sub(lo[1])];
    assert!(
        w > 80 && h > 3 * w / 2,
        "unexpected prism silhouette {w} x {h}"
    );
}

#[cfg(test)]
fn project(r: &crate::renderer::Renderer, music: &crate::analysis::Music) {
    use super::{Frame, RoomLight, Style, Visual};
    let f = Frame {
        time: 0.5,
        style: Style::default(),
        target: &r.visual.models.layers[0],
        width: WIDTH,
        height: HEIGHT,
    };
    r.visual.upload(&r.queue, music, &f, RoomLight::default());
    let mut encoder = r.device.create_command_encoder(&Default::default());
    r.visual.models.paint(
        &mut encoder,
        super::SpectralTide::plan(music, f.style).worlds,
    );
    r.queue.submit([encoder.finish()]);
}

#[test]
#[ignore = "Mixed models and historical traces keep the correct pose and layer"]
fn sculpture_projection_during_handoffs() {
    let mut r = unsafe { crate::renderer::Renderer::new(std::ptr::null_mut()).unwrap() };
    let layers = [0, 1].map(|_| super::texture(&r.device, WIDTH, HEIGHT, COLOR));
    r.visual.models.layers = layers
        .each_ref()
        .map(|t| t.create_view(&Default::default()));
    let mut m = crate::analysis::Music::default();
    m.rhythm.travel = 2.3;
    let mut draw = |a: u32, b: u32| {
        m.journey.current = a;
        m.journey.next = b;
        m.journey.first_shape = [(a % 5) as u8, (b % 5) as u8];
        m.journey.mix = if a == b { 0. } else { 0.5 };
        project(&r, &m);
    };
    // Exercise both orders of the layer assignment. The isolated projection
    // must be unchanged even while the final composite is morphing.
    let mut ids: Vec<_> = ART.iter().map(|x| x.0).chain(TRACES).collect();
    ids.sort_unstable();
    for i in 0..ids.len() {
        let id = ids[i];
        draw(id, id);
        let alone = r.readback(&layers[0]);
        let pixels = alone
            .chunks_exact(4)
            .filter(|px| px[..3].iter().any(|&v| v > 8))
            .count();
        assert!(pixels > 500, "Missing projection for {id}");
        for other in [
            ids[(i + 1) % ids.len()],
            ids[(i + ids.len() - 1) % ids.len()],
        ] {
            draw(other, id);
            let paired = r.readback(&layers[usize::from(id > other)]);
            assert!(alone == paired, "Projection changed for {other} to {id}");
        }
    }
}

#[test]
#[ignore = "Follow a chromatic scale through analysis into the crystals and vault"]
fn sculpture_projection_of_twelve_notes() {
    use crate::analysis::{Analyzer, Music, HOP};
    let mut r = unsafe { crate::renderer::Renderer::new(std::ptr::null_mut()).unwrap() };
    let projection = super::texture(&r.device, WIDTH, HEIGHT, COLOR);
    r.visual.models.layers[0] = projection.create_view(&Default::default());
    let render = |music: &Music| {
        project(&r, music);
        r.readback(&projection)
    };
    for note in 0..12 {
        // No target note is supplied to the visualizer. Compare the measured
        // response with the same instant and only the note lights suppressed.
        let mut a = Analyzer::new(48000.);
        let hz = 440. * 2f32.powf((note as f32 - 9.) / 12.);
        for tick in 0..94 {
            let samples: [_; HOP] = std::array::from_fn(|i| {
                let phase = (tick * HOP + i) as f32 * hz * std::f32::consts::TAU / 48000.;
                [0.19 * phase.sin(); 2]
            });
            a.push(&samples, ((tick + 1) * HOP) as f64 / 48000.);
        }
        for world in [71, 73] {
            let music = &mut a.music;
            music.journey.current = world;
            music.journey.next = world;
            // Hold the camera for a fixed readout. The analyzer still chooses
            // every note and intensity, including any harmonic leakage.
            music.journey.appearance = [0; 2];
            music.journey.first_shape = [0; 2];
            music.journey.poise[0] = 0.;
            music.journey.movement.pose = [0.; 4];
            music.rhythm.travel = 0.;
            music.voice.pan = 0.;
            let chroma = music.harmony.chroma;
            let upper = music.upper;
            let lit = render(music);
            music.harmony.chroma = [0.; 12];
            music.upper = [0.; 12];
            let muted = render(music);
            music.harmony.chroma = chroma;
            music.upper = upper;
            let mut energy = [0u64; 12];
            for (i, (a, b)) in lit.chunks_exact(4).zip(muted.chunks_exact(4)).enumerate() {
                let x = 3.1 * ((i as u32 % WIDTH) as f32 / WIDTH as f32 - 0.5);
                let k = if world == 71 {
                    (x / 0.223 + 5.5).round().clamp(0., 11.) as usize
                } else {
                    // Isolate the outside course. Its twelve openings start
                    // half a step from the crystal pairs' chromatic scale.
                    if a == b {
                        continue;
                    }
                    let y = 2.48 * (0.5 - (i as u32 / WIDTH) as f32 / HEIGHT as f32);
                    let (u, v) = (x / 0.697, y / 0.563);
                    if u * u + v * v < 1.21 {
                        continue;
                    }
                    let angle = v.atan2(u).rem_euclid(std::f32::consts::TAU);
                    ((12. * angle / std::f32::consts::TAU) as usize) % 12
                };
                energy[k] += (0..3).map(|j| a[j].abs_diff(b[j]) as u64).sum::<u64>();
            }
            let (strongest, peak) = energy.iter().enumerate().max_by_key(|p| p.1).unwrap();
            assert!(
                *peak > 10000 && strongest == note,
                "world {world}, note {note}, changes {energy:?}"
            );
        }
    }
}
