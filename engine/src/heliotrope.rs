//! Heliotrope — a second original 96-second listening study in E minor.
//! Wordless rising/falling phrases, reverb, held chords, syncopation,
//! strings, percussion, a bass break and a final unaccompanied answer.
//! Test-only synthesis. The visualizer receives the stereo mix, no cues.

use super::{glass, hz, kick, ramp, random, sound, space, RATE};
use crate::vocalise::{Singer, Vowel};
use std::f32::consts::TAU;

const BEAT: usize = 32_000;
const BAR: usize = BEAT * 4;
const BAR_COUNT: usize = 36;
const CHORDS: [[i32; 6]; 8] = [
    [28, 52, 59, 62, 67, 78],
    [36, 48, 55, 59, 64, 74],
    [31, 50, 55, 59, 66, 69],
    [26, 50, 57, 62, 66, 76],
    [33, 52, 57, 60, 67, 71],
    [36, 48, 55, 62, 64, 71],
    [38, 50, 57, 62, 67, 76],
    [35, 54, 59, 62, 69, 73],
];
const FORM: [usize; BAR_COUNT] = [
    0, 1, 2, 3, 4, 5, 6, 7, 0, 0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 3, 4, 5, 6, 7, 0, 1, 2, 3, 4, 5, 6, 7,
    0, 1, 7, 0,
];

// Beat, length in beats, pitches at the beginning and end, vowel opening.
const LINE: &[(f32, f32, f32, f32, f32)] = &[
    (0.31, 3.4, 59., 64., 0.41),
    (4.18, 2.2, 64., 62., 0.64),
    (6.46, 1.2, 59., 60., 0.34),
    (8.00, 3.6, 62., 67., 0.83),
    (12.52, 1.1, 66., 66., 0.39),
    (13.68, 2.1, 64., 62., 0.78),
    (16.06, 2.5, 60., 57., 0.66),
    (18.86, 0.72, 59., 60., 0.41),
    (20.21, 0.89, 62., 64., 0.56),
    (21.24, 2.36, 67., 64., 0.91),
    (24.32, 3.33, 62., 64., 0.62),
    (28.17, 1.3, 66., 66., 0.33),
    (29.64, 0.7, 62., 62., 0.92),
    (30.46, 1.2, 59., 57., 0.51),
    (32.25, 2.64, 59., 52., 0.48),
    (59.72, 1.69, 60., 62., 0.58),
    (61.53, 2.2, 64., 67., 0.62),
    (64.18, 1.34, 69., 69., 0.92),
    (65.61, 1.76, 67., 66., 0.38),
    (68.28, 1.66, 64., 66., 0.64),
    (70.09, 0.81, 62., 59., 0.37),
    (72.07, 2.45, 59., 71., 0.83),
    (74.63, 1.23, 69., 67., 0.48),
    (76.16, 3.23, 66., 64., 0.79),
    (79.96, 2.84, 64., 60., 0.36),
    (83.57, 3.68, 55., 59., 0.66),
    (88.28, 1.75, 62., 67., 0.79),
    (90.11, 1.42, 69., 67., 0.74),
    (92.26, 0.83, 66., 66., 0.51),
    (93.15, 2.42, 62., 59., 0.27),
    (96.06, 3.50, 64., 71., 0.94),
    (100.16, 1.65, 72., 71., 0.85),
    (102.04, 1.72, 67., 64., 0.53),
    (104.21, 1.38, 67., 69., 0.37),
    (105.69, 2.19, 71., 74., 0.94),
    (108.32, 1.36, 69., 69., 0.48),
    (109.79, 0.77, 66., 67., 0.77),
    (110.82, 0.77, 69., 71., 0.89),
    (112.11, 3.37, 72., 69., 0.65),
    (115.99, 2.51, 67., 64., 0.83),
    (118.72, 0.89, 62., 64., 0.53),
    (120.08, 3.62, 67., 69., 0.92),
    (124.12, 0.67, 66., 64., 0.29),
    (124.92, 2.84, 62., 59., 0.76),
    (128.11, 3.42, 59., 64., 0.86),
    (132.34, 1.91, 64., 62., 0.71),
    (134.49, 1.26, 59., 60., 0.55),
    (136.28, 1.91, 62., 59., 0.30),
    (138.46, 1.33, 54., 57., 0.55),
    (140.03, 2.88, 59., 52., 0.31),
];

