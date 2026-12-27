//! End-to-end acoustic contrasts. Every pair shares a backing, duration,
//! render clock and total stereo energy. Nothing in the analyzer or shaders
//! is told which performance it received.
use super::*;
use crate::vocalise::{Singer, Vowel};

const RATE: f32 = 48_000.;
const HOPS: usize = 96;

fn energy(samples: &[[f32; 2]]) -> f64 {
    samples
        .iter()
        .flatten()
        .map(|&x| f64::from(x).powi(2))
        .sum::<f64>()
        / (2 * samples.len()) as f64
}

fn take(pair: usize, alternate: bool) -> Music {
    let mut analyzer = Analyzer::new(RATE);
    let mut singer = Singer::new(RATE, 748);
    // Warm up both listeners with exactly the same soft instrumental bed.
    let lead_in = HOP * 1097;
    let backing = |i| score(i).map(|x| x * 0.32);
    let bed = (0..lead_in).map(backing).collect::<Vec<_>>();
    analyzer.push(&bed, lead_in as f64 / RATE as f64);
    let mut samples = Vec::with_capacity(HOPS * HOP);
    let mut phase = 0.;
    for i in 0..HOPS * HOP {
        let t = i as f32 / RATE;
        let turn = ramp(0.136, 0.42, t);
        let env = ramp(0., 0.009, t);
        let mut vowel = Vowel {
            open: 0.4,
            bright: 0.49,
            size: 1.,
            air: 0.007,
        };
        let mut pitch = 261.63;
        let mut panning: f32 = 0.;
        let mut sign = 1.;
        match pair {
            0 => {
                if alternate {
                    vowel.open += 0.51 * turn;
                    vowel.bright -= 0.37 * turn;
                }
            }
            1 => pitch *= 2_f32.powf(turn * if alternate { 0.25 } else { -0.25 }),
            2 => {
                if alternate {
                    pitch *= 1. + 0.021 * turn * (TAU * 6.2 * t).sin()
                }
            }
            3 => panning = if alternate { 0.72 } else { -0.72 },
            4 => {
                if alternate {
                    sign = -1.;
                }
            }
            5 => pitch = 43.65 * 2_f32.powf(turn * if alternate { 0.58 } else { -0.32 }),
            6 => pitch = if alternate { 8934. } else { 6581. },
            7 => pitch = 49.,
            _ => unreachable!(),
        }
        phase = (phase + pitch / RATE).fract();
        let note = match pair {
            0..=2 => 0.196 * singer.sample(pitch, vowel),
            3..=5 => 0.147 * ((TAU * phase).sin() + 0.243 * (2. * TAU * phase).sin()),
            6 => 0.49 * (TAU * phase).sin() * (-54. * (t % 0.125)).exp(),
            7 => {
                // Keep the low G ringing in both takes. Strike a drum over
                // it in the second, 52 ms before the rendered frame.
                let held = 0.127 * (TAU * phase).sin();
                let age = (t - 0.46).max(0.);
                let drum = 49. * age + 1.47 * (1. - (-49. * age).exp());
                let kick = 0.43 * (TAU * drum).sin() * (-18. * age).exp();
                held + if alternate { kick } else { 0. }
            }
            _ => unreachable!(),
        } * env;
        let b = backing(i + lead_in);
        samples.push([
            b[0] + (1. - panning).sqrt() * note,
            b[1] + (1. + panning).sqrt() * note * sign,
        ]);
    }
    let gain = (0.01 / energy(&samples)).sqrt() as f32;
    for x in samples.iter_mut().flatten() {
        *x *= gain;
        assert!(x.abs() < 1.);
    }
    assert!((energy(&samples).sqrt() - 0.1).abs() < 1e-7);
    analyzer.push(&samples, (lead_in + samples.len()) as f64 / RATE as f64);
    analyzer.music
}

#[test]
#[ignore = "Metal A/B test of musical contrasts at equal RMS"]
fn equal_energy() {
    // Keep the original contour for cross-world comparisons. Otherwise
    // one alternate taking the lead during the common backing track can
    // conceal a lost response in the painting under it.
    let instrument = super::held_instrument().unwrap_or_default();
    let worlds: Vec<_> = (0..WORLDS).map(|world| (world, instrument)).collect();
    compare(&worlds, "", None);
}

#[test]
#[ignore = "Matched acoustic contrasts with each alternate in its gallery setting"]
fn equal_energy_instruments() {
    // Complement the isolated band probes with complete compositions.
    // Keep both the foreground and the backdrop the same within a pair.
    let settings: Vec<_> = (0..WORLDS)
        .map(|world| (world, super::gallery_instrument(world)))
        .filter(|(_, cue)| cue.design != Design::Tide && cue.variation == 0)
        .collect();
    assert_eq!(settings.len(), Design::ALTERNATES.len());
    compare(&settings, "instrument-", None);
}

#[test]
#[ignore = "Full-screen Specials at matched loudness and a fixed camera clock"]
fn equal_energy_specials() {
    for kind in Special::ALL {
        compare(
            &[(0, Cue::default())],
            &format!("special-{kind:?}-"),
            Some(full_special(kind)),
        );
    }
}

