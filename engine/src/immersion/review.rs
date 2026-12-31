use super::*;
use crate::renderer::Renderer;
use std::{
    io::Write,
    process::{Command, Stdio},
};

impl Stage {
    fn readback(&self, eye: &Texture) -> Vec<u8> {
        Renderer::readback_on(&self.device, &self.queue, eye)
    }
}

#[cfg(all(windows, feature = "windows-app"))]
#[test]
#[ignore = "Requires Direct3D 12. No headset, desktop renderer or audio capture."]
fn dx12_first_frame() {
    let start = std::time::Instant::now();
    let instance = runtime::dx12();
    let adapter = pollster::block_on(instance.request_adapter(&Default::default())).unwrap();
    let (device, queue) = pollster::block_on(adapter.request_device(
        &DeviceDescriptor {
            required_features: adapter.features() & Features::RG11B10UFLOAT_RENDERABLE,
            ..Default::default()
        },
        None,
    ))
    .unwrap();
    let extent = [384, 336];
    let mut stage = Stage::opening(&device, &queue, TextureFormat::Rgba8Unorm, extent);
    assert!(stage.artwork.is_none());
    stage.sequence.arrival = 1.;
    let origin = Origin::centered(pair(0.));
    stage.stereo(pair(0.).map(|e| origin.relative(e)), 1., 1., 1., extent);
    let [left, right] = stage.eyes.each_ref().map(|t| stage.readback(t));
    eprintln!("First stereo frame in {:?}", start.elapsed());
    assert!(left != right);
    for eye in [left, right] {
        assert!(eye.chunks_exact(4).any(|px| px[1] > 65));
    }
    let pending = runtime::compile_artwork(&stage).unwrap();
    let mut frames = 0;
    loop {
        match pending
            .receiver
            .recv_timeout(std::time::Duration::from_millis(100))
        {
            Ok(art) => {
                stage.artwork = Some(art);
                break;
            }
            Err(std::sync::mpsc::RecvTimeoutError::Timeout) => {
                assert!(start.elapsed().as_secs() < 240);
                stage.stereo(
                    pair(0.).map(|e| origin.relative(e)),
                    frames as f32 * 0.1,
                    1.,
                    1.,
                    extent,
                );
                frames += 1;
            }
            Err(err) => panic!("VR compilation failed: {err}"),
        }
    }
    eprintln!(
        "{frames} opening frames while loading artwork in {:?}",
        start.elapsed()
    );
    stage.arrival = 1.;
    stage.stereo(pair(0.).map(|e| origin.relative(e)), 1., 1., 1., extent);
    assert!(stage.readback(&stage.eyes[0]) != stage.readback(&stage.eyes[1]));
}

fn pair(yaw: f32) -> [Eye; 2] {
    let (s, c) = yaw.sin_cos();
    std::array::from_fn(|i| {
        let ipd = if i == 0 { -0.032 } else { 0.032 };
        Eye {
            position: [ipd * c, 1.6, -ipd * s],
            orientation: [0., (yaw * 0.5).sin(), 0., (yaw * 0.5).cos()],
            tangents: [-1.14, 1.14, -0.98, 0.98],
        }
    })
}

#[test]
fn recenter_is_level_and_preserves_ipd() {
    for angle in [-2.9, 0., 1., 2.8] {
        let eyes = pair(angle);
        let o = Origin::centered(eyes);
        for (a, b) in eyes.map(|e| o.relative(e)).iter().zip(pair(0.)) {
            assert!((a.position[0] - b.position[0]).abs() < 1e-5);
            assert!(a.position[1].abs() < 1e-5 && a.position[2].abs() < 1e-5);
            assert!((a.orientation[3] - 1.).abs() < 1e-5);
        }
    }
}

#[test]
fn catalogue_and_shader() {
    for w in &WORLDS {
        assert!(gpu::gallery::has_sculpture(w.id));
    }
    let src = ROOM_SHADER;
    let module =
        naga::front::wgsl::parse_str(src).unwrap_or_else(|e| panic!("{}", e.emit_to_string(src)));
    naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::empty(),
    )
    .validate(&module)
    .unwrap();
}

