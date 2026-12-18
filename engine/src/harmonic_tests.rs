//! Generated musical controls only. No reference pitch or beat is passed
//! to the analysis worker, even in test builds.
use super::*;
use crate::analysis::{Analyzer, HOP};
use std::f32::consts::TAU;

fn hz(note: f32) -> f32 {
    440. * 2.0_f32.powf((note - 69.) / 12.)
}
fn noise(i: usize) -> f32 {
    let mut x = (i as u32).wrapping_mul(0x9e3779b9);
    x ^= x >> 16;
    x = x.wrapping_mul(0xc2b2ae35);
    ((x ^ (x >> 15)) >> 8) as f32 / 8388608. - 1.
}
fn listen(
    rate: f32,
    duration: f32,
    mut sample: impl FnMut(f32, usize) -> [f32; 2],
) -> Vec<Harmony> {
    let mut analyzer = Analyzer::new(rate);
    let mut out = Vec::new();
    for i in 0..((duration * rate) as usize / HOP) {
        let block: [_; HOP] = std::array::from_fn(|j| {
            let tick = i * HOP + j;
            sample(tick as f32 / rate, tick)
        });
        analyzer.push(&block, ((i + 1) * HOP) as f64 / rate as f64);
        out.push(analyzer.music.harmony);
    }
    out
}
fn triad(root: i32, minor: bool, inversion: usize) -> [f32; 3] {
    let semitones = [0, if minor { 3 } else { 4 }, 7];
    std::array::from_fn(|i| (root + semitones[i] + if i < inversion { 12 } else { 0 }) as f32)
}
fn blend(notes: &[f32], t: f32) -> [f32; 2] {
    let mut x = [0.; 2];
    for (i, note) in notes.iter().enumerate() {
        let f = (TAU * hz(*note) * t).sin() * 0.141;
        x[0] += f;
        x[1] += if i % 2 == 0 { f } else { -f };
    }
    x
}
fn direction(h: &Harmony) -> usize {
    let angle = h.tint[1].atan2(h.tint[0]);
    let fifth = ((angle / TAU) * 12.).round() as i32;
    (7 * fifth).rem_euclid(12) as usize
}

#[test]
fn treble_lights_separate_chord_tones_and_release_in_silence() {
    for rate in [44100., 48000., 96000., 192000.] {
        for root in 60..96 {
            let mut a = Analyzer::new(rate);
            let notes = triad(root, root % 2 == 0, 0);
            let pitches = notes.map(|note| note as usize % 12);
            let tones = notes.map(|note| note + if root % 3 == 0 { -0.16 } else { 0.13 });
            let count = (rate * 0.068) as usize;
            let samples: Vec<_> = (0..count).map(|j| blend(&tones, j as f32 / rate)).collect();
            a.push(&samples, count as f64 / rate as f64);
            let lights = a.music.upper;
            for (i, light) in lights.into_iter().enumerate() {
                assert_eq!(
                    light > 0.4,
                    pitches.contains(&i),
                    "{rate} {notes:?} {lights:?}"
                );
            }
            if root == 60 {
                a.push(&vec![[0.; 2]; (rate * 0.42) as usize], 0.488);
                assert!(a.music.upper.iter().all(|light| *light < 0.01));
            }
        }
    }
}

#[test]
fn chords_keep_their_colour_through_inversions() {
    for (rate, root, minor, inv, cents) in [
        (44100., 48, false, 0, -0.28),
        (48000., 45, true, 1, 0.19),
        (96000., 58, false, 2, 0.13),
        (88200., 53, true, 0, -0.29),
    ] {
        let notes = triad(root, minor, inv).map(|n| n + cents);
        let path = listen(rate, 1.22, |t, _| blend(&notes, t));
        let h = path.last().unwrap();
        println!("midi={root} minor={minor} inv={inv} quality={:.3} tonal={:.3} tension={:.3} events={} root={}",h.quality,h.tonal,h.tension,h.events,direction(h));
        assert!(
            h.tonal > 0.81 && h.tension < 0.287 && h.events == 0,
            "{h:?}"
        );
        assert!(
            if minor {
                h.quality < -0.61
            } else {
                h.quality > 0.61
            },
            "{h:?}"
        );
    }
}

