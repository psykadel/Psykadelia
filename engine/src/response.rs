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
    compare(&worlds, &[("", None)]);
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
    compare(&settings, &[("instrument-", None)]);
}

#[test]
#[ignore = "Full-screen Specials at matched loudness and a fixed camera clock"]
fn equal_energy_specials() {
    // Share both the renderer and the actual performances across the
    // catalog. Rebuilding all pipelines per piece used to dominate this test.
    // A new subject often takes over halfway through a Special. The
    // peacock must still answer the same sounds as the rose window.
    let cues: Vec<_> = special_studies()
        .flat_map(|kind| {
            let cue = full_special(kind);
            [
                ("special-", Some(cue)),
                ("late-special-", Some(special::Cue { age: 19., ..cue })),
            ]
        })
        .collect();
    compare(&[(0, Cue::default())], &cues);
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

fn compare(settings: &[(usize, Cue)], takes: &[(&str, Option<special::Cue>)]) {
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
    let mut draw = |input: &Music, world: usize, instrument: Cue, special: Option<special::Cue>| {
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
        for &(prefix, special) in takes {
            let label;
            let prefix = if let Some(cue) = special {
                label = format!("{prefix}{:?}-", cue.kind);
                label.as_str()
            } else {
                prefix
            };
            let mut distribution = Vec::new();
            for &(id, instrument) in settings {
                let first = draw(&a, id, instrument, special);
                if pair == 0 {
                    assert!(
                        first == draw(&a, id, instrument, special),
                        "identical input changed scene {id}"
                    );
                }
                let second = draw(&b, id, instrument, special);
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
                    problems.push((format!("{prefix}{name}"), id, changed));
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
    }
    assert!(problems.is_empty(), "weak acoustic contrasts: {problems:?}");
}

// Centroid of the change in all three colour channels, in pixels.
fn response_center(before: &[u8], after: &[u8], width: u32) -> (f32, f32) {
    let mut mass = 0u64;
    let mut x = 0u64;
    let mut y = 0u64;
    for (i, (a, b)) in after
        .chunks_exact(4)
        .zip(before.chunks_exact(4))
        .enumerate()
    {
        let weight = (0..3).map(|k| u64::from(a[k].abs_diff(b[k]))).sum::<u64>();
        mass += weight;
        x += weight * u64::from(i as u32 % width);
        y += weight * u64::from(i as u32 / width);
    }
    assert!(mass > 0);
    (x as f32 / mass as f32, y as f32 / mass as f32)
}

// Follow the same two pitches through a change of subject or projection.
// Signed distances are in screen fractions, right and up positive.
fn pitch_separation(
    music: &Music,
    age: f32,
    width: u32,
    height: u32,
    mut draw: impl FnMut(&Music) -> Vec<u8>,
) -> (f32, f32) {
    let mut pose = music.clone();
    pose.journey.special.as_mut().unwrap().age = age;
    let dark = draw(&pose);
    let [bass, treble] = [17, 109].map(|key| {
        let mut chord = pose.clone();
        chord.edge[key - 4..=key + 4].fill(0.81);
        response_center(&dark, &draw(&chord), width)
    });
    (
        (treble.0 - bass.0) / width as f32,
        (bass.1 - treble.1) / height as f32,
    )
}

// Isolate the spectrum from global beat, energy, voice, harmony and camera
// cues. The same loudness at a different frequency should move a *different
// part* of a Special. A full-screen brightness pulse cannot pass this test.
#[test]
#[ignore = "Locations of live and retained notes in the Specials"]
fn equal_energy_special_bands() {
    let (width, height) = (960, 600);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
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
    for kind in special_studies() {
        // The type press has its own, more specific caudal-ray check.
        if kind == Special::Ligature {
            continue;
        }
        let mut music = Music::default();
        music.rhythm.life = 1.;
        music.journey.special = Some(special::Cue {
            // See the two exposed spools before the tape takes flight.
            age: if kind == Special::Splice { 1.9 } else { 10. },
            ..full_special(kind)
        });
        let quiet = draw(&music);
        let mut locate = |band: usize, rows: std::ops::Range<usize>| {
            let mut m = music.clone();
            let keys = band - 4..=band + 4;
            if rows.is_empty() {
                m.edge[keys].fill(0.81);
            } else {
                let end = m.history.len();
                for row in &mut m.history[end - rows.end..end - rows.start] {
                    row[keys.clone()].fill(0.81);
                }
            }
            let image = draw(&m);
            let mut total = 0u64;
            let mut x = 0u64;
            let mut y = 0u64;
            for (i, (a, b)) in image.chunks_exact(4).zip(quiet.chunks_exact(4)).enumerate() {
                if (0..3).any(|k| a[k].abs_diff(b[k]) > 8) {
                    total += 1;
                    x += (i as u32 % width) as u64;
                    y += (i as u32 / width) as u64;
                }
            }
            assert!(total > 200, "{kind:?} band {band} changed {total} pixels");
            let point = (
                x as f32 / (total * width as u64) as f32,
                y as f32 / (total * height as u64) as f32,
            );
            println!("{kind:?} band={band} rows={rows:?} changed={total} center={point:?}");
            point
        };
        match kind {
            Special::Ligature => unreachable!(),
            Special::Augury => {
                // A different register lifts a different span of wire.
                let [low, mid, high] = [17, 63, 109].map(|band| locate(band, 0..0).0);
                assert!(low + 0.12 < mid && mid + 0.12 < high);
                locate(33, 18..79);

                // The same two voices should play opposite wings of the
                // large silhouette after the stave has left the picture.
                assert!(pitch_separation(&music, 19., width, height, &mut draw).0 > 0.29);
            }
            Special::Coronet => {
                // Follow the sounding rim, then a pitch travelling down the skirt.
                let [low, mid, high] = [19, 62, 105].map(|band| locate(band, 0..0).0);
                assert!(low + 0.106 < mid && mid + 0.106 < high);
                locate(86, 22..73);
            }
            Special::Lupine => {
                // The two profiles have the same courses. Low notes at
                // the shoulders and high ones at the ears never swap places.
                let [low, mid, high] = [19, 67, 111].map(|band| locate(band, 0..0).1);
                assert!(low > mid + 0.105 && mid > high + 0.105);
                locate(61, 24..91);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).1 > 0.21);
            }
            Special::Terminus => {
                // The landscape changes in each successive impression,
                // but pitches must still run from left to right.
                let [low, mid, high] = [18, 64, 107].map(|band| locate(band, 0..0).0);
                assert!(low + 0.131 < mid && mid + 0.131 < high);
                locate(38, 21..97);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).0 > 0.29);
            }
            Special::Equilibrium => {
                // The contacts travel in opposite directions. Each column
                // keeps its own pitch after the camera rises above the board.
                let [low, mid, high] = [17, 61, 107].map(|band| locate(band, 0..0).0);
                assert!(low + 0.079 < mid && mid + 0.079 < high);
                locate(53, 19..93);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).0 > 0.19);
            }
            Special::Radiograph => {
                // Follow a note from the cephalofoil through the fin rays.
                // Even when the second exposure is open, higher pitches
                // should still play closer to the tail.
                let [head, body, tail] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(head + 0.13 < body && body + 0.13 < tail);
                locate(57, 19..110);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).1 > 0.16);
            }
            Special::Vitreous => {
                // The two images play in the same coordinates on the glass.
                // A low chord and a high one open different seams, even in flight.
                let [west, center, east] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(west + 0.099 < center && center + 0.099 < east);
                locate(73, 13..119);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).0 > 0.27);
            }
            Special::Sisyphus => {
                // The two glazes face opposite ways but keep a common
                // low-to-high register through the inversion. Echoes ring
                // along the meander and in the radial ornament.
                let [low, mid, high] = [17, 61, 109].map(|k| locate(k, 0..0).0);
                assert!(low + 0.14 < mid && mid + 0.14 < high);
                locate(47, 11..97);
                assert!(pitch_separation(&music, 17., width, height, &mut draw).0 > 0.39);
            }
            Special::Conduit => {
                // Low valves sit at the bottom, high valves at the top.
                // A retained pulse traverses the plumbing from left to right.
                let [low, mid, high] = [17, 61, 109].map(|k| locate(k, 0..0).1);
                assert!(low > mid + 0.19 && mid > high + 0.19);
                let early = locate(48, 14..38);
                let late = locate(48, 103..127);
                assert!(late.0 > early.0 + 0.37);
                assert!(pitch_separation(&music, 19., width, height, &mut draw).1 > 0.49);
            }
            Special::Mortise => {
                // Seen along the diagonal of the joint, the key (+X) leaves
                // to the right and the last member (+Z) leaves to the left.
                let key = locate(13, 0..0);
                let latch = locate(113, 0..0);
                assert!(key.0 > latch.0 + 0.21);
                let below = locate(33, 0..0);
                let above = locate(93, 0..0);
                assert!(below.1 > above.1 + 0.21);
                locate(51, 11..101);
            }
            Special::Spindrift => {
                // The low swells break at the stern and higher ones at the bow.
                // The rain keeps the same register even without any sailcloth.
                let [left, mid, right] = [13, 61, 113].map(|k| locate(k, 0..0).0);
                assert!(left + 0.14 < mid && mid + 0.14 < right);
                locate(47, 19..111);
                assert!(pitch_separation(&music, 22.9, width, height, &mut draw).0 > 0.39);
            }
            Special::Serpentine => {
                // The register opens outwards from the dancer's wrists. Follow
                // a low note into the cloth after the baton has already moved.
                let low = locate(17, 0..0);
                let high = locate(109, 0..0);
                assert!(low.0 + 0.21 < high.0);
                let trailing = locate(17, 21..117);
                assert!(trailing.0 < 0.47);
                locate(97, 21..117);
                assert!(pitch_separation(&music, 18.5, width, height, &mut draw).0 > 0.19);
            }
            Special::Scalata => {
                // The grooves of the print and the ripples share a register.
                // Check each picture alone and the divided sheet at the end.
                let [low, mid, high] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(low + 0.19 < mid && mid + 0.19 < high);
                locate(73, 9..81);
                for age in [3.7, 14.7, 23.9] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.47);
                }
            }
            Special::Cyclide => {
                // The two pigments have separate histories from the lit edge.
                // The horizontal register stays in place even through the pole.
                let [low, mid, high] = [17, 61, 109].map(|k| locate(k, 0..0).0);
                assert!(low + 0.13 < mid && mid + 0.13 < high);
                locate(37, 7..91);
                locate(103, 7..81);
                assert!(pitch_separation(&music, 13., width, height, &mut draw).0 > 0.31);
            }
            Special::Nightfall => {
                // Pitch climbs the zipper and spreads out across the cloth.
                // Even the fully open section must keep its register.
                let [low, mid, high] = [17, 61, 109].map(|k| locate(k, 0..0).1);
                assert!(high + 0.15 < mid && mid + 0.15 < low);
                locate(45, 7..81);
                locate(105, 51..121);
                for age in [1.7, 13.1, 23.9] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).1 > 0.46);
                }
            }
            Special::Maat => {
                // Keep the immediate glints separate from the slower swing
                // and from the old notes returning along the wing feathers.
                let [low, mid, high] = [17, 61, 109].map(|k| locate(k, 0..0).0);
                assert!(low + 0.13 < mid && mid + 0.13 < high);
                locate(29, 5..108);
                locate(106, 5..108);
                for age in [4., 20.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.41);
                }
            }
            Special::Brewster => {
                // Pressure remains localized as the carrier turns, including
                // the earlier notes moving behind the live contact.
                let [low, mid, high] = [17, 61, 109].map(|n| locate(n, 0..0).0);
                assert!(low + 0.119 < mid && mid + 0.119 < high);
                let [left, right] = [23, 103].map(|n| locate(n, 4..127).0);
                assert!(right > left + 0.19);
                for age in [6.5, 19.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.199);
                }
            }
            Special::Repartee => {
                // The low voice and its memory live under the alto.
                let [sax, call, trumpet] = [17, 58, 109].map(|k| locate(k, 0..0).0);
                assert!(sax + 0.16 < call && call + 0.16 < trumpet);
                let [a, b] = [22, 106].map(|k| locate(k, 7..122).0);
                assert!(b > a + 0.29);
                for age in [2.1, 12.3, 22.7] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.29);
                }
            }
            Special::Oculus => {
                // Low notes land in the lower ranks of stone. The notes
                // ascend in the same order after the shutter slides open.
                let [low, mid, high] = [17, 64, 109].map(|band| locate(band, 0..0).1);
                assert!(high + 0.159 < mid && mid + 0.159 < low);
                let [a, b] = [22, 103].map(|k| locate(k, 7..113).1);
                assert!(a > b + 0.231);
                for age in [4.1, 16., 22.5] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).1 > 0.239);
                }
            }
            Special::Shigure => {
                // The canopy carrying a note changes as the two streams
                // cross. The street remembers it as a pool of colour.
                let [l, m, h] = [17, 62, 109].map(|k| locate(k, 0..0).0);
                assert!(l + 0.195 < m && m + 0.195 < h);
                let [a, b] = [24, 99].map(|k| locate(k, 10..101).0);
                assert!(a + 0.32 < b);
                for t in [2.7, 12., 18., 23.1] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.27);
                }
            }
            Special::Chladni => {
                // Low to high across the powder, even when the camera dips
                // below the crest of an airborne wave.
                let [bass, mid, high] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(bass + 0.123 < mid && mid + 0.123 < high);
                let [a, b] = [22, 101].map(|k| locate(k, 9..116).0);
                assert!(a + 0.241 < b);
                for age in [4., 13.1, 19., 23.3] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.271);
                }
            }
            Special::Chronos => {
                // Pitch selects a row of film, even where the hands
                // pass over the edge of the plate.
                let [low, middle, high] = [17, 63, 109].map(|k| locate(k, 0..0).1);
                assert!(middle + 0.187 < low && high + 0.187 < middle);
                let [a, b] = [27, 97].map(|k| locate(k, 11..123).1);
                assert!(a > b + 0.23);
                for t in [2.5, 13., 21.5] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).1 > 0.359);
                }
            }
            Special::Plecotus => {
                // Across the cavern, and along each finger of the wing, a
                // returning note picks out the same range as the live one.
                let [a, b, c] = [17, 64, 109].map(|k| locate(k, 0..0).0);
                assert!(a + 0.24 < b && b + 0.24 < c);
                let [low, high] = [23, 100].map(|k| locate(k, 8..111).0);
                assert!(high > low + 0.425);
                for t in [2., 15., 23.5] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.387);
                }
            }
            Special::Dodecaplex => {
                // On the necklace, ascending pitches go round the clock.
                // The resonance stays with the same ring after the attack.
                let [a, b, c, d] = [16, 48, 79, 111].map(|k| locate(k, 0..0));
                assert!(a.0 > 0.55 && b.0 > 0.55 && c.0 < 0.45 && d.0 < 0.45);
                assert!(a.1 < 0.41 && b.1 > 0.59 && c.1 > 0.59 && d.1 < 0.41);
                for (k, point) in [(16, a), (48, b), (79, c), (111, d)] {
                    let held = locate(k, 8..123);
                    assert!((held.0 - point.0).hypot(held.1 - point.1) < 0.147);
                }
            }
            Special::Knossos => {
                // Pitch runs from the brush of the tail to the tips of the
                // horns. The painted border keeps the same order mid-vault.
                let [low, mid, high] = [17, 64, 109].map(|k| locate(k, 0..0).0);
                assert!(low + 0.17 < mid && mid + 0.17 < high);
                let [a, b] = [23, 100].map(|k| locate(k, 7..114).0);
                assert!(b > a + 0.331);
                for t in [2.5, 13., 19., 23.17] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.333);
                }
            }
            Special::Meridian => {
                // The puzzle receives notes in horizontal strips. Its southern
                // coast keeps the bass even after the plates bow out into a globe.
                let [south, mid, north] = [17, 64, 109].map(|k| locate(k, 0..0).1);
                assert!(south > mid + 0.17 && mid > north + 0.17);
                let a = locate(22, 11..117).1;
                let b = locate(96, 11..117).1;
                assert!(a > b + 0.31);
                for age in [2., 15., 20., 23.59] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).1 > 0.397);
                }
            }
            Special::Lale => {
                // Each group changes the shape of its own bloom. Both the
                // floating drops and the transferred print keep their pitch order.
                let [rose, tulip, pinks, spike] = [15, 46, 82, 111].map(|k| locate(k, 0..0).0);
                assert!(rose + 0.087 < tulip && tulip + 0.087 < pinks && pinks + 0.087 < spike);
                assert!(locate(109, 9..101).0 > locate(17, 9..101).0 + 0.367);
                for age in [3.0, 15.13, 20., 23.71] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.381);
                }
            }
            Special::Longwu => {
                // During the climb, the first bass notes reach the raised
                // head and the highest notes reach the lower loops of silk.
                let [head, tail] = [15, 111].map(|band| locate(band, 0..0));
                assert!(tail.1 > head.1 + 0.087);
                let [a, b] = [17, 108].map(|band| locate(band, 9..107));
                assert!(b.1 > a.1 + 0.087);
                for age in [13., 16., 18.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).1 < -0.121);
                }
            }
            Special::Isobar => {
                // The storm stays centred. Measure the distance from the
                // eye to the ring that picked up the note.
                let mut radius = |age: f32, held: bool| {
                    let mut pose = music.clone();
                    pose.journey.special.as_mut().unwrap().age = age;
                    let dark = draw(&pose);
                    let range = [17, 63, 109].map(|key| {
                        let mut note = pose.clone();
                        let keys = key - 4..=key + 4;
                        if held {
                            let end = note.history.len();
                            for row in &mut note.history[end - 101..end - 11] {
                                row[keys.clone()].fill(0.81);
                            }
                        } else {
                            note.edge[keys].fill(0.81);
                        }
                        let lit = draw(&note);
                        let mut total = 0;
                        let mut sum = 0.;
                        for (i, (a, b)) in lit.chunks_exact(4).zip(dark.chunks_exact(4)).enumerate()
                        {
                            if (0..3).any(|k| a[k].abs_diff(b[k]) > 8) {
                                let x = (i as u32 % width) as f32 - 0.5 * width as f32;
                                let y = (i as u32 / width) as f32 - 0.5 * height as f32;
                                sum += x.hypot(y);
                                total += 1;
                            }
                        }
                        assert!(
                            total > 200,
                            "{kind:?} at {age}s band {key} held={held} changed {total} pixels"
                        );
                        sum / (total * height) as f32
                    });
                    println!("Isobar at {age}s held={held} radii={range:?}");
                    assert!(range[0] + 0.073 < range[1] && range[1] + 0.073 < range[2]);
                };
                for age in [3., 12., 22.] {
                    radius(age, false);
                    radius(age, true);
                }
            }
            Special::Frustule => {
                // Once the colony assembles, the curled tail, thorax and
                // eyes respond to successive notes along its length.
                let [tail, back, face] = [16, 61, 109].map(|k| locate(k, 0..0).0);
                assert!(tail + 0.131 < back && back + 0.131 < face);
                let [a, b] = [19, 107].map(|k| locate(k, 9..103).0);
                assert!(a + 0.271 < b);
                for t in [14., 17.71, 22.] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.319);
                }
            }
            Special::Schlieren => {
                // The pressure pulses are ordered by pitch, from bottom
                // to top, even when the two wakes overlap.
                let [a, b, c] = [17, 62, 109].map(|k| locate(k, 0..0).1);
                assert!(a > b + 0.131 && b > c + 0.131);
                let [lo, hi] = [19, 108].map(|k| locate(k, 9..101).1);
                assert!(lo > hi + 0.359);
                for t in [2., 7., 15., 19., 22.7] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).1 > 0.351);
                }
            }
            Special::Caracole => {
                // The files of the chessboard and the midway lights play
                // the same ascending scale, even after the floor opens.
                let [lo, mid, hi] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(mid > lo + 0.12 && hi > mid + 0.12);
                let l = locate(14, 9..103);
                let h = locate(110, 9..103);
                assert!(h.0 > l.0 + 0.27);
                for t in [4., 13., 22.5] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.241);
                }
            }
            Special::Marquetry => {
                // Every file of the inlay and each wing of the last
                // butterfly keeps its place in the stereo spectrum.
                let [a, b, c] = [17, 63, 109].map(|k| locate(k, 0..0).0);
                assert!(b > a + 0.151 && c > b + 0.151);
                let old = locate(31, 19..111);
                let top = locate(91, 19..111);
                assert!(top.0 > old.0 + 0.219);
                for t in [2.5, 14.9, 20.4, 24.] {
                    assert!(pitch_separation(&music, t, width, height, &mut draw).0 > 0.29);
                }
            }
            Special::Tangram => {
                // In the seated cat the head and ears really are distinct
                // registers, even when the only light is a sustaining chord.
                for rows in [0..0, 13..95] {
                    let [hip, head, tail, left, right] =
                        [26, 62, 81, 100, 119].map(|k| locate(k, rows.clone()));
                    assert!(hip.1 > head.1 + 0.25 && tail.0 > head.0 + 0.19);
                    assert!(left.0 + 0.067 < right.0 && left.1 < head.1 && right.1 < head.1);
                }
            }
            Special::Arcology => {
                // The sky closes overhead. Low and high streets face each
                // other across the city. The mids run beneath the camera.
                for rows in [0..0, 11..98] {
                    let [bass, mid, high] = [21, 63, 106].map(|k| locate(k, rows.clone()));
                    assert!(bass.0 + 0.091 < mid.0 && mid.0 + 0.091 < high.0);
                    assert!(mid.1 > bass.1 + 0.131 && mid.1 > high.1 + 0.131);
                }
            }
            Special::Confocal => {
                // At the broadside view a deep note crosses the upper
                // reflectors, while a treble note takes the lower return.
                for rows in [0..0, 7..79] {
                    let [low, mid, high] = [23, 62, 103].map(|k| locate(k, rows.clone()));
                    assert!(low.1 + 0.091 < mid.1 && mid.1 + 0.091 < high.1);
                    assert!(mid.0 + 0.113 < low.0 && mid.0 + 0.113 < high.0);
                }
                // Starting a pulse at either focus must light that side first,
                // then the opposite pickup after the reflected flight.
                for side in [-1., 1.] {
                    let [out, back] = [0.047, 1.161].map(|age| {
                        let mut strike = music.clone();
                        let m = &mut strike.journey.movement;
                        m.marks[2][0] = age;
                        m.marks[3][0] = 1.;
                        m.side[1][0] = side;
                        let mut halves = [0u64; 2];
                        for (i, (a, b)) in draw(&strike)
                            .chunks_exact(4)
                            .zip(quiet.chunks_exact(4))
                            .enumerate()
                        {
                            let right = (i as u32 % width >= width / 2) as usize;
                            halves[right] +=
                                (0..3).map(|i| a[i].abs_diff(b[i]) as u64).sum::<u64>();
                        }
                        halves
                    });
                    let from = (side > 0.) as usize;
                    println!("Confocal from {side} launch={out:?} return={back:?}");
                    assert!(out[from] > 2 * out[1 - from] && back[1 - from] > 2 * back[from]);
                }
            }
            Special::Glissade => {
                // As the camera rises the under-ice lights still read in
                // pitch order, even without the latest live row.
                for rows in [0..0, 8..102] {
                    let [left, middle, right] = [21, 62, 106].map(|k| locate(k, rows.clone()).0);
                    assert!(left + 0.171 < middle && middle + 0.171 < right);
                }
                for age in [3., 14., 21.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.41);
                }
            }
            Special::Klein => {
                // As the grid folds, keep both the first flash and the colony
                // spawned by a held note in the corresponding part of the sheet.
                for rows in [0..0, 8..102] {
                    let [l, m, r] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(l + 0.183 < m && m + 0.183 < r);
                }
                for age in [3., 15.5, 19., 23.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.35);
                }
            }
            Special::Matryoshka => {
                // Isolate pitched strokes across each apron and the curtain
                // visible between the two halves of an opening doll.
                for rows in [0..0, 12..109] {
                    let [bass, mid, hat] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(bass + 0.16 < mid && mid + 0.16 < hat);
                }
                for age in [1.7, 5.6, 12., 18., 23.7] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.31);
                }
            }
            Special::Leonis => {
                // The analyser runs from left to right along the burners.
                // Check the same registers after the pipe has closed into a ring.
                for rows in [0..0, 7..111] {
                    let [bass, mid, hat] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(bass + 0.151 < mid && mid + 0.151 < hat);
                }
                for age in [2.9, 6., 16., 22.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.211);
                }
            }
            Special::Arachne => {
                // Hold the incoming notes in the silk. The spider answers
                // from the hub, with the high strings still on its right.
                for rows in [0..0, 9..97] {
                    let [low, mid, high] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(low + 0.137 < mid && mid + 0.137 < high);
                }
                for age in [6.3, 15.3, 19., 23.9] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.215);
                }
            }
            Special::Miura => {
                // The two horizontal sheets are played low to high, with
                // the outermost cells holding the longest trace of each note.
                for rows in [0..0, 11..93] {
                    let [low, center, high] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(low + 0.139 < center && center + 0.139 < high);
                }
                for age in [3.6, 7.5, 14.8, 18., 23.] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.251);
                }
            }
            Special::Kineograph => {
                // Isolate the bass end of the ruled paper, the centre and
                // the treble margin. Check again below the ink line.
                for rows in [0..0, 7..81] {
                    let [a, b, c] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(a + 0.163 < b && b + 0.163 < c);
                }
                for time in [1., 4.9, 11., 16.3, 19., 23.9] {
                    assert!(pitch_separation(&music, time, width, height, &mut draw).0 > 0.367);
                }
            }
            Special::Faro => {
                // Check the cut, interleaving, bridge, and the house. A
                // delayed note must still light a distinct band of the pack.
                for rows in [0..0, 11..97] {
                    let [a, b, c] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(a + 0.143 < b && b + 0.143 < c);
                }
                for age in [3., 6.3, 13.7, 18.1, 23.9] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.287);
                }
            }
            Special::Anura => {
                // First the tail, then the open arms and the two landings.
                for rows in [0..0, 7..103] {
                    let [lo, mid, hi] = [17, 63, 109].map(|k| locate(k, rows.clone()).0);
                    assert!(lo + 0.127 < mid && mid + 0.127 < hi);
                }
                for age in [2.7, 7., 14., 19.5, 24.1] {
                    assert!(pitch_separation(&music, age, width, height, &mut draw).0 > 0.197);
                }
            }
            Special::Sounding => {
                // Neighboring surf originates from adjacent frequency bands.
                let [low, mid, high] = [18, 63, 109].map(|band| locate(band, 0..0).0);
                assert!(low + 0.13 < mid && mid + 0.13 < high);
                locate(63, 29..83);

                // A kick must not move the flukes by a whole stroke
                // on its first hop. Leave the live surf out of this
                // comparison by keeping every frequency band silent.
                let [onset, stroke] = [0.005, 0.15].map(|age| {
                    let mut hit = music.clone();
                    hit.rhythm.kick = 1.;
                    hit.journey.movement.marks[0][0] = age;
                    hit.journey.movement.marks[1][0] = 1.;
                    draw(&hit)
                        .chunks_exact(4)
                        .zip(quiet.chunks_exact(4))
                        .filter(|(a, b)| (0..3).any(|k| a[k].abs_diff(b[k]) > 16))
                        .count()
                });
                println!("Sounding first hop {onset}, full stroke {stroke}");
                assert!(stroke > 1000 && onset * 2 < stroke);
            }
            Special::Tether => {
                // Each end of the aurora is played by its own register.
                let [low, mid, high] = [17, 62, 109].map(|band| locate(band, 0..0).0);
                assert!(low + 0.061 < mid && mid + 0.061 < high);
                let bass = locate(24, 24..89);
                let treble = locate(103, 24..89);
                assert!(bass.0 + 0.21 < treble.0);
            }
            Special::Khipu => {
                // Four neighboring bands make one cord. Suspended notes
                // should descend away from the newest impression.
                let [low, mid, high] = [18, 63, 108].map(|band| locate(band, 0..0).0);
                assert!(low + 0.091 < mid && mid + 0.091 < high);
                let early = locate(63, 19..58);
                let late = locate(63, 144..193);
                assert!(early.1 + 0.11 < late.1);
            }
            Special::Dubplate => {
                // A new note can strike the innermost and outermost
                // grooves. Its impression must then move around the disc.
                locate(13, 0..0);
                locate(113, 0..0);
                // Over equal fractions of a turn, a groove at the
                // rim describes a longer chord than one near the label.
                let [inner, outer] = [13, 113].map(|band| {
                    let a = locate(band, 13..51);
                    let b = locate(band, 77..119);
                    (a.0 - b.0).hypot(a.1 - b.1)
                });
                assert!(inner > 0.091 && outer > inner + 0.111);
            }
            Special::Whorl => {
                // A new impression travels up the music scale
                // from left to right. The bass stays left as
                // its wave advances from the center to the rim.
                let low = locate(18, 0..0);
                let mid = locate(63, 0..0);
                let high = locate(109, 0..0);
                assert!(low.0 + 0.063 < mid.0 && mid.0 + 0.063 < high.0);
                let early = locate(18, 18..57);
                let late = locate(18, 143..197);
                assert!(late.0 + 0.041 < early.0);

                // When the print becomes an island the water should
                // move across the terraces toward the louder channel.
                let mut island = music.clone();
                island.journey.special.as_mut().unwrap().age = 19.;
                let neutral = draw(&island);
                let [left, right] = [-0.73, 0.73].map(|pan| {
                    island.rhythm.pan = pan;
                    response_center(&neutral, &draw(&island), width).0 / width as f32
                });
                println!("Whorl streams {left:.3} / {right:.3}");
                assert!(left + 0.091 < right);
            }
            Special::Collider => {
                // Two banks of 64 channels. The bass illuminates
                // crystals to the left and the treble to the right.
                let low = locate(13, 0..0);
                let high = locate(77, 0..0);
                assert!(low.0 + 0.111 < high.0);
                locate(71, 13..49);
            }
            Special::Formant => {
                let [low, mid, high] = [15, 63, 113].map(|band| locate(band, 0..0).0);
                assert!(low + 0.127 < mid && mid + 0.127 < high);
                locate(63, 31..63);

                // The jaw follows a vowel. Percussion gets its own
                // impression outside the articulation.
                let mut voiced = music.clone();
                voiced.voice.presence = 1.;
                voiced.voice.opening = 1.;
                let mut kick = music.clone();
                kick.rhythm.kick = 1.;
                let area = |x: &[u8]| {
                    let mut n = 0;
                    for v in 0..height {
                        for u in width * 3 / 8..width * 5 / 8 {
                            let i = ((v * width + u) * 4) as usize;
                            if x[i..i + 3].iter().all(|&b| b < 53) {
                                n += 1;
                            }
                        }
                    }
                    n
                };
                let gap = [area(&quiet), area(&draw(&voiced)), area(&draw(&kick))];
                println!("Formant opening, quiet / vowel / kick {gap:?}");
                assert!(gap[1] > gap[0] + 2_000 && gap[1] > gap[2] + 2_000);
            }
            Special::Enfilade => {
                // The bass opens doors on the left, treble on the right.
                // The sound travels past more than one jamb.
                let [low, high] = [17, 109].map(|band| locate(band, 0..0).0);
                assert!(low + 0.111 < high);
                locate(39, 13..51);
            }
            Special::Ochre => {
                // Incisions on the animal run from rump to shoulder.
                // An attack catches the hair closest to the ridge first.
                let [low, mid, high] = [15, 63, 113].map(|band| locate(band, 0..0).0);
                assert!(low + 0.071 < mid && mid + 0.071 < high);
                let [near, far] = [9..21, 67..82].map(|rows| locate(61, rows).1);
                assert!(far > near + 0.103);
            }
            Special::Funambule => {
                // Low and high notes pluck opposite ends of the comb.
                let [low, mid, high] = [15, 63, 113].map(|band| locate(band, 0..0).0);
                assert!(mid > low + 0.093 && high > mid + 0.093);
                locate(63, 13..46);
                // Once we are looking down the wire the balance pole
                // takes over. Isolate a blow at one end of the pole.
                let mut front = music.clone();
                front.journey.special.as_mut().unwrap().age = 22.;
                let center = draw(&front);
                let [lo, hi] = [15, 113].map(|band| {
                    let mut m = front.clone();
                    m.detail[band - 3..=band + 3].fill(255 << 16);
                    response_center(&center, &draw(&m), width).0
                });
                println!("Funambule weights {lo:.2} / {hi:.2}");
                assert!(lo + 0.211 * (width as f32) < hi);
            }
            Special::Glycerin => {
                // Listen across the slide. A sustained note travels
                // down through the oil while its band stays in place.
                let [low, mid, high] = [16, 62, 110].map(|band| locate(band, 0..0).0);
                assert!(mid > low + 0.183 && high > mid + 0.183);
                let [first, later] = [15..35, 71..95].map(|rows| locate(62, rows).1);
                assert!(later > first + 0.25);

                // Send a single pressure front from each side of
                // the projector, independent of the recorded spectra.
                let [bass, treble] = [0, 2].map(|drum| {
                    [-1., 1.].map(|side| {
                        let mut m = music.clone();
                        let movement = &mut m.journey.movement;
                        movement.marks[2 * drum][0] = 0.079;
                        movement.marks[2 * drum + 1][0] = 1.;
                        movement.side[drum][0] = side;
                        response_center(&quiet, &draw(&m), width)
                    })
                });
                println!("Glycerin kick {bass:?} cymbal {treble:?}");
                for [left, right] in [bass, treble] {
                    assert!(right.0 > left.0 + 0.311 * width as f32);
                }
                for i in 0..2 {
                    assert!(bass[i].1 > treble[i].1 + 0.211 * height as f32);
                }
            }
            Special::Pavo => {
                // The rose uses the same 128 strips as the opened train.
                let [red, blue, gold] = [26, 63, 101].map(|band| locate(band, 0..0).0);
                assert!(blue > red + 0.119 && gold > blue + 0.119);
                locate(87, 14..50);
                // Move a single note across the hinged crest.
                let mut fan = music.clone();
                fan.journey.special.as_mut().unwrap().age = 21.;
                let closed = draw(&fan);
                let [a, b] = [0, 11].map(|key| {
                    let mut note = fan.clone();
                    note.harmony.chroma[key] = 1.;
                    response_center(&closed, &draw(&note), width)
                });
                println!("Pavo crest {a:?} {b:?}");
                assert!(a.0 > b.0 + 0.031 * width as f32);
            }
            Special::Silicon => {
                // Reverse the interleaving of the address bits to illuminate columns.
                let [low, mid, high] = [14, 63, 112].map(|band| locate(band, 0..0).0);
                assert!(mid > low + 0.117 && high > mid + 0.117);
                locate(63, 21..49);
                // Travel one beat, through six stages, from the root
                // to the islands. All four quarters should light together.
                let change = [0.5, 1.].map(|beat| {
                    let mut sample = music.clone();
                    sample.journey.movement.wheel[0] = beat;
                    let now = draw(&sample);
                    let mut bright = [0usize; 4];
                    for (i, (a, b)) in quiet.chunks_exact(4).zip(now.chunks_exact(4)).enumerate() {
                        if b[1] > a[1].saturating_add(51) {
                            let x = i as u32 % width;
                            let y = i as u32 / width;
                            bright[(x >= width / 2) as usize + 2 * (y >= height / 2) as usize] += 1;
                        }
                    }
                    bright
                });
                println!("{kind:?} at the forks and at the sinks {change:?}");
                for q in 0..4 {
                    assert!(change[1][q] > change[0][q]);
                }
            }
            Special::Pursuit => {
                // The silver mirror starts under the tail. Read toward the nose.
                let [bass, alto, air] = [15, 63, 112].map(|band| locate(band, 0..0).0);
                assert!(alto > bass + 0.107 && air > alto + 0.107);
                locate(71, 21..59);
            }
            Special::Ricochet => {
                // The three inlet valves and the beads they dropped.
                let [low, mid, high] = [14, 62, 111].map(|band| locate(band, 0..0).0);
                assert!(mid > low + 0.119 && high > mid + 0.119);
                let [early, late] = [8..25, 66..85].map(|rows| locate(62, rows).1);
                assert!(late > early + 0.119);
            }
            Special::Klecks => {
                let [base, waist, crown] = [16, 65, 110].map(|band| locate(band, 0..0).1);
                assert!(base > waist + 0.131 && waist > crown + 0.131);
                locate(66, 29..71);

                // Each half receives the same ink, but the pressure
                // of a note depends on its position in the stereo field.
                let [left, right] = [0, 255].map(|pan| {
                    let mut m = music.clone();
                    m.edge[28..=98].fill(0.67);
                    m.detail[28..=98].fill(pan);
                    response_center(&quiet, &draw(&m), width).0 / width as f32
                });
                println!("Klecks pressure left {left:.3} right {right:.3}");
                assert!(left < 0.47 && right > 0.53);

                let strokes = [0, 1, 2].map(|lane| {
                    let mut m = music.clone();
                    let movement = &mut m.journey.movement;
                    movement.marks[lane * 2][0] = 0.137;
                    movement.marks[lane * 2 + 1][0] = 1.;
                    let (_, y) = response_center(&quiet, &draw(&m), width);
                    y / height as f32
                });
                println!("Klecks percussion {strokes:?}");
                assert!(strokes[0] > strokes[1] + 0.063 && strokes[1] > strokes[2] + 0.063);
            }
            Special::Simulcast => {
                // Play the left bank, center pair, and right bank.
                let [bass, mid, air] = [14, 63, 113].map(|band| locate(band, 0..0).0);
                assert!(bass + 0.15 < mid && mid + 0.15 < air);
                locate(63, 9..63);

                // The two beams on the opening tube share the same
                // trigger and the same scale but carry separate channels.
                let mut intro = music.clone();
                intro.journey.special.as_mut().unwrap().age = 2.73;
                let flat = draw(&intro);
                let [upper, lower] = [0, 1].map(|side| {
                    let mut m = intro.clone();
                    for (j, point) in m.waveform.iter_mut().enumerate() {
                        point[side] = 0.53 * (j as f32 * 0.073).sin();
                    }
                    response_center(&flat, &draw(&m), width).1 / height as f32
                });
                println!("Simulcast traces {upper:.3} / {lower:.3}");
                assert!(lower > upper + 0.097);
            }
            Special::Pascal => {
                let [low, mid, high] = [13, 63, 114].map(|band| locate(band, 0..0).0);
                assert!(mid > low + 0.21 && high > mid + 0.21);
                locate(63, 19..52);
                // Exchange the speakers at a single instant. A single
                // triangle should grow on the other side of the seam.
                let [left, right] = [0, 255].map(|pan| {
                    let mut m = music.clone();
                    let i = m.retained.len() - 57;
                    m.retained[i][63] = pan | (255 << 16);
                    response_center(&quiet, &draw(&m), width).1 / height as f32
                });
                println!("Pascal attack left {left:.3} right {right:.3}");
                assert!(right > left + 0.19);

                // Pitch lights the diamond on both birds. Read the
                // top one by itself so the two do not average out.
                let half = quiet.len() / 2;
                let [(x, y), (u, v)] = [3, 9].map(|key| {
                    let mut m = music.clone();
                    m.harmony.chroma[key] = 1.;
                    response_center(&quiet[..half], &draw(&m)[..half], width)
                });
                println!("Pascal inlay ({x:.1},{y:.1}) ({u:.1},{v:.1})");
                assert!((x - u).hypot(y - v) > 0.091 * height as f32);
            }
            Special::Feedback => {
                // Probe halfway between courses so the strings'
                // independent standing waves do not move the centers
                // of the fret lights.
                let [nut, middle, bridge] = [21, 63, 106].map(|band| locate(band, 0..0).0);
                assert!(nut > middle + 0.077 && middle > bridge + 0.077);
                locate(63, 19..57);

                // A string can cross any of the others. Compare the
                // whole moving trace, including both sides of a loop.
                let mut traces: Vec<std::collections::HashSet<usize>> = Vec::new();
                for band in [11, 32, 53, 74, 95, 116] {
                    let mut m = music.clone();
                    m.detail[band - 1..=band + 1].fill(255 << 16);
                    let trace: std::collections::HashSet<_> = quiet
                        .chunks_exact(4)
                        .zip(draw(&m).chunks_exact(4))
                        .enumerate()
                        .filter(|(_, (a, b))| (0..3).any(|c| a[c].abs_diff(b[c]) > 16))
                        .map(|(i, _)| i)
                        .collect();
                    println!("Feedback string {band} moves {} pixels", trace.len());
                    assert!(trace.len() > 800);
                    for earlier in &traces {
                        let both = trace.intersection(earlier).count();
                        assert!(both * 2 < trace.len().min(earlier.len()));
                    }
                    traces.push(trace);
                }
            }
            Special::Regolith => {
                let [low, middle, high] = [15, 66, 110].map(|band| locate(band, 0..0).1);
                assert!(low > middle + 0.09 && middle > high + 0.09);
                locate(66, 18..58);

                // Strike the intact shell, then light the core behind
                // it. The drum kit should stay in stereo, and the twelve
                // tongues of the central fire should keep their pitches.
                let mut body = music.clone();
                body.journey.special.as_mut().unwrap().age = 7.;
                let still = draw(&body);
                let mut hit = |lane: usize, pan| {
                    let mut m = body.clone();
                    let movement = &mut m.journey.movement;
                    movement.marks[2 * lane][0] = 0.11;
                    movement.marks[2 * lane + 1][0] = 1.;
                    movement.side[lane][0] = pan;
                    response_center(&still, &draw(&m), width)
                };
                let (left, low) = hit(0, -1.);
                let (right, high) = hit(2, 1.);
                let (kick, _) = hit(0, 1.);
                println!("Regolith kick {left:.1}/{kick:.1}, cymbal {right:.1} heights {low:.1}/{high:.1}");
                assert!(left + 0.13 * (width as f32) < kick);
                assert!(low > high + 0.19 * height as f32);

                body.journey.special.as_mut().unwrap().age = 15.;
                let neutral = draw(&body);
                let [(x, y), (u, v)] = [0, 6].map(|key| {
                    let mut note = body.clone();
                    note.harmony.chroma[key] = 1.;
                    response_center(&neutral, &draw(&note), width)
                });
                println!("Regolith core ({x:.1},{y:.1}) ({u:.1},{v:.1})");
                assert!((x - u).hypot(y - v) > 0.13 * height as f32);
            }
            Special::Dendrite => {
                let [jaw, nose, brow] = [12, 68, 115].map(|band| locate(band, 0..0).1);
                assert!(jaw > nose + 0.19 && nose > brow + 0.19);
                locate(68, 19..61);
                let [left, right] = [0, 255].map(|pan| {
                    let mut m = music.clone();
                    let end = m.retained.len();
                    for j in end - 75..end - 41 {
                        m.history[j][57..74].fill(0.81);
                        m.retained[j][57..74].fill(pan);
                    }
                    response_center(&quiet, &draw(&m), width).0 / width as f32
                });
                println!("Dendrite branches {left:.3}, {right:.3}");
                assert!(left + 0.27 < right);

                // When the two profiles join, C and F sharp pull on
                // opposite sides of the iris as the whole eye turns.
                let mut eye = music.clone();
                eye.journey.special.as_mut().unwrap().age = 18.7;
                let neutral = draw(&eye);
                let [(x, y), (u, v)] = [0, 6].map(|key| {
                    let mut note = eye.clone();
                    note.harmony.chroma[key] = 1.;
                    response_center(&neutral, &draw(&note), width)
                });
                println!("Dendrite iris ({x:.1},{y:.1}) ({u:.1},{v:.1})");
                assert!((x - u).hypot(y - v) > 0.21 * height as f32);
            }
            Special::Kiln => {
                let [foot, shoulder, lip] = [15, 68, 112].map(|band| locate(band, 0..0).1);
                assert!(foot > shoulder + 0.17 && shoulder > lip + 0.17);
                locate(68, 11..67);

                // Each pitch class opens a separate petal in the dish
                // after the last collar has returned to the wheel.
                let mut plate = music.clone();
                plate.journey.special.as_mut().unwrap().age = 24.;
                let still = draw(&plate);
                let mut petals = [(0., 0.); 12];
                for (i, petal) in petals.iter_mut().enumerate() {
                    let mut note = plate.clone();
                    note.harmony.chroma[i] = 1.;
                    let (x, y) = response_center(&still, &draw(&note), width);
                    let p = (x - 0.5 * width as f32, y - 0.5 * height as f32);
                    println!("Kiln key {i} petal {p:?}");
                    assert!((16.0..59.0).contains(&p.0.hypot(p.1)));
                    *petal = p;
                }
                // The wheel is free to rotate. Check the angular step,
                // including B back to C, without assuming a starting angle.
                for (i, (x, y)) in petals.into_iter().enumerate() {
                    let (u, v) = petals[(i + 1) % 12];
                    let step = (y * u - x * v).atan2(x * u + y * v).to_degrees();
                    assert!((19.0..41.0).contains(&step), "Kiln step {i} was {step}°");
                }
            }
            Special::Remanence => {
                let [low, mid, high] = [13, 63, 113].map(|band| locate(band, 0..0).1);
                assert!(low > mid + 0.21 && mid > high + 0.21);
                locate(63, 32..63);
                // The charge travels through the filings. A past note
                // should retain its speaker even when centered again.
                let [left, right] = [0, 255].map(|pan| {
                    let mut m = music.clone();
                    let end = m.retained.len();
                    for j in end - 81..end - 48 {
                        m.history[j][50..76].fill(0.67);
                        m.retained[j][50..76].fill(pan);
                    }
                    response_center(&quiet, &draw(&m), width).0 / width as f32
                });
                println!("Remanence trail {left:.3}, {right:.3}");
                assert!(right - left > 0.27);
            }
            Special::Nightline => {
                let [south, center, north] = [5, 47, 90].map(|band| locate(band, 0..0).1);
                assert!(south > center + 0.12 && center > north + 0.12);
                locate(47, 19..56);

                // While the spiral is still flat, the same note travels
                // east or west according to its pan when it departed.
                let mut city = music.clone();
                city.journey.special.as_mut().unwrap().age = 4.;
                let unlit = draw(&city);
                let [west, east] = [0, 255].map(|pan| {
                    let mut m = city.clone();
                    let end = m.retained.len();
                    for j in end - 64..end - 35 {
                        m.history[j][42..52].fill(0.73);
                        m.retained[j][42..52].fill(pan | (127 << 16));
                    }
                    response_center(&unlit, &draw(&m), width).0 / width as f32
                });
                println!("Nightline stations west {west:.3} east {east:.3}");
                assert!(west + 0.16 < east);
            }
            Special::Intaglio => {
                let [jaw, cheek, crown] = [13, 63, 113].map(|band| locate(band, 0..0).1);
                assert!(jaw > cheek + 0.14 && cheek > crown + 0.14);
                locate(63, 23..55);

                // A vowel should open the mouth. With the same camera
                // and voice, a chromatic scale should trace the whole rim.
                let mut held = music.clone();
                held.journey.special.as_mut().unwrap().age = 5.;
                let shut = draw(&held);
                let mut vowel = held.clone();
                vowel.voice.presence = 1.;
                vowel.voice.opening = 1.;
                let lips = response_center(&shut, &draw(&vowel), width).1 / height as f32;
                assert!((0.65..0.76).contains(&lips), "Intaglio lips at {lips}");
                for key in 0..12 {
                    let mut note = held.clone();
                    note.harmony.chroma[key] = 1.;
                    let (x, y) = response_center(&shut, &draw(&note), width);
                    let a = std::f32::consts::TAU * key as f32 / 12.;
                    let dx = x - width as f32 / 2.;
                    let dy = height as f32 / 2. - y;
                    let along = dx * a.cos() + dy * a.sin();
                    let across = dy * a.cos() - dx * a.sin();
                    assert!(
                        along > 0.31 * height as f32 && across.abs() < 0.24 * along,
                        "Intaglio pitch {key} lit ({x}, {y})"
                    );
                }
            }
            Special::Echo => {
                // The live line plays from E through O. Its two closest
                // reflections should respond even after the note ends.
                let [e, c, h, o] = [16, 48, 80, 112].map(|band| locate(band, 0..0).0);
                assert!(c > e + 0.14 && h > c + 0.14 && o > h + 0.14);
                let above = locate(48, 23..45).1;
                let below = locate(48, 48..68).1;
                assert!(above < 0.41 && below > 0.59);

                let [left, right] = [0, 255].map(|pan| {
                    let mut m = music.clone();
                    let end = m.retained.len();
                    for row in &mut m.retained[end - 71..end - 25] {
                        row[27..=101].fill(pan | (147 << 16));
                    }
                    response_center(&quiet, &draw(&m), width).1 / height as f32
                });
                println!("Echo stereo heights {left:.3}, {right:.3}");
                assert!(left + 0.14 < right);
            }
            Special::Splice => {
                let [bass, mid, treble] = [9, 63, 117].map(|band| locate(band, 0..0).1);
                assert!(bass > mid + 0.019 && mid > treble + 0.029);
                locate(63, 23..52);
            }
            Special::Cradle => {
                let [low, middle, high] = [13, 63, 114].map(|band| locate(band, 0..0).1);
                assert!(low > middle + 0.061 && middle > high + 0.061);
                locate(63, 22..53);
            }
            Special::Perpetuum => {
                let [start, turn, end] = [12, 62, 111].map(|band| locate(band, 0..0));
                assert!(turn.1 > start.1 + 0.11 && end.0 > turn.0 + 0.12);
                locate(62, 17..54);
            }
            Special::Lamella => {
                let [bottom, equator, top] = [15, 63, 109].map(|band| locate(band, 0..0).1);
                assert!(bottom > equator + 0.1 && equator > top + 0.1);
                locate(63, 17..52);
            }
            Special::Overdrive => {
                let [chassis, lamps, neon] = [12, 57, 112].map(|band| locate(band, 0..0).1);
                assert!(chassis > lamps + 0.05 && lamps > neon + 0.05);
                locate(57, 28..61);
            }
            Special::Cinnabar => {
                let [base, centre, leaves] = [16, 65, 108].map(|band| locate(band, 0..0).1);
                assert!(base > centre + 0.075 && centre > leaves + 0.075);
                locate(65, 23..55);
            }
            Special::Syzygy => {
                let [base, lips, brow] = [14, 61, 110].map(|band| locate(band, 0..0).1);
                assert!(base > lips + 0.14 && lips > brow + 0.14);
                locate(61, 16..34);
            }
            Special::Ziggurat => {
                let [keel, stairs, crown] = [16, 63, 109].map(|band| locate(band, 0..0).1);
                assert!(keel > stairs + 0.07 && stairs > crown + 0.07);
                locate(63, 12..29);
            }
        }
        assert!(
            quiet == draw(&music),
            "{kind:?} retained the previous note after a seek"
        );
        if kind == Special::Splice {
            let [left, right] = [0, 255].map(|pan| {
                let mut m = music.clone();
                m.edge[38..=78].fill(0.57);
                m.detail[38..=78].fill(pan);
                // Restrict the check to the two spools. A deflection
                // of the meter or a lit key below cannot satisfy it.
                let end = (width * height * 2) as usize;
                response_center(&quiet[..end], &draw(&m)[..end], width).0 / width as f32
            });
            println!("Splice reel centers {left:.3}, {right:.3}");
            assert!(left < 0.41 && right > 0.59);

            // With no signal at the live edge, a stored note must travel
            // along the fully exposed tape from supply to take-up.

            let mut lifted = music.clone();
            lifted.journey.special.as_mut().unwrap().age = 11.;
            let start = draw(&lifted);
            let [early, late] = [29, 88].map(|age| {
                let mut m = lifted.clone();
                let last = m.history.len() - age;
                for row in &mut m.history[last - 12..last] {
                    row[32..=95].fill(0.65);
                }
                response_center(&start, &draw(&m), width).0 / width as f32
            });
            println!("Splice traveling point {early:.3}, {late:.3}");
            assert!(early + 0.18 < late);
        }
        if kind == Special::Cradle {
            // Keep the same narrow note. Only the matching hand should
            // close, and the two plucks should run in opposite directions.
            let [left, right] = [0, 255].map(|pan| {
                let mut note = music.clone();
                note.edge[60..=67].fill(0.47);
                note.detail[60..=67].fill(pan);
                response_center(&quiet, &draw(&note), width).0 / width as f32
            });
            println!("Cradle hand position {left:.3} and {right:.3}");
            assert!(left < 0.45 && right > 0.55);
            let [near, far] = [3, 34].map(|age| {
                [0, 255].map(|pan| {
                    let mut pluck = music.clone();
                    let end = pluck.retained.len() - age;
                    for row in &mut pluck.retained[end - 4..end] {
                        row[59..=67].fill(pan | (255 << 16));
                    }
                    response_center(&quiet, &draw(&pluck), width).0 / width as f32
                })
            });
            println!("Cradle attacks from {near:?} toward {far:?}");
            assert!(near[0] + 0.11 < far[0] && near[1] > far[1] + 0.11);
        }
        if kind == Special::Syzygy {
            // Hold the global pan and both camera coordinates still. Only
            // one narrow region of one channel should light its own singer.
            let [left, right] = [0, 255].map(|pan| {
                let mut note = music.clone();
                note.edge[56..=65].fill(0.43);
                note.detail[56..=65].fill(pan);
                response_center(&quiet, &draw(&note), width).0 / width as f32
            });
            println!("{kind:?} energy across the two profiles {left:.3} and {right:.3}");
            assert!(left < 0.44 && right > 0.56);

            // A chromatic scale must light the twelve neighbouring
            // stones in order, completing one circuit of the dial.
            let stones: [_; 12] = std::array::from_fn(|i| {
                let mut note = music.clone();
                note.harmony.chroma[i] = 1.;
                response_center(&quiet, &draw(&note), width)
            });
            for i in 0..12 {
                let (x, y) = stones[i];
                let (u, v) = stones[(i + 1) % 12];
                let (a, b) = stones[(i + 6) % 12];
                let step = (x - u).hypot(y - v);
                let diameter = (x - a).hypot(y - b);
                assert!(
                    diameter > 180. && (0.21..0.32).contains(&(step / diameter)),
                    "{stones:?}"
                );
            }
        }
        if kind == Special::Perpetuum {
            // At two landings per beat, all four marbles and their
            // shadows must be back on the same keys after 12 beats.
            let [next, lap] = [0.5, 12.].map(|beat| {
                let mut note = music.clone();
                note.journey.movement.wheel[0] = beat;
                draw(&note)
                    .iter()
                    .zip(&quiet)
                    .filter(|(a, b)| a.abs_diff(**b) > 8)
                    .count()
            });
            println!("{kind:?} next key {next} vs full circuit {lap}");
            assert!(next > 10_000 && lap < 150);
        }
        if kind == Special::Lamella {
            // At age 11 the current pairs formed 2.35 s ago. That note
            // has left the visible ripples but still sets the rate of
            // division. An equally strong, earlier note must not.
            let mut at = |age, past: std::ops::Range<usize>| {
                let mut note = music.clone();
                note.journey.special.as_mut().unwrap().age = age;
                let end = note.history.len();
                for row in &mut note.history[end - past.end..end - past.start] {
                    row.fill(0.91);
                }
                draw(&note)
            };
            let changes =
                |a: &[u8], b: &[u8]| a.iter().zip(b).filter(|(x, y)| x.abs_diff(**y) > 8).count();
            let still = at(11., 0..0);
            let before = at(11., 170..196);
            let onset = at(11., 138..164);
            assert!(before == still);
            assert!(changes(&onset, &still) > 10_000);

            // At each handoff the two lobes become independent spheres.
            // Check that the silhouette, texture and ordering agree.
            for cycle in 1..=4 {
                let instant = 1.91 + cycle as f32 * 3.37;
                let left = at(instant - 0.0001, 0..0);
                let right = at(instant + 0.0001, 0..0);
                let seam = changes(&left, &right);
                println!("{kind:?} generation {cycle} handoff {seam}");
                assert!(seam < 1000);
            }
        }
        if kind == Special::Overdrive {
            // Hold the bend, steering and camera fixed. The same middle
            // octave should illuminate opposite tail lamps when panned.
            let lamps =
                (height * 3 / 5 * width * 4) as usize..(height * 5 / 6 * width * 4) as usize;
            let frames = [0, 255].map(|pan| {
                let mut note = music.clone();
                note.edge[42..=61].fill(0.39);
                note.detail[42..=61].fill(pan);
                draw(&note)
            });
            // Subtract the same road, buildings and passing arches.
            // Only light gained on this side of the car contributes.
            let [left, right] = [0, 1].map(|side| {
                let lit: Vec<_> = frames[side][lamps.clone()]
                    .iter()
                    .zip(&frames[1 - side][lamps.clone()])
                    .map(|(a, &b)| a.saturating_sub(b))
                    .collect();
                response_center(&vec![0; lit.len()], &lit, width).0 / width as f32
            });
            println!("{kind:?} light on the tail {left:.3} and {right:.3}");
            assert!(right > left + 0.06);
        }
        if kind == Special::Cinnabar {
            // Observe the motion of the wood alone. Wet ink can arrive
            // instantly but a stalk needs time to bend under an impulse.
            let [attack, bend, rest] = [0., 0.128, 1.9].map(|age| {
                let mut gust = music.clone();
                gust.journey.movement.marks[0][0] = age;
                gust.journey.movement.marks[1][0] = 1.;
                draw(&gust)
                    .iter()
                    .zip(&quiet)
                    .filter(|(a, b)| a.abs_diff(**b) > 8)
                    .count()
            });
            println!("{kind:?} wind response {attack} / {bend} / {rest}");
            assert!(attack == 0 && bend > 5000 && rest < bend / 4);
        }
        music.journey.movement.wheel[0] = 384.;
        let seam = draw(&music)
            .iter()
            .zip(&quiet)
            .filter(|(a, b)| a.abs_diff(**b) > 8)
            .count();
        assert!(
            seam < quiet.len() / 500,
            "{kind:?} jumped at the beat seam ({seam} channels)"
        );
    }
}