fn directions(origin: Origin) -> [[Eye; 2]; 6] {
    use std::f32::consts::{FRAC_PI_2, FRAC_PI_4, PI};
    std::array::from_fn(|i| {
        let yaw = [0., FRAC_PI_2, PI, -FRAC_PI_2, 0., 0.][i];
        let mut eyes = pair(yaw).map(|e| origin.relative(e));
        for (side, eye) in eyes.iter_mut().enumerate() {
            // Exercise asymmetric frusta as well as the centred movie eyes.
            let shift = if side == 0 { -0.084 } else { 0.084 };
            eye.tangents = [-1.14 + shift, 1.14 + shift, -0.91, 1.04];
            if i >= 4 {
                let a = if i == 4 { FRAC_PI_4 } else { -FRAC_PI_4 };
                eye.orientation = [a.sin(), 0., 0., a.cos()];
            }
        }
        eyes
    })
}

// Headless binocular inspection. No capture, live clock or output devices.
#[test]
#[ignore]
fn stereo() {
    let root = std::env::var_os("STEREO_DIR").map(std::path::PathBuf::from);
    let extent = [384, 336];
    let (device, queue) = Renderer::offscreen_device();
    let mut stage = Stage::opening(&device, &queue, gpu::FORMAT, extent);
    stage.artwork = Some(Box::new(
        Artwork::new(
            &device,
            &queue,
            &stage.uniforms,
            gpu::FORMAT,
            featured,
            || true,
        )
        .unwrap(),
    ));
    let mut analyzer = crate::Analyzer::new(48000.);
    let origin = Origin::centered(pair(0.));
    let frames = if root.is_some() { 360 } else { 1 };
    stage.arrival = 1.;
    stage.sequence.arrival = 1.;
    let mut sample = 0;
    let mut misses = Vec::new();
    for reel in 0..2 {
        let mut movie = root.as_ref().map(|p| {
            std::fs::create_dir_all(p).unwrap();
            Command::new("ffmpeg")
                .args([
                    "-nostdin",
                    "-v",
                    "error",
                    "-f",
                    "rawvideo",
                    "-pix_fmt",
                    "bgra",
                    "-s",
                    "768x336",
                    "-r",
                    "60",
                    "-i",
                    "-",
                    "-f",
                    "lavfi",
                    "-i",
                    "anullsrc=r=48000:cl=stereo",
                    "-shortest",
                    "-c:a",
                    "aac",
                    "-c:v",
                    "libx264",
                    "-threads",
                    "3",
                    "-preset",
                    "veryfast",
                    "-pix_fmt",
                    "yuv420p",
                    "-movflags",
                    "+faststart",
                ])
                .arg(p.join(format!("{reel}.mp4")))
                .stdin(Stdio::piped())
                .spawn()
                .unwrap()
        });
        for shot in if reel == 0 { 0..3 } else { 3..CHAPTERS } {
            stage.sequence.index = shot;
            stage.sequence.age = 0.;
            for frame in 0..frames {
                let wave: [_; 800] = std::array::from_fn(|_| {
                    sample += 1;
                    crate::fixture::signal(sample)
                });
                analyzer.push(&wave, sample as f64 / 48000.);
                let time = frame as f32 / 60.;
                stage.music.update_from(&analyzer.music);
                let pan = 0.5 * (1. - (time * std::f32::consts::TAU / 6.).cos());
                let angle = pan * [0.45, -0.61, 0.58, -0.49, 0.68, -0.56][shot];
                let pitch = pan * [-0.35, 0.24, 0.61, 0.69, 0.16, -0.23][shot];
                let gaze = pair(angle).map(|e| {
                    let mut eye = origin.relative(e);
                    // Simulated seated lean for the review only.
                    eye.position[0] -= pan * 0.16 * angle.signum();
                    eye.position[2] -= pan * 0.12;
                    let [_, y, _, w] = eye.orientation;
                    let (a, b) = (pitch * 0.5).sin_cos();
                    eye.orientation = [w * a, y * b, -y * a, w * b];
                    eye
                });
                stage.advance(1. / 60., true, reel == 1, false);
                stage.stereo(gaze, time + 8., 1., 1., extent);
                let [l, r] = stage.eyes.each_ref().map(|t| stage.readback(t));
                if frame == 0 {
                    assert!(l != r, "identical eye buffers");
                    assert!(l.chunks_exact(4).any(|c| c[1] > 65));
                    if frames == 1 {
                        // A change of desktop edition must never flip a VR rig.
                        stage.music.journey.appearance = [31, 73];
                        stage.music.journey.first_shape = [2, 9];
                        stage.stereo(pair(0.).map(|e| origin.relative(e)), 8., 1., 1., extent);
                        assert!(l == stage.readback(&stage.eyes[0]));
                        // Keep the left camera fixed while moving only the
                        // midpoint. Isolate the particle response from parallax.
                        let mut probe = gaze;
                        probe[1].position[2] -= 0.5;
                        stage.stereo(probe, 8., 1., 1., extent);
                        let parted = stage.readback(&stage.eyes[0]);
                        assert!(
                            l.iter()
                                .zip(&parted)
                                .filter(|(a, b)| a.abs_diff(**b) > 3)
                                .count()
                                > 50,
                            "no response to proximity in chapter {shot}"
                        );
                        stage.stereo(probe, 8., 0., 1., extent);
                        let still = stage.readback(&stage.eyes[0]);
                        stage.stereo(gaze, 8., 0., 1., extent);
                        assert!(
                            still == stage.readback(&stage.eyes[0]),
                            "reduced motion moved notes"
                        );
                        if stage.sequence.design() != Design::Chladni {
                            // Check that the original mesh contributes to the forward image.
                            stage.arrival = 0.;
                            stage.stereo(pair(0.).map(|e| origin.relative(e)), 8., 1., 1., extent);
                            let empty = stage.readback(&stage.eyes[0]);
                            assert!(
                                empty
                                    .iter()
                                    .zip(&l)
                                    .filter(|(a, b)| a.abs_diff(**b) > 10)
                                    .count()
                                    > 1000
                            );
                            stage.arrival = 1.;
                        }
                        for (view, mut eyes) in directions(origin).into_iter().enumerate() {
                            stage.stereo(eyes, 8., 1., 1., extent);
                            let pixels = stage.readback(&stage.eyes[0]);
                            assert!(pixels
                                .chunks_exact(4)
                                .any(|c| c[..3].iter().any(|&x| x > 48)));
                            if let Some(path) = std::env::var_os("STEREO_STILLS") {
                                std::fs::write(
                                    std::path::PathBuf::from(path)
                                        .join(format!("{shot}-{view}.bgra")),
                                    &pixels,
                                )
                                .unwrap();
                            }
                            // Require the instrument in all six directions,
                            // independent of the sky and scene artwork.
                            stage.hide_spectrum = true;
                            stage.stereo(eyes, 8., 1., 1., extent);
                            let bare = stage.readback(&stage.eyes[0]);
                            stage.hide_spectrum = false;
                            let lit = bare
                                .chunks_exact(4)
                                .zip(pixels.chunks_exact(4))
                                .filter(|(a, b)| (0..3).any(|i| a[i].abs_diff(b[i]) > 8))
                                .count();
                            let threshold = match stage.sequence.design() {
                                Design::Tunnel => pixels.len() / 40,
                                _ => 150,
                            };
                            if lit < threshold {
                                misses.push((shot, view, lit));
                            }
                            if stage.sequence.design() == Design::Ocean && view == 4 {
                                // The ceiling has no main actor. At constant
                                // level and pitch, pan alone must relight it.
                                let original = stage.music.voice;
                                stage.music.voice.lead = 1.;
                                stage.music.voice.register = 0.4;
                                let [west, east] = [-1., 1.].map(|pan| {
                                    stage.music.voice.pan = pan;
                                    stage.stereo(eyes, 8., 1., 1., extent);
                                    stage.readback(&stage.eyes[0])
                                });
                                stage.music.voice = original;
                                let mut change = [0_i64; 2];
                                for (i, (w, e)) in
                                    west.chunks_exact(4).zip(east.chunks_exact(4)).enumerate()
                                {
                                    let width = extent[0] as usize;
                                    let side = usize::from(i % width >= width / 2);
                                    for c in 0..3 {
                                        change[side] += i64::from(e[c]) - i64::from(w[c]);
                                    }
                                }
                                assert!(
                                    change[0] < -1000 && change[1] > 1000,
                                    "lead pan {change:?}"
                                );
                            }
                            for eye in &mut eyes {
                                eye.position[0] += 0.26;
                            }
                            stage.stereo(eyes, 8., 1., 1., extent);
                            let lean = stage.readback(&stage.eyes[0]);
                            assert!(
                                pixels
                                    .iter()
                                    .zip(lean)
                                    .filter(|(a, b)| a.abs_diff(*b) > 10)
                                    .count()
                                    > 300,
                                "missing parallax {shot} {view}"
                            );
                        }
                    }
                }
                if let Some(m) = &mut movie {
                    let sink = m.stdin.as_mut().unwrap();
                    for (a, b) in l.chunks_exact(1536).zip(r.chunks_exact(1536)) {
                        sink.write_all(a).unwrap();
                        sink.write_all(b).unwrap();
                    }
                }
            }
        }
        if let Some(mut m) = movie {
            assert!(m.wait().unwrap().success());
        }
    }
    if root.is_none() {
        // Walk through the other four rotations with the same held note.
        // Every pairing must render distinct eyes and a visible spectroscope.
        let gaze = pair(0.).map(|e| origin.relative(e));
        for chapter in 0..4 * CHAPTERS {
            stage.advance(0.1, true, false, true);
            for _ in 0..30 {
                stage.advance(0.1, true, false, false);
            }
            if stage.sequence.design() == Design::Chladni {
                continue;
            }
            stage.music.update_from(&analyzer.music);
            stage.stereo(gaze, 8., 1., 1., extent);
            let left = stage.readback(&stage.eyes[0]);
            assert!(left != stage.readback(&stage.eyes[1]));
            if let Some(path) = std::env::var_os("STEREO_STILLS") {
                std::fs::write(
                    std::path::PathBuf::from(path).join(format!("mix-{chapter:02}.bgra")),
                    &left,
                )
                .unwrap();
            }
            stage.hide_spectrum = true;
            stage.stereo(gaze, 8., 1., 1., extent);
            stage.hide_spectrum = false;
            let bare = stage.readback(&stage.eyes[0]);
            assert!(
                left.iter()
                    .zip(bare)
                    .filter(|(a, b)| a.abs_diff(*b) > 8)
                    .count()
                    > 300,
                "missing spectrum in pairing {chapter}"
            );
        }
    }
    assert!(
        misses.is_empty(),
        "missing spectrum (chapter, direction, pixels) {misses:?}"
    );
}