#[test]
fn level_alone_cannot_choose_the_harmony() {
    let triads = [
        [48., 52., 55.],
        [48., 51., 55.],
        [49., 50., 55.],
        [48., 52., 55.],
    ];
    let path = listen(48000., 4.8, |t, _| {
        let chord = &triads[(t / 1.2) as usize];
        blend(chord, t)
    });
    let h = |epoch: usize| path[(epoch + 1) * path.len() / 4 - 1];
    for i in 0..4 {
        let a = h(i);
        println!(
            "{} quality={:.3} tonal={:.3} tension={:.3} events={} release={:.3}",
            i, a.quality, a.tonal, a.tension, a.events, a.release
        );
    }
    assert!(h(0).quality > 0.61 && h(1).quality < -0.61);
    assert!(h(2).tension > h(0).tension + 0.41);
    assert!(h(3).quality > 0.59 && h(3).events == 3);
    let resolution = path
        .iter()
        .skip(3 * path.len() / 4)
        .map(|p| p.release)
        .fold(0., f32::max);
    assert!(resolution > 0.28, "{resolution}");
}
#[test]
fn distinguish_timbre_from_harmony() {
    for kind in 0..5 {
        let path = listen(48000., 2.19, |t, i| {
            let p = TAU * 174.61 * t;
            let downbeat = if t % 0.481 < 0.142 { 1. } else { 0.14 };
            let sample = match kind {
                0 => p.sin(),
                1 => (1..13).map(|j| (p * j as f32).sin() / (j as f32)).sum(),
                2 => p.sin() + 0.72 * (p * 1.498).sin(),
                3 => noise(i),
                _ => 0.,
            };
            [0.128 * downbeat * sample; 2]
        });
        let held = &path[path.len() / 3..];
        let peak = |field: fn(&Harmony) -> f32| held.iter().map(field).fold(0., f32::max);
        let q = peak(|p| p.quality.abs());
        let tonal = peak(|p| p.tonal);
        println!(
            "control={kind} peak_quality={q:.3} peak_tonal={tonal:.3} changes={}",
            held.last().unwrap().events
        );
        assert!(q < 0.17);
        assert_eq!(held.last().unwrap().events, 0);
        if kind >= 3 {
            assert!(tonal < 0.12);
        }
    }
}