// Freeze every global envelope, the pose and the clock. Moving just one
// narrow block of the live spectrum should play a different part of the
// caudal fan, from the lower rays to the upper ones.
#[test]
#[ignore = "Ligature live and retained band locations on the GPU"]
fn equal_energy_ligature_bands() {
    let (width, height) = (960, 600);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let mut music = Music::default();
    music.rhythm.life = 1.;
    music.detail.fill(128);
    music.journey.special = Some(special::Cue {
        age: 10.,
        ..full_special(Special::Ligature)
    });
    let mut draw = |m: &Music| {
        renderer.draw(
            Frame {
                time: 10.,
                style: Style::default(),
                target: &target,
                width,
                height,
            },
            |snapshot| snapshot.update_from(m),
        );
        renderer.readback(&texture)
    };
    let background = draw(&music);
    let location = |image: &[u8]| {
        let mut total = 0;
        let mut x = 0;
        let mut y = 0;
        for (i, (a, b)) in image
            .chunks_exact(4)
            .zip(background.chunks_exact(4))
            .enumerate()
        {
            let column = i as u32 % width;
            if column > width * 3 / 5 && (0..3).any(|k| a[k].abs_diff(b[k]) > 8) {
                total += 1;
                x += column;
                y += i as u32 / width;
            }
        }
        assert!(total > 500, "only {total} changed pixels in the tail");
        (
            x as f32 / (total * width) as f32,
            y as f32 / (total * height) as f32,
        )
    };
    let centers = [15, 64, 109].map(|band| {
        let mut note = music.clone();
        note.edge[band - 4..=band + 4].fill(0.81);
        location(&draw(&note)).1
    });
    println!("Live bass, middle, treble heights from top {centers:?}");
    assert!(centers.windows(2).all(|w| w[0] > w[1] + 0.08));
    // Move the same short note back through the ring. It travels away
    // from the body, staying in the middle register as it goes.
    let trail = [33, 71].map(|age| {
        let mut echo = music.clone();
        let end = echo.history.len() - age;
        for row in &mut echo.history[end - 16..end] {
            row[60..=68].fill(0.81);
        }
        let (x, y) = location(&draw(&echo));
        assert!(y > centers[2] && y < centers[0]);
        x
    });
    println!("Retained note positions from left {trail:?}");
    assert!(trail[1] > trail[0] + 0.06);
    assert!(draw(&music) == background, "an old note survived a seek");
    // Neither component of the swimming motion may jump across the
    // 384-beat wrap. Allow for small trigonometric rounding errors.
    music.journey.movement.wheel[0] = 384.;
    let seam = draw(&music)
        .iter()
        .zip(&background)
        .filter(|(a, b)| a.abs_diff(**b) > 8)
        .count();
    assert!(seam < background.len() / 500, "beat seam {seam}");
}

fn compare(settings: &[(usize, Cue)], prefix: &str, special: Option<special::Cue>) {
    let names = [
        "vowel",
        "direction",
        "vibrato",
        "pan",
        "polarity",
        "bass-slide",
        "cymbal-pitch",
        "kick",
    ];
    let (width, height) = (800, 500);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let mut draw = |input: &Music, world: usize, instrument: Cue| {
        // Each take needs its own waveform seed, even at a fixed clock.
        renderer.visual.reset_feedback();
        renderer.draw(
            Frame {
                time: 6.4,
                style: Style::default(),
                target: &target,
                width,
                height,
            },
            |m| {
                m.update_from(input);
                m.journey.current = world as u32;
                m.journey.next = world as u32;
                m.journey.mix = 0.;
                m.journey.instrument = instrument;
                m.journey.special = special;
                m.journey.appearance = [0; 2];
                m.journey.first_shape = [0; 2];
            },
        );
        renderer.readback(&texture)
    };
    let prints = std::env::var_os("RESPONSE_DIR").map(PathBuf::from);
    if let Some(path) = &prints {
        std::fs::create_dir_all(path).unwrap();
    }
    let mut problems = vec![];
    for (pair, name) in names.iter().enumerate() {
        let a = take(pair, false);
        let b = take(pair, true);
        if *name == "kick" {
            let held = &a.journey.movement.marks;
            let hit = &b.journey.movement.marks;
            assert!(held[0][0] > 0.29, "steady bass retriggered the lens");
            assert!((0.03..0.06).contains(&hit[0][0]), "missed the drum attack");
            assert!(hit[1][0] > 0.5, "a held note masked the kick");
        }
        let mut distribution = Vec::new();
        for &(id, instrument) in settings {
            let first = draw(&a, id, instrument);
            if pair == 0 {
                assert!(
                    first == draw(&a, id, instrument),
                    "identical input changed scene {id}"
                );
            }
            let second = draw(&b, id, instrument);
            // Optional proof pairs. These are the exact images being compared.
            if let Some(folder) = &prints {
                for (side, pixels) in [('a', &first), ('b', &second)] {
                    let path = folder.join(format!("{prefix}{name}-{id:02}-{side}.bgra"));
                    std::fs::write(path, pixels).unwrap();
                }
            }
            let changed = first
                .chunks_exact(4)
                .zip(second.chunks_exact(4))
                .filter(|(a, b)| (0..3).any(|c| a[c].abs_diff(b[c]) >= 8))
                .count();
            if changed < 100 {
                problems.push((*name, id, changed));
            }
            distribution.push((changed, id));
        }
        distribution.sort_unstable();
        let n = distribution.len();
        let percent = |k: usize| distribution[k].0 as f64 * 100. / f64::from(width * height);
        println!(
            "{prefix}{name} matched RMS 0.1, changed area min={:.4}% median={:.4}% max={:.4}% least={:?}",
            percent(0),
            (percent((n - 1) / 2) + percent(n / 2)) * 0.5,
            percent(n - 1),
            &distribution[..n.min(3)]
        );
    }
    assert!(problems.is_empty(), "weak acoustic contrasts: {problems:?}");
}