#[test]
fn quality_responds_to_misses_at_both_refresh_rates() {
    for hz in [72, 90] {
        let period = 1_000_000_000 / hz;
        let mut quality = Quality::default();
        for _ in 0..90 {
            quality.observe(period, period);
        }
        assert_eq!(quality.extent([1000, 1200]), [900, 1080]);
        for _ in 0..18 {
            quality.observe(period * 2, period);
        }
        assert_eq!(quality.extent([1000, 1200]), [600, 720]);
        for _ in 0..1800 {
            quality.observe(period, period);
        }
        assert_eq!(quality.extent([1000, 1200]), [1000, 1200]);
    }
}

#[test]
fn comfort_controls_and_transition() {
    let mut seq = Sequence::default();
    for _ in 0..600 {
        seq.tick(0.1, true, false, true, false);
    }
    assert_eq!((seq.index, seq.drift), (0, 0.));
    for _ in 0..600 {
        seq.tick(0.1, true, true, false, false);
    }
    assert_eq!((seq.index, seq.drift), (1, 0.));
    seq.tick(0.1, true, true, true, true);
    assert!(seq.drift > 0.);
    for _ in 0..20 {
        seq.tick(0.1, true, false, false, false);
        if seq.index == 2 {
            assert_eq!(seq.arrival, 0.);
            return;
        }
    }
    panic!("manual advance failed");
}

