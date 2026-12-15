//! Wordless test instrument. Known pitch, changing resonances, breaths and
//! optional accompaniment. No recording or device input.
use std::f32::consts::TAU;

const PARTIALS: usize = 32;
const UPDATE: usize = 32;

#[derive(Clone, Copy)]
pub struct Vowel {
    pub open: f32,
    pub bright: f32,
    pub size: f32,
    pub air: f32,
}

pub struct Singer {
    phase: f32,
    weights: [f32; PARTIALS],
    change: [f32; PARTIALS],
    rate: f32,
    index: usize,
    noise: u32,
    old: f32,
}

impl Singer {
    pub fn new(rate: f32, seed: u32) -> Self {
        Self {
            phase: 0.,
            weights: [0.; PARTIALS],
            change: [0.; PARTIALS],
            rate,
            index: 0,
            noise: seed,
            old: 0.,
        }
    }

    fn resonate(&mut self, pitch: f32, vowel: Vowel) {
        let open = vowel.open;
        let bright = vowel.bright;
        let body = vowel.size;
        let f1 = (298. + 456. * open) * body;
        let f2 = (799. + 376. * open + 1413. * bright * (1. - 0.48 * open)) * body;
        let f3 = (2408. + 427. * bright) * body;
        let mut weights = [0.; PARTIALS];
        let mut sum = 0.;
        for (i, w) in weights.iter_mut().enumerate() {
            let n = (i + 1) as f32;
            let f = pitch * n;
            if f > 0.46 * self.rate {
                break;
            }
            let resonance = |center: f32, width: f32| 1. / (1. + ((f - center) / width).powi(2));
            *w = (0.23 / n
                + 1.7 * resonance(f1, 77.)
                + 1.2 * resonance(f2, 109.)
                + 0.51 * resonance(f3, 143.)
                + 0.38 * resonance(3432. * body, 164.))
                / n.sqrt();
            sum += *w * *w;
        }
        let gain = 0.71 / (sum + 0.001).sqrt();
        for (i, c) in self.change.iter_mut().enumerate() {
            *c = (weights[i] * gain - self.weights[i]) / UPDATE as f32;
        }
    }

