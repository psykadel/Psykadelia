use super::*;
use crate::choreography::{
    special::{self, Special},
    spectroscope::{self, Design},
    Journey,
};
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
    let mut stage = Stage::opening(
        &device,
        &queue,
        TextureFormat::Rgba8Unorm,
        extent,
        [960, 600],
    );
    assert!(stage.artwork.is_none());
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
    stage.paint(1., Style::default(), |r, f| {
        r.draw(f, |_| {});
    });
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
    assert_eq!(
        SCENES.len() + 1 + Design::ALTERNATES.len() + Special::ALL.len(),
        345
    );
    let src = include_str!("garden.wgsl");
    let module =
        naga::front::wgsl::parse_str(src).unwrap_or_else(|e| panic!("{}", e.emit_to_string(src)));
    naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::empty(),
    )
    .validate(&module)
    .unwrap();
}

// Headless binocular inspection. No capture, live clock or output devices.
#[test]
#[ignore]
fn stereo() {
    let root = std::env::var_os("STEREO_DIR").map(std::path::PathBuf::from);
    let extent = [384, 336];
    let mut stage = Stage::new(
        unsafe { Renderer::new(std::ptr::null_mut()).unwrap() },
        gpu::FORMAT,
        extent,
        [512, 320],
    );
    let mut analyzer = crate::Analyzer::new(48000.);
    let origin = Origin::centered(pair(0.));
    let frames = if root.is_some() { 240 } else { 1 };
    let mut sample = 0;
    for reel in 0..3 {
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
        for shot in 0..3 {
            let scene = [207, 162, 232][shot];
            for frame in 0..frames {
                let wave: [_; 800] = std::array::from_fn(|_| {
                    sample += 1;
                    crate::fixture::signal(sample)
                });
                analyzer.push(&wave, sample as f64 / 48000.);
                let time = frame as f32 / 60.;
                let mut j = Journey::opening(scene);
                if reel == 1 {
                    j.instrument = spectroscope::Cue {
                        design: [Design::Tide, Design::Quicksilver, Design::Oscillon][shot],
                        amount: 1.,
                        variation: 0,
                        progress: 0.4,
                    };
                } else if reel == 2 {
                    j.special = Some(special::Cue {
                        kind: [Special::Augury, Special::Chladni, Special::Ligature][shot],
                        amount: 1.,
                        age: time + 3.,
                        variation: 0,
                    });
                }
                stage.paint(time + 8., Style::default(), |r, f| {
                    r.draw(f, |m| {
                        m.update_from(&analyzer.music);
                        m.journey = j;
                    });
                });
                let angle = if frames == 1 {
                    0.
                } else {
                    (0.5 - 0.5 * (time * 1.5707964).cos()) * [0.68, -0.96, 1.46][shot]
                };
                stage.stereo(
                    pair(angle).map(|e| origin.relative(e)),
                    time + 8.,
                    1.,
                    1.,
                    extent,
                );
                let [l, r] = stage.eyes.each_ref().map(|t| stage.readback(t));
                if frame == 0 {
                    assert!(l != r, "identical eye buffers");
                    assert!(l.chunks_exact(4).any(|c| c[1] > 65));
                    eprintln!("stereo {reel} / {shot}");
                }
                if frames == 1 && reel == 0 && scene == 232 {
                    // Turn all the way around. Look at the original articulated
                    // mesh from two positions while freezing its performance.
                    let back = pair(std::f32::consts::PI).map(|e| origin.relative(e));
                    stage.stereo(back, time + 8., 1., 1., extent);
                    let rear = stage.readback(&stage.eyes[0]);
                    assert!(rear != l);
                    let suit = rear
                        .chunks_exact(384 * 4)
                        .skip(118)
                        .take(42)
                        .flat_map(|row| row[162 * 4..222 * 4].chunks_exact(4))
                        .filter(|px| px[2] > 105 && px[2] > px[0])
                        .count();
                    assert!(
                        suit > 120,
                        "the rear rider's amber jersey disappeared ({suit} pixels)"
                    );
                    let offset = back.map(|mut e| {
                        e.position[0] += 0.25;
                        e
                    });
                    stage.stereo(offset, time + 8., 1., 1., extent);
                    let leaned = stage.readback(&stage.eyes[0]);
                    let changed = rear
                        .iter()
                        .zip(&leaned)
                        .filter(|(a, b)| a.abs_diff(**b) > 12)
                        .count();
                    assert!(changed > 10000, "expected positional parallax");
                    if let Some(path) = std::env::var_os("STEREO_REAR_BGRA") {
                        std::fs::write(path, rear).unwrap();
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
fn reduced_motion_keeps_the_stage_while_the_music_changes() {
    let mut m = Music::default();
    let uniforms = |m: &Music| Uniform::new(m, 12., 0., pair(0.)[0], 1.);
    let start = uniforms(&m);
    m.journey = Journey::opening(162);
    m.journey.special = Some(special::Cue {
        kind: Special::Augury,
        amount: 1.,
        age: 4.,
        variation: 0,
    });
    m.spectrum[47] = 0.85;
    let next = uniforms(&m);
    assert_eq!(start.current, next.current);
    assert_eq!(start.special, next.special);
    assert_eq!(start.eye, next.eye);
    assert_ne!(start.bands[47], next.bands[47]);
}

// Exercise the real GPU paths, including the inactive desktop's first
// transition, rather than just counting catalogue rows.
#[test]
#[ignore]
fn all_designs() {
    let extent = [176, 160];
    let mut stage = Stage::new(
        unsafe { Renderer::new(std::ptr::null_mut()).unwrap() },
        gpu::FORMAT,
        extent,
        [320, 200],
    );
    let mut analyzer = crate::Analyzer::new(48000.);
    let audio: Vec<_> = (0..48000).map(crate::fixture::signal).collect();
    analyzer.push(&audio, 1.);
    let origin = Origin::centered(pair(0.));
    let worlds = (0..SCENES.len()).map(|i| Journey::opening(i as u32));
    let scopes = std::iter::once(Design::Tide)
        .chain(Design::ALTERNATES)
        .map(|design| {
            let mut j = Journey::opening(162);
            j.instrument = spectroscope::Cue {
                design,
                amount: 1.,
                variation: 0,
                progress: 0.5,
            };
            j
        });
    let specials = Special::ALL.map(|kind| {
        let mut j = Journey::opening(207);
        j.special = Some(special::Cue {
            kind,
            amount: 1.,
            age: 8.,
            variation: 0,
        });
        j
    });
    for (i, j) in worlds.chain(scopes).chain(specials).enumerate() {
        let t = 10. + (i as f32) / 60.;
        stage.paint(t, Style::default(), |r, f| {
            r.draw(f, |m| {
                m.update_from(&analyzer.music);
                m.journey = j;
            });
        });
        stage.stereo(pair(0.).map(|e| origin.relative(e)), t, 1., 1., extent);
        let [l, r] = stage.eyes.each_ref().map(|eye| stage.readback(eye));
        assert!(
            l != r && l.chunks_exact(4).any(|c| c[0].max(c[1]).max(c[2]) > 60),
            "design {i}"
        );
        if i % 25 == 0 {
            eprintln!("checked stereo design {i}");
        }
    }
    for angle in [1.57, 3.14, -1.57] {
        stage.stereo(pair(angle).map(|e| origin.relative(e)), 16., 1., 1., extent);
        let pixels = stage.readback(&stage.eyes[0]);
        assert!(
            pixels
                .chunks_exact(4)
                .filter(|c| c[0].max(c[1]).max(c[2]) > 60)
                .count()
                > 1000
        );
    }
}