#[test]
fn history_wraps_and_separates_attack_from_decay() {
    let mut m = Music::default();
    m.next = 0;
    let n = m.history.len();
    m.history[n - 1][127] = 0.3;
    m.history[n - 46][0] = 0.6;
    m.edge[127] = 0.9;
    let u = Uniform::new(&m, &Sequence::default(), 0., 1., pair(0.), 1., 1.);
    assert_eq!(u.bands[127][3], 0.9);
    assert_eq!(u.history[31][3], 0.3);
    assert_eq!(u.history[15 * 32][0], 0.6);
}

#[test]
fn tunnel_is_closed_and_keeps_clearance() {
    let indices = grid_indices(COLUMNS, SPANS);
    assert_eq!(indices.len(), 6 * usize::from(SPANS) * usize::from(COLUMNS));
    assert_eq!(
        indices.iter().copied().max(),
        Some((COLUMNS + 1) * (SPANS + 1) - 1)
    );
    for w in &WORLDS {
        let [rx, ry, lobes, flute] = w.palette.section;
        // Integer lobes and the repeated endpoint keep the seam closed.
        assert_eq!(lobes.fract(), 0.);
        assert!(rx.min(ry) - flute.abs() - 0.12 - 0.24 > 2.3);
    }
}

#[test]
fn rotations_change_pairings_only_in_black() {
    let mut seq = Sequence::default();
    let mut seen = [const { Vec::new() }; WORLDS.len()];
    for _ in 0..WORLDS.len() {
        for chapter in 0..CHAPTERS {
            assert_eq!(seq.index, chapter);
            let design = seq.design();
            if let Some(list) = seen.get_mut(chapter) {
                assert!(!list.contains(&design));
                list.push(design);
            } else {
                assert_eq!(design, Design::Chladni);
            }
            for _ in 0..20 {
                seq.tick(0.1, true, true, false, false);
            }
            for step in 0..20 {
                seq.tick(0.1, true, true, false, step == 0);
                if seq.index != chapter {
                    assert_eq!(seq.arrival, 0.);
                    break;
                }
                assert_eq!(seq.design(), design);
            }
        }
    }
}