fn vocal(out: &mut [[f32; 2]], double: bool) {
    let mut singer = Singer::new(RATE as f32, if double { 5321 } else { 301 });
    for (index, &(at, d, first, last, open)) in LINE.iter().enumerate() {
        if double && !(96.0..128.0).contains(&at) {
            continue;
        }
        let start = (at * BEAT as f32) as usize + if double { 1247 } else { 0 };
        let length = (d * BEAT as f32) as usize;
        let side = if double {
            0.56
        } else {
            0.058 * random(index + 11)
        };
        let body = if double { 1.021 } else { 1.14 };
        let level = if double {
            0.063
        } else if at >= 96. && at < 128. {
            0.266
        } else {
            0.224
        };
        let vibrato = 4.83 + 0.61 * random(index + 17);
        let offset = if double { -12.03 } else { 0. };
        let arc = 0.49 + 0.21 * random(index + 12);
        let life = d * BEAT as f32 / RATE as f32;
        let ramp_in = (life * 0.184).min(0.102);
        let ramp_out = (life * 0.274).min(0.297);
        let mut old = 0.;
        for (i, frame) in out[start..].iter_mut().take(length).enumerate() {
            let t = i as f32 / RATE as f32;
            let u = i as f32 / length as f32;
            let expression = (t * 1.36 + at).sin();
            let vibrate = ramp(0.15, 0.42, t)
                * (0.267 + 0.071 * expression)
                * (TAU * t * vibrato + 0.29 * expression).sin();
            let slide = (last - first) * ramp(arc - 0.096, arc + 0.129, u);
            let portamento =
                -0.98 * (-29. * t).exp() + 0.134 * (TAU * u).sin() - 0.62 * ramp(0.82, 1., u);
            let midi = first + slide + offset + portamento + vibrate;
            let pitch = 440. * ((midi - 69.) / 12.).exp2();
            let vowel = Vowel {
                open: (open + 0.26 * (TAU * (u - 0.27)).sin() - 0.089 * expression)
                    .clamp(0.012, 1.),
                bright: 0.38 - 0.24 * (TAU * u * 1.24 + 0.56 * at).sin(),
                size: body + 0.032 * expression,
                air: 0.005 + 0.029 * ramp(0.74, 1., u),
            };
            let amp = ramp(0., ramp_in, t) * ramp(life, life - ramp_out, t);
            let tone = singer.sample(pitch, vowel)
                * (0.643 + 0.27 * (std::f32::consts::PI * u).sin() + 0.089 * expression);
            let noise = random(start + i);
            let breath = 0.059 * (noise - old) * (-32. * t).exp();
            old = noise;
            let y = (tone * amp + breath * ramp(0., 0.011, t)) * level;
            frame[0] += y * (1. - side);
            frame[1] += y * (1. + side);
        }
    }
}

fn reeds(out: &mut [[f32; 2]], bar: usize, chord: &[i32; 6], strength: f32) {
    let start = bar * BAR;
    let duration = 3.42;
    for (i, &note) in chord[1..].iter().enumerate() {
        let detune = 0.0023 * random(i + bar * 5);
        let f = hz(note) * (1. + detune);
        let pan = if i % 2 == 0 { 0.74 } else { -0.74 };
        sound(out, start, duration, pan, |t, _| {
            let w = t * TAU * f;
            let fade = ramp(0., 0.42 + 0.09 * i as f32, t) * ramp(duration, 2.05, t);
            let phase = w + 0.343 * (5.12 * t + note as f32).sin();
            let voice =
                0.026 * phase.sin() + 0.012 * (w * 2.001).sin() + 0.016 * (w * 0.9941 + 0.4).sin();
            strength * voice * fade
        });
    }
    let pattern = [0, 2, 1, 0, 3, 2, 4, 3];
    for (i, &k) in pattern.iter().enumerate() {
        if (bar < 5 || bar >= 31 || (18..24).contains(&bar)) && i % 2 == 1 {
            continue;
        }
        let at = start + i * BEAT / 2 + if i % 2 == 1 { 931 } else { 0 };
        let note = chord[1 + k] + if k < 3 { 12 } else { 0 };
        let amp = if i == 0 { 0.069 } else { 0.047 };
        glass(
            out,
            at,
            note,
            strength * amp,
            random(19 * bar + i) * 0.79,
            1.46,
        );
    }
}