    pub fn sample(&mut self, hz: f32, vowel: Vowel) -> f32 {
        if self.index % UPDATE == 0 {
            self.resonate(hz, vowel);
        }
        self.index += 1;
        self.noise = self.noise.wrapping_mul(1664525).wrapping_add(1013904223);
        let noise = (self.noise >> 8) as f32 / 8388608. - 1.;
        self.phase = (self.phase + hz * (1. + 0.0024 * noise) / self.rate).fract();
        let (s, c) = (TAU * self.phase).sin_cos();
        let mut y = 0.;
        let (mut a, mut b) = (s, c);
        for (w, d) in self.weights.iter_mut().zip(&self.change) {
            *w += d;
            y += *w * a;
            (a, b) = (a * c + b * s, b * c - a * s);
        }
        y += vowel.air * (noise - self.old) * (0.72 + 0.28 * s);
        self.old = noise;
        y
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{Analyzer, HOP};

    #[derive(Clone, Copy, Debug)]
    enum Bed {
        Solo,
        Chords,
        Pulse,
        Dense,
        Drone,
        Pure,
        Drums,
        Room,
        Hiss,
        Metal,
    }

    fn pad(t: f32, pitch: f32) -> f32 {
        let p = TAU * t * pitch;
        (p + 0.41 * (p * 2.01).sin()).sin() + 0.38 * (p * 2.001).sin() + 0.11 * (p * 4.012).sin()
    }

    fn random(i: usize) -> f32 {
        let x = (i as u32).wrapping_mul(747796405).wrapping_add(2891336453);
        let v = ((x >> ((x >> 28) + 4)) ^ x).wrapping_mul(277803737);
        ((v >> 22) ^ v) as f32 / 2147483648. - 1.
    }

    fn accompaniment(t: f32, i: usize, bed: Bed) -> [f32; 2] {
        if matches!(bed, Bed::Solo) {
            return [0.; 2];
        }
        let root = [130.813, 146.832, 110., 98.][t as usize % 4];
        let chords = matches!(bed, Bed::Chords | Bed::Dense | Bed::Room);
        let (l, r) = if chords {
            let f = 0.47 * (pad(t, 1.499 * root) + 0.6 * pad(t, root * 2.002));
            let g = 0.57 * (pad(t, 1.185 * root) + 0.43 * pad(t, root * 2.496));
            (0.14 * (f + 0.22 * g), 0.14 * (g + 0.22 * f))
        } else {
            (0., 0.)
        };
        let beat = t % 0.48;
        let percussion = matches!(
            bed,
            Bed::Pulse | Bed::Dense | Bed::Drums | Bed::Room | Bed::Metal
        );
        let kick = if percussion {
            let phase = 51. * beat + 1.27 * (1. - (-42. * beat).exp());
            let noise = if matches!(bed, Bed::Metal) {
                // Retain the original metallic fixture with tonal partials.
                (i as u32)
                    .wrapping_mul(2685821657)
                    .rotate_left(5)
                    .wrapping_mul(1069442471) as f32
                    / 2147483648.
                    - 1.
            } else {
                random(i)
            };
            0.43 * (TAU * phase).sin() * (-13. * beat).exp()
                + noise
                    * (0.124 * (-89. * (beat % 0.24)).exp()
                        + 0.081 * (-41. * ((t + 0.48) % 0.96)).exp())
        } else {
            0.
        };
        let bass = if matches!(bed, Bed::Dense | Bed::Pulse | Bed::Room) {
            0.31 * pad(t, root * 0.5) * (-1.17 * beat).exp()
        } else {
            0.
        };
        let tone = if matches!(bed, Bed::Drone) {
            let p = TAU * 196. * t;
            0.11 * (1..=16)
                .map(|n| (p * n as f32).sin() / n as f32)
                .sum::<f32>()
        } else if matches!(bed, Bed::Hiss) {
            0.086 * random(i)
        } else if matches!(bed, Bed::Pure) {
            0.21 * (TAU * 220. * t).sin()
        } else {
            0.
        };
        [l + kick + bass + tone, r + kick + bass + tone]
    }

    #[derive(Default, Debug)]
    struct Score {
        pitch: f32,
        lead: f32,
        voice: f32,
        vibrato: f32,
        phrases: f32,
        glide: f32,
        vowel: [f32; 4],
        attacks: usize,
    }

    fn exercise(bed: Bed, rate: f32, hz: f32, mix: f32, vibrato: f32, gain: f32) -> Score {
        let mut singer = Singer::new(rate, 19043);
        let mut analyzer = Analyzer::new(rate);
        let mut result = Score::default();
        let mut n = 0;
        let mut counts = [0; 2];
        let mut old = 0.;

        let mut elapsed = 0.;
        let mut peak = 0.;
        let duration = 4.0;
        let mut echoes = vec![0.; (rate * 0.084) as usize];
        let delay1 = (rate * 0.013) as usize;
        let delay2 = (rate * 0.031) as usize;
        let delay3 = (rate * 0.049) as usize;
        let delay4 = (rate * 0.083) as usize;
        for block in 0..(rate * duration / HOP as f32) as usize {
            let sample: [_; HOP] = std::array::from_fn(|j| {
                let i = block * HOP + j;
                let t = i as f32 / rate;
                let pos = t % 1.;
                let root = hz * [1., 1.12246, 1.25992, 1.][(t as usize) % 4];
                let amp = (pos / 0.042).min(1.) * ((0.895 - pos) / 0.059).clamp(0., 1.);
                let level = 0.8 - 0.18 * (TAU * t * 0.81).cos();
                let pitch = root * (vibrato * (TAU * 5.47 * t).sin() / 12.).exp2();

                let open = t % 2. < 1.;
                let vowel = Vowel {
                    open: if open { 0.94 } else { 0.063 },
                    bright: if open { 0.17 } else { 0.76 },
                    size: 0.92 + 0.213 * (hz / 271.).clamp(0., 1.6),
                    air: 0.008,
                };
                let y = if mix > 0. {
                    singer.sample(pitch, vowel) * level * amp * mix
                } else {
                    0.
                };
                let [l, r] = accompaniment(t, i, bed);
                if matches!(bed, Bed::Room) {
                    let n = echoes.len();
                    echoes[i % n] = y;
                    let reflected = |lag| echoes[(i + n - lag) % n];
                    let left = l + 0.85 * y + 0.34 * reflected(delay1) - 0.21 * reflected(delay3);
                    let right = r + 1.10 * y + 0.28 * reflected(delay2) + 0.17 * reflected(delay4);
                    [gain * left, gain * right]
                } else {
                    [gain * (l + y), gain * (r + y)]
                }
            });
            elapsed += HOP as f32 / rate;
            analyzer.push(&sample, elapsed as f64);
            let v = analyzer.music.voice;
            if v.articulation > 0.38 && old < 0.38 {
                result.attacks += 1;
            }
            old = v.articulation;
            let pos = elapsed % 1.;
            if !(0.187..0.82).contains(&pos) || elapsed > 4. {
                continue;
            }
            n += 1;
            // The estimate describes the middle of a trailing 60 ms
            // window with a 10 ms step. Evaluate pitch in cents there.
            let center = elapsed - 0.035;
            let root = hz * [1., 1.12246, 1.25992, 1.][(center as usize) % 4];
            let hz_last = root * (vibrato * (TAU * 5.47 * center).sin() / 12.).exp2();
            let cents = 1200. * (v.hz.max(1.) / hz_last).log2();
            result.pitch += if cents.abs() < 50. { 1. } else { 0. };
            result.voice += v.presence;
            result.lead += v.lead;
            result.vibrato += v.vibrato;
            result.phrases += v.phrase;
            result.glide += v.bend.abs();
            let variant = elapsed as usize % 2;
            result.vowel[variant] += v.opening;
            result.vowel[variant + 2] += v.brilliance;
            counts[variant] += 1;
            peak = f32::max(peak, v.presence);
            if std::env::var_os("DETAIL").is_some() && n % 10 == 0 {
                println!("t={elapsed:.2} true={hz_last:.2} hz={:.2} lead={:.2} voice={:.2} open={:.2} light={:.2} vib={:.2}",v.hz,v.lead,v.presence,v.opening,v.brilliance,v.vibrato);
            }
        }
        for i in 0..4 {
            result.vowel[i] /= counts[i % 2] as f32;
        }
        let num = n as f32;
        result.pitch /= num;
        result.voice /= num;
        result.lead /= num;
        result.vibrato /= num;
        result.phrases /= num;
        result.glide /= num;
        println!("{bed:?} rate={rate} hz={hz} mix={mix:.2} gain={gain:.3} pitch={:.3} lead={:.3} voice={:.3} max={peak:.3} vib={:.3} bend={:.3} phrase={:.3} articulation={} shape={:.2?}",result.pitch,result.lead,result.voice,result.vibrato,result.glide,result.phrases,result.attacks,result.vowel);
        result
    }

    #[test]
    #[ignore = "Rapid syllable attacks at different rates with a competing beat"]
    fn quick_vowels() {
        let rate = 48000.;
        for bed in [Bed::Solo, Bed::Dense, Bed::Room] {
            for period in [0.49, 0.321, 0.245, 0.197, 0.161] {
                let mut leads = Vec::new();
                let mut extra = 0;
                let mut total = 0;
                for root in [137., 203., 297., 421.] {
                    let mut singer = Singer::new(rate, 127731);
                    let mut a = Analyzer::new(rate);
                    let mut echoes = vec![0.; 2880];
                    let mut strikes = Vec::new();
                    let mut last = 0;
                    let mut targets = vec![];
                    let pickup = 0.239;
                    for k in 0..24 {
                        if k == 9 || k == 14 {
                            continue;
                        }
                        targets.push(pickup + period * k as f32);
                    }
                    for n in 0..((0.96 + 24. * period) * rate / HOP as f32) as usize {
                        let signal: [_; HOP] = std::array::from_fn(|j| {
                            let i = n * HOP + j;
                            let t = i as f32 / rate;
                            let k = ((t - pickup) / period).floor() as i32;
                            let position = (t - pickup).rem_euclid(period);
                            let mut y = 0.;
                            if (0..24).contains(&k) && k != 9 && k != 14 {
                                let step = k as usize;
                                let pitch = [0., 2., 5., 3., 3., 2., 0., -2.][step % 8]
                                    + 0.24 * (TAU * 5.3 * t).sin()
                                    - 1.1 * (-62. * position).exp();
                                let vowel = Vowel {
                                    open: [0.92, 0.16, 0.50, 0.72][step % 4],
                                    bright: [0.08, 0.681, 0.349][step % 3],
                                    size: 0.87 + 0.00103 * root,
                                    air: 0.009 + 0.15 * (-58. * position).exp(),
                                };
                                let hz = root * (pitch / 12.).exp2();
                                let a = (position / (0.045_f32.min(0.18 * period))).min(1.);
                                let b = ((0.86 * period - position) / 0.037).clamp(0., 1.);
                                y = (0.193 + 0.071 * random(441 + step))
                                    * singer.sample(hz, vowel)
                                    * a
                                    * b;
                            }
                            let [l, r] = accompaniment(t, i, bed);
                            let q = echoes.len();
                            let room = matches!(bed, Bed::Room);
                            let tail = if room { echoes[i % q] } else { 0. };
                            echoes[i % q] = y * 0.31 + 0.36 * tail;
                            [l + 0.93 * y + tail, r + 1.04 * y + 0.65 * tail]
                        });
                        let stamp = ((n + 1) * HOP) as f32 / rate;
                        a.push(&signal, stamp as f64);
                        let now = a.music.voice.attacks;
                        if now != last {
                            strikes.push(stamp);
                        }
                        last = now;
                    }
                    for t in targets {
                        total += 1;
                        if let Some(k) = strikes
                            .iter()
                            .position(|&hit| hit >= t && hit < t + (period * 0.93).min(0.174))
                        {
                            leads.push(1000. * (strikes.remove(k) - t));
                        }
                    }
                    extra += strikes.len();
                }
                assert!(leads.len() * 100 >= total * 82 && extra <= 9);
                leads.sort_by(f32::total_cmp);
                assert!(leads[leads.len() / 2] <= 89.);
                println!(
                    "vowels={bed:?} dt={period:.3} hit={}/{total} other={extra} median_ms={:.2}",
                    leads.len(),
                    leads.get(leads.len() / 2).copied().unwrap_or(-1.)
                );
            }
        }
    }

    #[test]
    #[ignore = "A wordless four-note exercise through many arrangements"]
    fn listening_lab() {
        for bed in [Bed::Solo, Bed::Chords, Bed::Pulse, Bed::Dense] {
            for hz in [102., 153., 226., 306., 392., 492.] {
                exercise(bed, 48000., hz, 0.253, 0.37, 1.);
            }
        }
        for bed in [
            Bed::Chords,
            Bed::Drums,
            Bed::Dense,
            Bed::Pure,
            Bed::Drone,
            Bed::Hiss,
            Bed::Metal,
        ] {
            exercise(bed, 48000., 196., 0., 0., 1.);
        }
    }

    #[test]
    #[ignore = "Room reflections, pitch and level sweep"]
    fn depth_of_field() {
        for scale in [0.306, 0.214, 0.143, 0.081] {
            for root in [
                91.1, 126.4, 162.1, 183.1, 218.9, 247.4, 288.2, 333.5, 410.2, 537.1,
            ] {
                exercise(Bed::Room, 48000., root, scale, 0.56, 1.);
            }
        }
        for rate in [44100., 48000., 96000., 192000.] {
            for gain in [1., 0.126, 0.0316, 0.00794] {
                exercise(Bed::Dense, rate, 183.1, 0.24, 0.29, gain);
            }
        }
    }

    #[test]
    fn lead_register_timbre_and_vibrato_are_separate() {
        let warm = exercise(Bed::Solo, 44100., 193., 0.25, 0., 1.);
        let wavering = exercise(Bed::Dense, 48000., 193., 0.25, 0.47, 1.);
        let soft = exercise(Bed::Dense, 96000., 193., 0.25, 0.47, 0.008);
        for voice in [&warm, &wavering, &soft] {
            assert!(voice.pitch > 0.88, "{voice:?}");
            assert!(voice.voice > 0.46 && voice.lead > 0.58);
            assert!(voice.vowel[0] > voice.vowel[1] + 0.21);
            assert!(voice.phrases > 0.36);
            assert!((3..=8).contains(&voice.attacks));
        }
        assert!(warm.vibrato < 0.04 && wavering.vibrato > 0.19);
        assert!(wavering.glide > warm.glide + 0.047);
        assert!((wavering.voice - soft.voice).abs() < 0.17);
    }

    #[test]
    fn distinguish_nonvocal_material() {
        for bed in [
            Bed::Hiss,
            Bed::Dense,
            Bed::Pure,
            Bed::Drone,
            Bed::Drums,
            Bed::Metal,
        ] {
            let s = exercise(bed, 48000., 173., 0., 0., 1.);
            assert!(s.voice < 0.16, "{bed:?} {s:?}");
            assert!(s.phrases < 0.13, "{bed:?} {s:?}");
        }
    }

    #[test]
    fn articulation_persists_in_space_then_fades_without_a_stuck_note() {
        let rate = 48000.;
        let mut singer = Singer::new(rate, 1747);
        let mut analyzer = Analyzer::new(rate);
        let (mut first, mut attack, mut presence, mut breath) = (None, None, None, 0.0_f32);
        for block in 0..540 {
            let signal: [_; HOP] = std::array::from_fn(|j| {
                let i = block * HOP + j;
                let x = if block < 113 {
                    0.27 * singer.sample(
                        211.,
                        Vowel {
                            open: 0.8,
                            bright: 0.18,
                            size: 1.,
                            air: 0.,
                        },
                    )
                } else if block < 128 {
                    (random(i) - random(i - 1)) * 0.063
                } else {
                    0.
                };
                [x; 2]
            });
            let t = (block + 1) as f64 * HOP as f64 / rate as f64;
            analyzer.push(&signal, t);
            let m = &analyzer.music;
            let v = m.voice;
            if (v.hz - 211.).abs() < 4. {
                first.get_or_insert(t);
            }
            if v.articulation > 0.35 {
                attack.get_or_insert(t);
            }
            if v.presence > 0.27 {
                presence.get_or_insert(t);
            }
            if block >= 113 {
                breath = breath.max(v.breath);
            }
            if block == 100 {
                assert!(m.pitch_track[0][1] > 0.75);
                assert!(m.pitch_track[m.next][1] > 0.75);
            }
        }
        println!("lead seconds pitch={first:?} attack={attack:?} presence={presence:?} frication={breath:.4}");
        assert!(first.unwrap() < 0.075 && attack.unwrap() < 0.143 && presence.unwrap() < 0.143);
        assert!(breath > 0.053);
        assert_eq!(analyzer.music.pitch_track[0], [0.; 4]);
        assert!(analyzer.music.voice.presence < 0.005 && analyzer.music.voice.phrase < 0.005);
        assert!(analyzer.music.pitch_track.iter().any(|row| row[1] > 0.75));
        for i in 541..965 {
            analyzer.push(&[[0.; 2]; HOP], i as f64 * HOP as f64 / rate as f64);
        }
        assert!(analyzer.music.pitch_track.iter().all(|row| row[1] < 0.005));
    }
}