#[test]
fn listener_and_phrase_are_shared_and_history_wraps() {
    let mut music = Music::default();
    music.next = 5;
    for i in 1..=24 {
        let row = (music.next + music.history.len() - i) % music.history.len();
        music.history[row][..16].fill(1.);
    }
    music.history[music.next].fill(1.); // outside the window
    let seq = Sequence::default();
    let mut eyes = pair(1.);
    for eye in &mut eyes {
        eye.position[0] += 0.25;
    }
    for gaze in [eyes, [eyes[1], eyes[0]]] {
        let u = Uniform::new(&music, &seq, 0., 1., gaze, 1., 1.);
        assert_eq!(&u.listener[..3], &[0.25, 1.6, 0.]);
        assert_eq!(u.phrase[0], 1.);
        assert_eq!(u.phrase[1], (16_f32 / 128.).sqrt());
    }
}

#[test]
fn indexed_grids_keep_the_original_uvs() {
    for (cols, rows) in [(1, 1), (12, 10), (96, 6), (COLUMNS, SPANS)] {
        let indices = grid_indices(cols, rows);
        for (i, &vertex) in indices.iter().enumerate() {
            let cell = (i / 6) as u16;
            let col = cell % cols + u16::from(matches!(i % 6, 1 | 4 | 5));
            let row = cell / cols + u16::from(matches!(i % 6, 2 | 3 | 5));
            assert_eq!((vertex % (cols + 1), vertex / (cols + 1)), (col, row));
        }
    }
}
