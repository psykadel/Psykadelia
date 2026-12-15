//! "Afterimage" — an original 48-bar score for repeatable studio renders.
//! Test build only. Synthesizes both channels from scratch. Neither an audio
//! device nor the live capture path can feed this exporter.
use std::f32::consts::TAU;
const RATE: usize = 48000;
const BEAT: usize = RATE / 2;
const BAR: usize = 4 * BEAT;
const LENGTH: usize = 48 * BAR;
const HARMONY: [[i32; 6]; 8] = [
    [38, 50, 57, 60, 65, 76], // D minor ninth
    [34, 50, 57, 62, 65, 72], // B flat major ninth
    [41, 48, 57, 60, 64, 67],
    [36, 48, 55, 62, 64, 67],
    [31, 50, 58, 62, 65, 69],
    [34, 53, 57, 60, 62, 65],
    [38, 50, 57, 64, 65, 69],
    [33, 52, 55, 60, 62, 69],
];
fn ramp(a: f32, b: f32, x: f32) -> f32 {
    let y = ((x - a) / (b - a)).clamp(0., 1.);
    y * y * (3. - 2. * y)
}
fn hz(note: i32) -> f32 {
    440. * ((note - 69) as f32 / 12.).exp2()
}
fn random(i: usize) -> f32 {
    let mut x = (i as u32).wrapping_mul(747796405).wrapping_add(2891336453);
    x = (x ^ (x >> (4 + (x >> 28)))).wrapping_mul(277803737);
    ((x ^ (x >> 22)) as f32 / 2147483648.) - 1.
}
fn sound(
    buffer: &mut [[f32; 2]],
    start: usize,
    duration: f32,
    pan: f32,
    add: impl Fn(f32, usize) -> f32,
) {
    let n = (duration * RATE as f32) as usize;
    let l = (1. - pan).sqrt();
    let r = (1. + pan).sqrt();
    for (i, frame) in buffer[start..].iter_mut().take(n).enumerate() {
        let t = i as f32 / RATE as f32;
        let x = add(t, i) * ramp(duration, duration - 0.014, t);
        frame[0] += x * l;
        frame[1] += x * r;
    }
}
fn glass(buf: &mut [[f32; 2]], start: usize, midi: i32, volume: f32, pan: f32, hold: f32) {
    let w = TAU * hz(midi);
    sound(buf, start, hold, pan, |t, _| {
        let p = t * w;
        let a = (-3.43 * t / hold).exp();
        let m = 0.72 * (-11. * t).exp() * (p * 2.002).sin();
        let tone = (p + m).sin()
            + 0.36 * a * (p * 2.003 + 0.1).sin()
            + 0.24 * a * a * (p * 2.999).sin()
            + 0.13 * (-19. * t).exp() * (p * 5.02).sin();
        volume * tone * a * ramp(0., 0.005, t)
    });
}
fn kick(buf: &mut [[f32; 2]], start: usize, gain: f32) {
    sound(buf, start, 0.42, 0., |t, i| {
        let sweep = 46. * t + 1.27 * (1. - (-64. * t).exp()) + 0.76 * (1. - (-17. * t).exp());
        let air = 0.081 * random(i) * (-310. * t).exp();
        let s = (TAU * sweep).sin();
        gain * 0.61 * (1.46 * s + air).tanh() * (-9. * t).exp() * ramp(0., 0.001, t)
    });
}
fn kit(buf: &mut [[f32; 2]], bar: usize, heavy: bool, half: bool) {
    let start = bar * BAR;
    let seq: &[usize] = if half && bar % 2 == 1 {
        &[0, 6, 11]
    } else if half {
        &[0, 7]
    } else {
        &[0, 4, 8, 12]
    };
    for &n in seq {
        kick(buf, start + n * BEAT / 4, if heavy { 1. } else { 0.79 });
    }
    if bar % 8 == 7 {
        kick(buf, start + 14 * BEAT / 4, 0.68);
    }
    for j in 0..16 {
        let at = start + j * BEAT / 4;
        if j % 2 == 1 && (!heavy || j % 8 == 3) {
            continue;
        }
        let amp = if j % 4 == 2 {
            0.059
        } else if j % 2 == 1 {
            0.016
        } else {
            0.029
        };
        let pan = 0.58 * random(bar * 16 + j);
        let decay = if j % 8 == 6 { 26. } else { 69. };
        sound(
            buf,
            at + if j % 2 == 1 { 430 } else { 0 },
            0.21,
            pan,
            |t, k| {
                let h = random(at + k) - random(at + k + 1);
                let bell = (TAU * 8381. * t).sin() + 0.54 * (TAU * 6209. * t).sin();
                amp * (h + 0.32 * bell) * (-decay * t).exp() * ramp(0., 0.0008, t)
            },
        );
    }
    let snare: &[usize] = if half { &[8] } else { &[4, 12] };
    for &j in snare {
        let at = start + BEAT * j / 4;
        sound(buf, at, 0.26, 0., |t, _| {
            0.19 * (TAU * (182. * t + 0.37 * (1. - (-52. * t).exp()))).sin() * (-26. * t).exp()
        });
        for (k, pan) in [-0.52, 0.28, 0.49].into_iter().enumerate() {
            sound(buf, at + 301 * k, 0.27, pan, |t, i| {
                let n = random(at + i + k * 133) + 0.47 * random(at + i + k * 133 + 1);
                0.087 * n * (-t * if k == 2 { 13. } else { 54. }).exp() * ramp(0., 0.0009, t)
            });
        }
    }
}