#[test]
#[ignore = "All twelve roots, two qualities and three inversions, four timbres"]
fn chord_atlas() {
    const DURATION: f32 = 1.089;
    for mode in 0..4 {
        let mut good = 0;
        let mut roots = 0;
        let mut confident = 0;
        let mut events = 0;
        let mut qsum = 0.;
        let mut total = 0;
        for root in 0..12 {
            for minor in [false, true] {
                for inversion in 0..3 {
                    let base = if mode == 1 { 33 } else { 48 };
                    let chord = triad(base + root, minor, inversion);
                    let tuning = if mode >= 2 {
                        0.311 * noise(total + 327)
                    } else {
                        0.
                    };
                    let freqs = chord.map(|note| hz(note + tuning));
                    let sub = hz((36 + root) as f32 + tuning);
                    let path = listen(48000., DURATION, |t, i| {
                        let mut out = [0.; 2];
                        for (k, &freq) in freqs.iter().enumerate() {
                            let gain = [0.127, 0.111, 0.139][k];
                            let detune = if mode >= 2 {
                                0.0019 * (k as f32 - 0.731)
                            } else {
                                0.
                            };
                            let p = TAU * (freq * (1. + detune) * t + 0.171 * k as f32);
                            let note = if mode < 2 {
                                p.sin()
                            } else {
                                let y = p + 0.237 * (-7. * t).exp() * (p * 2.).sin();
                                let env = 0.31 + 0.83 * (-1.41 * t).exp();
                                (y.sin()
                                    + 0.516 * (2.001 * p).sin()
                                    + 0.234 * (2.998 * p).sin()
                                    + 0.126 * (5.002 * p).cos())
                                    * env
                            };
                            out[0] += note * gain * (1. - 0.24 * k as f32);
                            out[1] += note * gain * (0.45 + 0.253 * k as f32);
                        }
                        if mode == 3 {
                            let u = t % 0.393;
                            let hat = noise(i) * (-59. * (t % 0.1965)).exp() * 0.14;
                            let kick = 0.28
                                * (TAU * (52. * u + 0.941 * (1. - (-49. * u).exp()))).sin()
                                * (-9. * u).exp();
                            let low = 0.161 * (TAU * sub * t).sin();
                            out[0] += kick + low + hat;
                            out[1] += kick + low - 0.46 * hat;
                        }
                        out
                    });
                    let held = &path[path.len() / 2..];
                    let q = held.iter().map(|h| h.quality).sum::<f32>() / held.len() as f32;
                    let signed = if minor { -q } else { q };
                    let h = path.last().unwrap();
                    let dir = direction(h);
                    let expected = (base + root) as usize % 12;
                    if signed < 0.28 || dir != expected || h.events != 0 {
                        println!("mode={mode} root={expected} minor={minor} inv={inversion} evidence={signed:.3} direction={dir} changes={} tonal={:.2}",h.events,h.tonal);
                    }
                    total += 1;
                    good += usize::from(signed > 0.);
                    confident += usize::from(signed > 0.28);
                    roots += usize::from(dir == expected);
                    events += h.events;
                    qsum += signed;
                }
            }
        }
        println!("mode={mode} quality={good}/{total} tint={roots}/{total} supported={confident}/{total} false_turns={events} mean_signed={:.3}",qsum/total as f32);
        // A held chord must keep its identity even under the repeated kick.
        // Allow weaker evidence where the bottom notes share FFT bins.
        assert_eq!(total, 72);
        assert!(good >= 71 && roots >= 71, "timbre {mode}");
        assert!(confident >= 66 && events <= 1, "timbre {mode}");
    }
}