fn rhythm(out: &mut [[f32; 2]], bar: usize, heavy: bool) {
    let start = bar * BAR;
    let hits: &[usize] = if heavy {
        &[0, 4, 8, 12]
    } else if bar % 2 == 0 {
        &[0, 6, 10]
    } else {
        &[0, 5, 8, 14]
    };
    for &k in hits {
        kick(out, start + k * BEAT / 4, if heavy { 0.92 } else { 0.74 });
    }
    for i in 0..16 {
        let swing = if i % 2 == 0 { 0 } else { 948 };
        let at = start + i * BEAT / 4 + swing;
        let backbeat = i == 4 || i == 12;
        let broad = i % 4 == 2;
        if i % 2 == 1 && !heavy && i != 11 {
            continue;
        }
        let span = if broad { 0.144 } else { 0.061 };
        let hat = if broad { 0.053 } else { 0.029 };
        sound(out, at, span, random(bar * 16 + i) * 0.67, |t, j| {
            let hiss = (random(j + at) - random(j + at + 1)) * 0.63;
            let bell = (TAU * (6801. + 0.32 * i as f32) * t).sin() * (TAU * 4271. * t).cos();
            hat * (hiss + 0.17 * bell) * (-4.7 * t / span).exp()
        });
        if backbeat {
            sound(out, at, 0.259, 0., |t, j| {
                let crack = random(at + j) * (-23. * t).exp()
                    + 0.28 * random(at + j + 213) * (-147. * (t - 0.033).abs()).exp();
                let drum =
                    (TAU * (184. * t + 0.26 * (1. - (-61. * t).exp()))).sin() * (-29. * t).exp();
                0.141 * drum + 0.146 * crack
            });
        }
    }
}

pub fn mix() -> Vec<[f32; 2]> {
    let mut out = vec![[0.; 2]; BAR_COUNT * BAR];
    vocal(&mut out, false);
    vocal(&mut out, true);
    for (bar, &id) in FORM.iter().enumerate() {
        let strength = match bar {
            0 | 21 | 35 => 0.,
            1 | 22 | 34 => 0.32,
            2..=7 | 18..=20 | 32..=33 => 0.7,
            _ => 1.,
        };
        if strength > 0. {
            reeds(&mut out, bar, &CHORDS[id], strength);
        }
    }
    space(&mut out);
    for (bar, &id) in FORM.iter().enumerate() {
        let beat = (6..21).contains(&bar) || (24..32).contains(&bar);
        let heavy = (10..18).contains(&bar) || (24..32).contains(&bar);
        if beat {
            for (i, frame) in out[bar * BAR..(bar + 1) * BAR].iter_mut().enumerate() {
                let t = (i % BEAT) as f32 / RATE as f32;
                let dip = 1. - 0.24 * (-11. * t).exp();
                frame[0] *= dip;
                frame[1] *= dip;
            }
            rhythm(&mut out, bar, heavy);
        }
        if (3..21).contains(&bar) || (23..34).contains(&bar) {
            let pulse: &[usize] = if heavy {
                &[0, 3, 6, 7, 10, 12, 14]
            } else {
                &[0, 6, 12]
            };
            let bass = CHORDS[id][0];
            for (k, &pos) in pulse.iter().enumerate() {
                let octave = if k == 3 || k == 5 { 12 } else { 0 };
                let f = hz(bass + octave);
                let duration = if heavy { 0.297 } else { 0.571 };
                let level = if heavy { 0.243 } else { 0.177 };
                sound(
                    &mut out,
                    bar * BAR + pos * BEAT / 4,
                    duration,
                    0.,
                    |t, _| {
                        let env = ramp(0., 0.023, t)
                            * ramp(duration, duration * 0.69, t)
                            * (-1.46 * t).exp();
                        let p = TAU * (f * t + 0.054 * (1. - (-81. * t).exp()));
                        level * env * (p.sin() + 0.28 * (p * 2.).sin() + 0.071 * (p * 3.).sin())
                    },
                );
            }
        }
    }
    let len = out.len() as f32;
    for (i, frame) in out.iter_mut().enumerate() {
        let env = ramp(0., 1200., i as f32) * ramp(len, len - 61018., i as f32);
        for x in frame {
            *x = 0.91 * env * (*x * 1.39).tanh();
        }
    }
    out
}
pub(super) fn reference(bar: usize) -> Option<[i32; 6]> {
    (!matches!(bar, 0 | 21 | 35)).then(|| CHORDS[FORM[bar]])
}