// Diffuse the upper voices with a damped four-line, orthogonal feedback matrix.
// Bass and percussion are mixed afterwards to preserve their sharp front edges.
fn space(buf: &mut [[f32; 2]]) {
    let mut delays = [2149, 2903, 3541, 4243].map(|n| vec![0.0f32; n]);
    let mut tone = [0.; 4];
    let mut echo = vec![[0.; 2]; 3 * BEAT / 4];
    for (i, s) in buf.iter_mut().enumerate() {
        let tap = i % echo.len();
        let [l, r] = echo[tap];
        echo[tap] = [s[0] + r * 0.34, s[1] + l * 0.34];
        s[0] += 0.28 * r;
        s[1] += 0.28 * l;
        for k in 0..4 {
            let q = &delays[k];
            tone[k] += 0.53 * (q[i % q.len()] - tone[k]);
        }
        let mean = 0.5 * tone.iter().sum::<f32>();
        for k in 0..4 {
            let q = &mut delays[k];
            let slot = i % q.len();
            q[slot] = s[k % 2] * (if k < 2 { 1. } else { -1. }) + 0.81 * (tone[k] - mean);
        }
        s[0] += 0.19 * (tone[0] + tone[2]);
        s[1] += 0.19 * (tone[1] + tone[3]);
    }
}