#[test]
#[ignore = "Compressed transitions, short chord durations, voicings and moving melody"]
fn progression_lab() {
    let prog = [
        (0, false),
        (9, true),
        (5, false),
        (7, false),
        (4, true),
        (5, false),
        (2, true),
        (7, false),
        (0, false),
        (0, true),
        (3, false),
        (8, false),
        (10, false),
        (5, true),
        (7, false),
        (0, false),
    ];
    for (mode, seconds) in [
        (0, 0.523),
        (1, 0.71),
        (2, 1.014),
        (3, 1.421),
        (4, 1.946),
        (5, 1.767),
    ] {
        let timebase = 48000.;
        let path = listen(timebase, seconds * prog.len() as f32, |t, i| {
            let bar = (t / seconds).floor() as usize;
            let dt = t - bar as f32 * seconds;
            let mut ears = [0.; 2];
            let (root, minor) = prog[bar];
            let chord = triad(root + 48, minor, if mode == 0 { 0 } else { (bar * 5) % 3 });
            let beat = dt % (seconds / 4.);
            for (j, note) in chord.iter().enumerate() {
                let pan = 0.76 * noise(257 * j + 17);
                let level = if mode > 2 { 0.053 } else { 0.11 };
                let env = if mode <= 1 {
                    1.
                } else {
                    0.71 * (1. - (-21. * dt).exp()) + 0.97 * (-13. * beat).exp()
                };
                let frequency = hz(*note + 0.097 * noise(312 * j + 167));
                let phase = TAU * frequency * dt;
                let sample = level
                    * env
                    * (phase.sin() + 0.254 * (2. * phase).sin() + 0.174 * (3. * phase).cos());
                ears[0] += sample * (1. - pan);
                ears[1] += sample * (1. + pan);
            }
            if mode >= 1 {
                let low = hz((root + 36) as f32);
                let bass = 0.147 * (TAU * low * dt).sin() * (0.54 + 0.46 * (-13. * beat).exp());
                let kick = 0.27
                    * (TAU * (39. * beat + 0.93 * (1. - (-51. * beat).exp()))).sin()
                    * (-13. * beat).exp();
                let hat = 0.19 * noise(i) * (-81. * beat).exp();
                ears[0] += bass + kick + 0.33 * hat;
                ears[1] += bass + kick + hat;
            }
            if mode >= 3 {
                let line = if mode == 3 {
                    chord[(dt * 4. / seconds) as usize % 3] + 12.
                } else {
                    [67., 66., 69., 65., 72., 69., 67., 64., 67., 59., 71.]
                        [((t / seconds * 4.) as usize) % 11]
                };
                let p = TAU * hz(line) * (beat + 0.013);
                let vol = if mode == 5 { 0.19 } else { 0.101 };
                let lead = vol
                    * (p.sin() + 0.371 * (p * 2.01).sin() + 0.156 * (p * 2.997).sin())
                    * (-2.4 * beat).exp();
                for x in &mut ears {
                    *x = (*x + lead).tanh();
                }
            }
            ears
        });
        let mut reached = [false; 16];
        let mut times = Vec::new();
        let mut last = 0;
        let mut correct = 0;
        let mut strong = 0;
        for (i, h) in path.iter().enumerate() {
            let t = (i + 1) as f32 * (HOP as f32) / timebase;
            let bar = (t / seconds).floor() as usize;
            let dt = t - bar as f32 * seconds;
            if last != h.events {
                last = h.events;
                if dt >= 0.081
                    && dt < 0.776f32.min(seconds)
                    && (1..prog.len()).contains(&bar)
                    && !reached[bar]
                {
                    reached[bar] = true;
                    times.push(dt);
                }
            }
        }
        for (bar, &(_, minor)) in prog.iter().enumerate() {
            let i = (path.len() * (bar + 1)) / prog.len() - 1;
            let q = path[i].quality * if minor { -1. } else { 1. };
            correct += usize::from(q > 0.);
            strong += usize::from(q > 0.21);
        }
        times.sort_by(f32::total_cmp);
        let mid = times.get(times.len() / 2).copied().unwrap_or(0.);
        println!("probe={mode} length={seconds:.3} mode={correct}/16 high_conf={strong}/16 hit={}/15 events={last} median={mid:.3}",times.len());
        assert!(correct >= 14 && strong >= 13, "passage {mode}");
        assert!(times.len() >= 14 && last <= 18, "passage {mode}");
        assert!((0.08..0.39).contains(&mid), "passage {mode}, median {mid}");
    }
}

#[test]
fn rapid_thirds_change_colour_over_a_held_bass() {
    // Only one note changes. The bass, stereo placement and levels stay put.
    for rate in [44100., 48000., 96000.] {
        let beat = 0.375;
        let path = listen(rate, 10. * beat, |t, _| {
            let bar = (t / beat) as usize;
            let third = if bar % 2 == 0 { 52. } else { 51. };
            blend(&[48., third, 55., 36.], t)
        });
        for bar in 1..10 {
            let at = |fraction: f32| {
                let sample = (bar as f32 + fraction) * beat * rate;
                path[(sample as usize / HOP) - 1]
            };
            let sign = if bar % 2 == 0 { 1. } else { -1. };
            assert_eq!(at(0.).events, bar - 1);
            assert_eq!(at(0.61).events, bar, "rate {rate}, change {bar}");
            assert!(at(0.99).quality * sign > 0.21, "rate {rate}, change {bar}");
        }
    }
}

#[test]
fn a_passing_sixth_does_not_recolour_a_held_triad() {
    // A louder A above a sustained C major chord also spells A minor.
    let path = listen(48000., 3.6, |t, _| {
        let chord = blend(&[48., 52., 55.], t);
        let high = [67., 69., 71., 69.][(t / 0.45) as usize % 4];
        let lead = 0.28 * (TAU * hz(high) * t).sin();
        let bass = 0.18 * (TAU * hz(36.) * t).sin();
        chord.map(|x| x + lead + bass)
    });
    let held = &path[path.len() / 4..];
    let low = held.iter().map(|h| h.quality).fold(1., f32::min);
    assert!(low > 0.18, "weakest colour {low}");
    assert_eq!(held.last().unwrap().events, 0);
}