#[test]
#[ignore = "Compare the inferred lead with the performed notes in the complete mix"]
fn wordless_phrases() {
    use crate::analysis::{Analyzer, HOP};
    let pcm = mix();
    let mut a = Analyzer::new(RATE as f32);
    let mut last = 0;
    let mut attacks = Vec::new();
    let mut notes = Vec::new();
    for (i, block) in pcm.chunks_exact(HOP).enumerate() {
        let t = ((i + 1) * HOP) as f32 / RATE as f32;
        a.push(block, t as f64);
        let v = a.music.voice;
        if v.attacks != last {
            attacks.push(t);
        }
        last = v.attacks;
        notes.push((t, v));
    }
    let mut samples = 0;
    let mut correct = 0;
    let mut wanted = Vec::new();
    let mut assigned = vec![false; attacks.len()];
    for (index, &(at, d, first, last, _)) in LINE.iter().enumerate() {
        let start = at * BEAT as f32 / RATE as f32;
        let life = d * BEAT as f32 / RATE as f32;
        let target = attacks
            .iter()
            .enumerate()
            .find(|(i, t)| !assigned[*i] && **t >= start && **t < start + 0.215);
        let mut onset = -1.;
        if let Some((i, &t)) = target {
            assigned[i] = true;
            onset = 1000. * (t - start);
            wanted.push(onset);
        }
        let mut hit = 0;
        let mut count = 0;
        let mut peak = 0.0_f32;
        let mut lead = 0.;
        for &(t, v) in &notes {
            // Center of the 60 ms causal lead estimator's trailing window.
            let t = t - start - 0.03;
            if t < 0.105 || t > life - 0.102 {
                continue;
            }
            let u = t / life;
            let arc = 0.49 + 0.21 * random(index + 12);
            let note = first + (last - first) * ramp(arc - 0.096, arc + 0.129, u);
            let detected = 69. + 12. * (v.hz / 440.).max(0.001).log2();
            hit += usize::from((note - detected).abs() < 0.8);
            count += 1;
            peak = peak.max(v.presence);
            lead += v.presence;
        }
        correct += hit;
        samples += count;
        println!(
            "line={index} at={start:.3}s onset={onset:.1}ms f0={:.3} mean={:.3} peak={peak:.3}",
            hit as f32 / count as f32,
            lead / count as f32
        );
    }
    assert!(wanted.len() >= 44 && correct * 100 >= samples * 96);
    wanted.sort_by(f32::total_cmp);
    let extra: Vec<_> = attacks
        .iter()
        .zip(assigned)
        .filter_map(|(t, used)| (!used).then_some(*t))
        .collect();
    assert!(extra.len() <= 20 && wanted[wanted.len() / 2] < 118.);
    println!("identified={}/{} other={} mid={:.2}ms p95={:.2}ms pitch={correct}/{samples}={:.2}% extras={extra:.2?}",wanted.len(),LINE.len(),extra.len(),wanted[wanted.len()/2],wanted[wanted.len()*95/100],correct as f32 *100./samples as f32);
}