pub fn afterimage() -> Vec<[f32; 2]> {
    let mut out = vec![[0.; 2]; LENGTH];
    let hook: [i32; 16] = [74, 0, 81, 79, 77, 0, 76, 0, 74, 77, 0, 72, 0, 69, 0, 0];
    for bar in 0..48 {
        let start = bar * BAR;
        let chord = HARMONY[bar % 8];
        let swell = match bar {
            24..=27 => 0.54,
            32..=33 => 0.29,
            _ => 1.,
        };
        for (k, &note) in chord[1..].iter().enumerate() {
            for side in [-1., 1.] {
                let freq = hz(note) * (1. + side * 0.00174);
                sound(&mut out, start, 2.76, side * 0.76, |t, _| {
                    let env = ramp(0., 0.41, t) * ramp(2.76, 1.87, t);
                    let p = TAU * freq * t + 0.16 * (TAU * 0.89 * t + k as f32).sin();
                    let a =
                        0.0094 * (p * 2.002 + 0.36 * t).sin() + 0.024 * (p + 0.31 * k as f32).sin();
                    a * env * swell
                });
            }
        }
        let arpeggio = [1, 3, 2, 5, 3, 4, 2, 5];
        for (k, &voice) in arpeggio.iter().enumerate() {
            if (bar < 4 || (12..16).contains(&bar) || bar >= 44) && k % 2 == 1 {
                continue;
            }
            if (24..28).contains(&bar) && k % 4 > 0 {
                continue;
            }
            if (32..34).contains(&bar) && k > 0 {
                continue;
            }
            let pitch = chord[voice] + if voice < 4 { 12 } else { 0 };
            let accent = if k % 4 == 0 { 0.104 } else { 0.061 };
            glass(
                &mut out,
                start + k * BEAT / 2,
                pitch,
                accent,
                0.57 * (2.2 * k as f32).cos(),
                0.77,
            );
        }
        if (8..12).contains(&bar) || (16..24).contains(&bar) || (34..44).contains(&bar) {
            for k in 0..8 {
                let note = hook[k + 8 * (bar % 2)];
                if note != 0 {
                    let shift = if (16..20).contains(&bar) { -12 } else { 0 };
                    glass(
                        &mut out,
                        start + k * BEAT / 2,
                        note + shift,
                        0.132,
                        -0.19,
                        1.2,
                    );
                }
            }
        }
    }
    space(&mut out);
    for bar in 0..48 {
        let start = bar * BAR;
        let chord = HARMONY[bar % 8];
        let drum = (4..12).contains(&bar) || (16..32).contains(&bar) || (34..44).contains(&bar);
        let heavy = (8..12).contains(&bar) || (16..24).contains(&bar) || (34..44).contains(&bar);
        let half = (24..32).contains(&bar);
        if drum {
            for (i, s) in out[start..start + BAR].iter_mut().enumerate() {
                let beat = (i % BEAT) as f32 / RATE as f32;
                let breathe = 1. - 0.46 * (-beat * 9.).exp();
                s[0] *= breathe;
                s[1] *= breathe;
            }
            kit(&mut out, bar, heavy, half);
        }
        if (2..46).contains(&bar) && bar != 32 && bar != 33 {
            let seq: &[usize] = if heavy {
                &[0, 3, 6, 8, 11, 14]
            } else if half {
                &[0, 7, 11]
            } else {
                &[0, 8]
            };
            for (idx, &k) in seq.iter().enumerate() {
                let dt = seq.get(idx + 1).copied().unwrap_or(16) - k;
                let hold = dt as f32 * 0.125;
                let note = chord[0]
                    + if k == 11 || k == 14 && bar % 2 == 1 {
                        12
                    } else {
                        0
                    };
                let freq = hz(note);
                sound(&mut out, start + k * BEAT / 4, hold, 0., |t, _| {
                    let p = TAU * freq * t;
                    let gain = if drum { 0.286 } else { 0.18 };
                    let bass = p.sin() + 0.28 * (2. * p + 0.11).sin() + 0.11 * (3. * p).sin();
                    let duck = if k % 4 == 0 && drum {
                        0.12 + 0.88 * ramp(0.028, 0.131, t)
                    } else {
                        1.
                    };
                    gain * duck
                        * bass
                        * ramp(0., 0.012, t)
                        * ramp(hold, hold - 0.051, t)
                        * (-1.1 * t / hold).exp()
                });
            }
        }
        if bar == 3 || bar == 15 || bar == 33 {
            sound(&mut out, start, 2., 0.0, |t, i| {
                let v = ramp(0.1, 2., t);
                v * v * 0.084 * (0.56 * random(i) + (TAU * (98. * t + 198. * t * t)).sin() * 0.45)
            });
        }
    }
    for (i, frame) in out.iter_mut().enumerate() {
        let t = i as f32 / RATE as f32;
        let env = ramp(0., 0.36, t) * ramp(95.7, 90., t);
        for x in frame {
            *x = 0.91 * (1.34 * *x).tanh() * env;
        }
    }
    out
}

#[path = "glasshouse.rs"]
pub(super) mod glasshouse;

#[path = "heliotrope.rs"]
pub(super) mod heliotrope;

// Test annotations describe the score, outside the PCM analyzer.
fn reference(score: usize, bar: usize) -> Option<[i32; 6]> {
    match score {
        1 => Some(HARMONY[bar % HARMONY.len()]),
        2 => heliotrope::reference(bar),
        _ => None,
    }
}
#[test]
#[ignore = "Compare harmonic evidence with the two full scores, including their toplines"]
fn mixed_harmony() {
    use crate::analysis::{Analyzer, HOP};
    for (score, pcm, bars) in [(1, afterimage(), 48), (2, heliotrope::mix(), 36)] {
        let mut analyzer = Analyzer::new(RATE as f32);
        let mut rated = 0;
        let mut aligned = 0;
        let mut supported = 0;
        let mut hits = 0;
        let mut boundaries = 0;
        let mut mass = 0.;
        let mut tonal = 0.;
        let mut counted = 0;
        let mut changes = 0;
        for (bar, frames) in pcm.chunks_exact(pcm.len() / bars).enumerate() {
            let chord = reference(score, bar);
            let matchable = bar > 0
                && chord.is_some()
                && reference(score, bar - 1).is_some()
                && chord != reference(score, bar - 1);
            let start = bar * frames.len();
            let mut events = 0;
            let mut boundary = false;
            let mut notes = [0.; 12];
            let mut q = 0.;
            let mut weight = 0.;
            let mut ongoing = 0.;
            let mut n = 0;
            for (i, block) in frames.chunks(HOP).enumerate() {
                let stamp = (start + (i * HOP + block.len())) as f64 / RATE as f64;
                analyzer.push(block, stamp);
                let within = (i * HOP + block.len()) as f32 / RATE as f32;
                let h = analyzer.music.harmony;
                if h.events != changes {
                    if (0.071..=0.786).contains(&within) {
                        boundary = true;
                    }
                    events += 1;
                    changes = h.events;
                }
                if within >= 0.513 {
                    for (y, x) in notes.iter_mut().zip(h.chroma) {
                        *y += x;
                    }
                    q += h.quality;
                    ongoing += h.tonal;
                    weight += h.quality.abs();
                    n += 1;
                }
            }
            if matchable {
                hits += usize::from(boundary);
                boundaries += 1;
            }
            let Some(chord) = chord else {
                continue;
            };
            let root = chord[0] % 12;
            let played = |pitch: i32| chord.iter().any(|note| note % 12 == pitch);
            let quality = if played((root + 4) % 12) {
                1.
            } else if played((root + 3) % 12) {
                -1.
            } else {
                0.
            };
            let valid = notes
                .iter()
                .enumerate()
                .filter(|(i, _)| played(*i as i32))
                .map(|(_, x)| x)
                .sum::<f32>();
            let coverage = valid / notes.iter().sum::<f32>().max(0.00001);
            let mean = q / n as f32;
            if quality != 0. {
                rated += 1;
                aligned += usize::from(mean * quality > 0.);
                supported += usize::from(mean * quality > 0.086);
            }
            tonal += ongoing / n as f32;
            mass += coverage;
            counted += 1;
            println!("mix={score} bar={bar:02} root={root:02} sign={quality:+.0} evidence={mean:+.3} strength={:.3} coverage={coverage:.3} tonal={:.3} events={events} hit={boundary}",weight/n as f32,ongoing/n as f32);
        }
        println!("song={score} coverage={:.3} tonal={:.3} mode={aligned}/{rated} supported={supported}/{rated} turns={hits}/{boundaries} events={changes}",mass/counted as f32,tonal/counted as f32);
        // Deliberately keep thin introductions, melody against the chords
        // and changes of arrangement in this test. They occur in real mixes.
        assert!(rated >= 25 && 10 * aligned >= 9 * rated, "score {score}");
        assert!(5 * supported >= 4 * rated, "score {score}");
        assert!(mass / counted as f32 >= 0.8, "score {score}");
        assert!(
            boundaries >= 25 && 5 * hits >= 4 * boundaries,
            "score {score}"
        );
        assert!(2 * changes <= 3 * boundaries as u32, "score {score}");
    }
}
