//! Causal rhythm and timbre features. All state belongs to the analysis worker.
//! Instant accents never wait for a tempo estimate, a second FFT or a future beat.
use rustfft::num_complex::Complex32 as Stereo;
#[path = "percussion.rs"]
mod percussion;
#[path = "tempo.rs"]
mod tempo;
#[path = "transients.rs"]
mod transients;
use tempo::Pulse;
#[path = "expression.rs"]
mod expression;
pub use expression::Dynamics;
#[path = "groove.rs"]
mod groove;
pub use groove::Groove;

#[derive(Default, Clone, Copy, Debug)]
pub struct Rhythm {
    pub dynamics: Dynamics,
    pub groove: Groove,
    pub sub: f32,
    pub body: f32,
    pub air: f32,
    pub kick: f32,
    /// Visual bass attack and its evolving velocity, including masked hits.
    pub impact: f32,
    pub impact_peak: f32,
    pub snap: f32,
    pub glitter: f32,
    /// Low drum, broadband crack and treble strikes. One observation per
    /// performed accent, plus their separately decaying envelopes.
    pub strikes: [f32; 3],
    pub percussion: [f32; 3],
    /// Independent placement of each attack, -1 left to +1 right.
    pub placement: [f32; 3],
    /// Energy centre of the most recent treble attack in log spectrum space.
    pub glint: f32,
    pub width: f32,
    pub pan: f32,
    pub bpm: f32,
    pub phase: f32,
    pub lock: f32,
    pub pattern: f32,
    pub turn: f32,
    pub life: f32,
    pub travel: f32,
    pub phrase: f32,
}

// Each complex number packs left/right, without summing away out-of-phase bass.
// Transposed direct form II in f64 keeps the 19 Hz corner stable at 192 kHz.
type Pair = rustfft::num_complex::Complex64;
struct Filter {
    b0: f64,
    b1: f64,
    a1: f64,
    a2: f64,
    u: Pair,
    v: Pair,
}
impl Filter {
    fn new(rate: f32, hz: f32, q: f64, high: bool) -> Self {
        let omega = std::f64::consts::TAU * (hz.min(0.44 * rate) / rate) as f64;
        let (s, c) = omega.sin_cos();
        let a = s / (2.0 * q);
        let norm = 1.0 / (1.0 + a);
        let b0 = if high { 1. + c } else { 1. - c } * 0.5 * norm;
        Self {
            b0,
            b1: if high { -2. } else { 2. } * b0,
            a1: -2. * c * norm,
            a2: (1. - a) * norm,
            u: Pair::default(),
            v: Pair::default(),
        }
    }
    #[inline(always)]
    fn tick(&mut self, x: Pair) -> Pair {
        let bx = x * self.b0;
        let y = bx + self.u;
        self.u = x * self.b1 - y * self.a1 + self.v;
        self.v = bx - y * self.a2;
        y
    }
}

fn follow(y: &mut f32, x: f32, dt: f32, up: f32, down: f32) {
    let tau = if x > *y { up } else { down };
    *y = x + (*y - x) * (-dt / tau).exp();
}
fn unit(x: f32) -> f32 {
    x.clamp(0., 1.)
}
#[derive(Default)]
struct Envelope {
    power: f32,
    bed: f32,
    peak: f32,
    age: f32,
    pulse: f32,
}
impl Envelope {
    fn process(&mut self, value: f32, dt: f32, i: usize) -> f32 {
        let rms = value.sqrt();
        let floor = [0.00046, 0.00049, 0.00036, 0.000087][i];
        let hold = [0.17, 0.13, 0.105, 0.077][i];
        follow(&mut self.peak, rms, dt, 0.009, 3.2);
        let reference = self.peak.max(floor);
        let transient = unit((rms - self.bed * 1.53) / (reference * 0.62 + 0.05 * floor));
        follow(&mut self.bed, rms, dt, 0.015, 0.092);
        follow(
            &mut self.power,
            value,
            dt,
            if i == 0 { 0.033 } else { 0.016 },
            hold * 0.65,
        );
        let level = unit(1.12 * self.power.sqrt() / reference);
        self.age += dt;
        self.pulse *= (-dt / hold).exp();
        if transient > 0.18 && self.age > hold * 0.86 {
            self.age = 0.;
        }
        if self.age < 0.032 {
            self.pulse = self.pulse.max(transient);
        }
        level
    }
}

pub struct Listener {
    cut: Filter,
    sub1: Filter,
    sub2: Filter,
    bass1: Filter,
    bass2: Filter,
    punch: Filter,
    narrow: Envelope,
    expression: expression::Expression,
    sub_pitch: expression::SubPitch,
    high: Filter,
    crack_high: Filter,
    crack_low: Filter,
    residual: percussion::BassResidual,
    kit: percussion::Kit,
    detail: transients::Detail,
    attack_power: [f32; 4],
    envelopes: [Envelope; 4],
    average: [f32; 4],
    pulse: Pulse,
    phrasing: groove::Phrasing,
    short: [f32; 12],
    long: [f32; 12],
    travel: f64,
    phrase: f64,
}
impl Listener {
    pub(crate) fn resume_motion(&mut self, previous: &Self) {
        self.travel = previous.travel;
        self.phrase = previous.phrase;
    }

    pub fn new(rate: f32) -> Self {
        let q = std::f64::consts::FRAC_1_SQRT_2;
        Self {
            cut: Filter::new(rate, 19., q, true),
            sub1: Filter::new(rate, 68., 0.541196, false),
            sub2: Filter::new(rate, 68., 1.306563, false),
            bass1: Filter::new(rate, 74., q, true),
            bass2: Filter::new(rate, 181., q, false),
            punch: Filter::new(rate, 77., q, true),
            narrow: Envelope::default(),
            expression: Default::default(),
            sub_pitch: expression::SubPitch::new(rate),
            high: Filter::new(rate, 4210., q, true),
            crack_high: Filter::new(rate, 820., q, true),
            crack_low: Filter::new(rate, 3470., q, false),
            residual: percussion::BassResidual::new(rate),
            kit: percussion::Kit::default(),
            detail: transients::Detail::new(rate),
            attack_power: [0.; 4],
            envelopes: Default::default(),
            average: [0.; 4],
            pulse: Pulse::new(),
            phrasing: Default::default(),
            short: [0.; 12],
            long: [0.; 12],
            travel: 0.,
            phrase: 0.,
        }
    }

    pub fn step(
        &mut self,
        block: &[Stereo],
        spectrum: &[f32; 128],
        harmony: &crate::harmony::Harmony,
        dt: f32,
        r: &mut Rhythm,
    ) {
        let mut sum = [0.; 4];
        let mut middle = 0.;
        let mut strike = 0.;
        let mut l = 0.;
        let mut side = 0.;
        let mut left = [0_f32; 3];
        for &s in block {
            let x = Pair::new(s.re as f64, s.im as f64);
            let dc = self.cut.tick(x);
            let sub = self.sub2.tick(self.sub1.tick(dc));
            self.sub_pitch.tick(sub);
            let bass = self.bass2.tick(self.bass1.tick(x));
            self.residual.push(bass);
            strike += self.punch.tick(bass).norm_sqr() as f32;
            let high = self.high.tick(x);
            let crack = self.crack_low.tick(self.crack_high.tick(x));
            left[0] += (bass.re * bass.re + sub.re * sub.re) as f32;
            left[1] += (crack.re * crack.re) as f32;
            left[2] += (high.re * high.re) as f32;
            middle += crack.norm_sqr() as f32;
            sum[0] += sub.norm_sqr() as f32;
            sum[1] += bass.norm_sqr() as f32;
            sum[2] += s.norm_sqr();
            sum[3] += high.norm_sqr() as f32;
            l += s.re * s.re;
            side += (s.re - s.im).powi(2);
        }
        let norm = 0.5 / block.len() as f32;
        let mut levels = [0.; 4];
        for j in 0..4 {
            follow(&mut self.average[j], sum[j] * norm, dt, 0.043, 0.043);
            levels[j] = self.envelopes[j].process(sum[j] * norm, dt, j);
        }
        let [sub, body, full, air] = levels;
        let rms = (sum[2] * norm).sqrt();
        let gate = unit((rms - 0.000025) * 5200.);
        let active = unit((rms * 61.).sqrt()) * gate;
        follow(&mut r.life, active, dt, 0.051, 0.46);
        follow(
            &mut r.width,
            (side / (2. * sum[2] + 0.00001)).sqrt() * gate,
            dt,
            0.072,
            0.32,
        );
        follow(
            &mut r.pan,
            (sum[2] - 2. * l) / (sum[2] + 0.00001),
            dt,
            0.11,
            0.11,
        );
        let powers = [sum[0] + sum[1], middle, sum[3]];
        for (i, placement) in r.placement.iter_mut().enumerate() {
            *placement = ((powers[i] - 2. * left[i]) / (powers[i] + 1e-8)).clamp(-1., 1.);
        }
        let fraction = |i: usize| unit((sum[i] / (sum[2] + 0.000001)).sqrt());
        let floor = unit(2.15 * fraction(0));
        let weight = unit(1.85 * fraction(1));
        let shimmer = unit(4.2 * fraction(3));
        // Use the same integration length for the frequency ratios, even
        // when one hop is much shorter than one cycle of a bass note.
        let ratio = |i: usize| unit((self.average[i] / (self.average[2] + 1e-8)).sqrt());
        let sub_mix = unit((ratio(0) - 0.072) * 1.94);
        let body_mix = unit((ratio(1) - 0.06) * 1.82) * (1. - 0.81 * sub_mix * unit(ratio(0)));
        follow(&mut r.sub, sub * sub_mix, dt, 0.014, 0.14);
        follow(&mut r.body, body * body_mix, dt, 0.014, 0.12);
        follow(&mut r.air, air * shimmer, dt, 0.007, 0.09);
        // Suppress midrange drum leakage into the low-pass. A snare has
        // real bass content, but its attack usually carries much more
        // energy in the two brighter bands than in the punch band.
        let upper = 0.77 * sum[3] + 1.58 * middle;
        let attack = [sum[1], upper, strike, sum[0]];
        for (p, v) in self.attack_power.iter_mut().zip(attack) {
            follow(p, v * norm, dt, 0.0054, 0.014);
        }
        let authority = |lane: usize, threshold: f32| {
            unit(
                2.31 * ((self.attack_power[lane] / (self.attack_power[1] + 1e-11)).sqrt()
                    - threshold),
            )
        };
        // Deep sustained notes can mask the next kick, or even cancel it
        // momentarily. A second high-pass on the punch band finds the
        // attack above that drone, in parallel with the direct onset.
        self.narrow.process(strike * norm, dt, 1);
        // As a broadband hit decays its low tail can outlast the bright
        // edge. Taper the tail so it cannot manufacture a second drum.
        let hit = |band: &Envelope| band.pulse * unit((0.033 - band.age) / 0.015);
        let e = &self.envelopes;
        let lower = hit(&e[0]) * floor;
        let punch = hit(&self.narrow) * unit(3.63 * (strike * norm).sqrt() / (rms + 0.000016));
        let overlap = 1. - 0.81 * unit(1.76 * r.sub) * (1. - authority(2, 0.43));
        let low = lower.max(hit(&e[1]) * weight) * authority(0, 0.51) * overlap;
        let impact = low.max(0.86 * punch * authority(2, 0.65));
        r.kick = impact.max(r.kick * (-dt / 0.129).exp());
        r.snap = e[2].pulse * unit(3. * full);
        r.glitter = (e[3].pulse * shimmer).max(r.glitter * (-dt / 0.075).exp());
        let bass_level = self.attack_power[0].sqrt();
        let support = self.residual.accent(
            dt,
            bass_level,
            self.attack_power[1].sqrt(),
            e[2].peak,
            self.average[1].sqrt(),
            self.average[2].sqrt(),
        );
        // A held sub note under a snare can sound like a second drum.
        // Look for new sub energy or a strong low component below the
        // narrower punch band. Both reuse the existing stereo filters.
        let sub_rise =
            unit((self.attack_power[3].sqrt() / (self.average[0].sqrt() + 0.00008) - 1.24) * 5.);
        let strength = unit((bass_level / (e[2].peak + 0.0001) - 0.20) * 4.);
        let low_share =
            unit((0.91 - self.attack_power[2].sqrt() / (bass_level + 0.00001)) * 12.) * strength;
        let depth = authority(0, 1.39).max(authority(3, 0.225).sqrt() * low_share.max(sub_rise));
        // A kick just behind the snare may share its onset envelope.
        // Require a new rise above both the recent bass and the high bands.
        let bass_rise = unit((bass_level / (self.average[1].sqrt() + 0.0001) - 1.24) * 4.);
        let pickup = bass_rise * strength * authority(0, 1.68);
        let accents = self.kit.step(
            dt,
            rms,
            [bass_level, (middle * norm).sqrt(), (sum[3] * norm).sqrt()],
            percussion::BassAttack {
                onset: impact.max(support),
                depth,
                pickup,
            },
            r,
        );
        self.pulse.process(dt, accents, r);
        self.phrasing.update(r, dt, &self.pulse, harmony);
        self.detail.step(block, dt, rms, r);
        self.sub_pitch.update(&mut r.dynamics, dt, sub_mix);
        self.expression.update(
            &mut r.dynamics,
            dt,
            sum[2] * norm,
            r.sub.max(0.53 * r.body),
            r.kick.max(0.6 * r.snap),
        );

        // Compare a short colour spectrum to its own moving baseline. A new
        // chord or a drop can turn the choreography even without a strict beat.
        let mut change = 0.;
        let mut mass = 0.;
        for (k, slice) in spectrum[8..].chunks_exact(10).enumerate() {
            let level = slice.iter().sum::<f32>() * 0.1;
            follow(&mut self.short[k], level, dt, 0.082, 0.22);
            follow(&mut self.long[k], level, dt, 1.85, 2.34);
            change += (self.short[k] - self.long[k]).abs();
            mass += self.short[k] + self.long[k];
        }
        let novelty = unit((change / (0.24 + mass) - 0.093) * 2.8) * r.life;
        follow(&mut r.turn, novelty, dt, 0.22, 0.69);
        let live = r.life as f64;
        let pace = 1. + r.lock * (r.bpm / 120. - 1.);
        self.travel += dt as f64
            * live
            * (0.48 * pace + 0.50 * r.sub + 0.95 * r.kick + 0.29 * r.turn + 0.21 * r.glitter)
                as f64;
        self.phrase += dt as f64
            * live
            * (pace * (0.69 + 0.29 * r.pattern) + 0.29 * r.turn + 0.65 * r.kick + 0.29 * r.body)
                as f64;
        r.travel = self.travel as f32;
        r.phrase = self.phrase as f32;
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::analysis::{Analyzer, HOP};
    use std::f32::consts::TAU;

    #[test]
    fn stage_and_spectral_positions_agree() {
        for balance in [-1.0_f32, 1.] {
            let mut a = Analyzer::new(48000.);
            let r = feed(&mut a, 48000., 0.73, |t| {
                let v = (TAU * 330. * t).sin() * 0.13;
                [v * (1. - balance), v * (1. + balance)]
            });
            assert!(
                (r.pan - balance).abs() < 0.025,
                "expected {balance}, got {}",
                r.pan
            );
            let peak = a
                .music
                .spectrum
                .iter()
                .enumerate()
                .max_by(|a, b| a.1.total_cmp(b.1))
                .unwrap()
                .0;
            assert!((r.pan - a.music.bands[peak].pan).abs() < 0.033);
        }
    }

    fn feed<F: Fn(f32) -> [f32; 2]>(a: &mut Analyzer, rate: f32, seconds: f32, f: F) -> Rhythm {
        let end = (rate * seconds) as usize / HOP;
        for i in 0..end {
            let block: [_; HOP] = std::array::from_fn(|k| f((i * HOP + k) as f32 / rate));
            a.push(&block, (i + 1) as f64 * HOP as f64 / rate as f64);
        }
        a.music.rhythm
    }

    #[test]
    fn treble_front_keeps_the_pitch_of_each_attack() {
        for rate in [44100., 48000., 96000., 192000.] {
            let mut a = Analyzer::new(rate);
            for hz in [7150., 12650.] {
                feed(&mut a, rate, 0.11, |_| [0.; 2]);
                feed(&mut a, rate, 0.036, |t| {
                    let p = 0.31 * (TAU * hz * t).sin() * (-62. * t).exp();
                    [p, -p]
                });
                let position = a.music.journey.movement.glint[0];
                let measured = 32. * (18000_f32 / 32.).powf(position);
                assert!(
                    (measured - hz).abs() < 360.,
                    "rate={rate} wanted {hz} got {measured}"
                );
            }
            let prev = a.music.journey.movement.glint[1];
            assert!((32. * (18000_f32 / 32.).powf(prev) - 7150.).abs() < 360.);
        }
    }

    #[test]
    fn separate_high_attacks_over_a_sustained_bass() {
        // The treble signal cancels in a mono sum. Shift both onsets away
        // from hop boundaries, and keep the low tone playing throughout.
        for rate in [44100., 48000., 88200., 96000., 192000.] {
            let mut listener = Analyzer::new(rate);
            let mut events: [Vec<f32>; 3] = Default::default();
            let mut seed = 0x4174a93u32;
            let mut prev = 0.;
            for k in 0..(rate as usize * 2 / HOP) {
                let input: [_; HOP] = std::array::from_fn(|j| {
                    let t = (k * HOP + j) as f32 / rate;
                    seed ^= seed << 13;
                    seed ^= seed >> 17;
                    seed ^= seed << 5;
                    let noise = (seed >> 8) as f32 / 8388608. - 1.;
                    let tone = 0.23 * (t * 8.).min(1.) * (TAU * 36.7 * t).sin();
                    let since = t - 0.6537;
                    let hat = if since >= 0. {
                        0.12 * (noise - prev) * (-53. * since).exp()
                    } else {
                        0.
                    };
                    prev = noise;
                    let crack = t - 1.3185;
                    let snare = if crack >= 0. {
                        0.17 * noise * (-26. * crack).exp()
                    } else {
                        0.
                    };
                    [tone + hat + snare, tone - hat - snare]
                });
                let time = (k + 1) as f32 * HOP as f32 / rate;
                listener.push(&input, time as f64);
                if time > 0.21 {
                    for (lane, power) in events.iter_mut().zip(listener.music.rhythm.strikes) {
                        if power > 0. {
                            lane.push(time);
                        }
                    }
                }
            }
            let [low, mid, high] = &events;
            assert!(low.is_empty(), "false bass attack at {rate}: {events:?}");
            assert!(
                mid.len() == 1 && (1.3185..1.335).contains(&mid[0]),
                "crack at {rate}: {events:?}"
            );
            assert!(
                !high.is_empty() && (0.6537..0.667).contains(&high[0]),
                "treble at {rate}: {events:?}"
            );
        }
    }

    #[test]
    fn isolated_bands() {
        for rate in [44100., 48000., 96000.] {
            for freq in [29., 44., 58., 110., 220., 700., 7500.] {
                let mut a = Analyzer::new(rate);
                let r = feed(&mut a, rate, 3., |t| {
                    let s = 0.29 * (TAU * freq * t).sin();
                    [s, -s]
                });
                println!("sample_rate={rate} hz={freq} sub={:.3} body={:.3} air={:.3} lock={:.2} width={:.2} kick={:.2}",r.sub,r.body,r.air,r.lock,r.width,r.kick);
                assert!(r.width > 0.95);
                if freq < 60. {
                    assert!(r.sub > 0.52);
                }
                if freq >= 110. {
                    assert!(r.sub < 0.22);
                }
                if freq >= 700. {
                    assert!(r.body < 0.21);
                }
                if freq > 7000. {
                    assert!(r.air > 0.7);
                }
                assert!(
                    r.lock < 0.16 && r.kick < 0.1,
                    "steady tone registered as beats"
                );
            }
        }
    }

    fn groove(t: f32, bpm: f32, complex: bool) -> [f32; 2] {
        let beat = t * bpm / 60.;
        let n = beat.floor() as i32;
        let dt = beat.fract() * 60. / bpm;
        let kick =
            0.61 * (TAU * (42. * dt + 1.3 * (1. - (-46. * dt).exp()))).sin() * (-13. * dt).exp();
        let back = if n % 2 == 1 {
            0.085 * (TAU * 231. * dt).sin() * (-9. * dt).exp()
        } else {
            0.
        };
        let hat_t = (beat * 4.).fract() * 15. / bpm;
        let hat = (TAU * 7352. * hat_t).sin() * (-68. * hat_t).exp() * 0.07;
        let chord = 0.061 * ((TAU * 261.63 * t).sin() + 0.53 * (TAU * 392. * t).sin());
        let x = if complex {
            chord + back + hat + if n % 8 == 5 { 0. } else { kick }
        } else {
            kick
        };
        [x, x]
    }
    #[test]
    fn tempo_and_pattern() {
        for bpm in [75., 90., 103., 119., 128., 146., 172.] {
            for complex in [false, true] {
                let rate = 48000.;
                let mut a = Analyzer::new(rate);
                let r = feed(&mut a, rate, 9., |t| groove(t, bpm, complex));
                let phase = (r.phase - 9. * bpm / 60. + 0.5).rem_euclid(1.) - 0.5;
                println!("bpm={bpm} complex={complex} estimate={:.1} phase_error={phase:.3} lock={:.2} pattern={:.2}",r.bpm,r.lock,r.pattern);
                assert!(
                    (r.bpm - bpm).abs() < 2.5
                        && r.lock > 0.38
                        && phase.abs() < 0.13
                        && r.pattern > 0.35
                );
            }
        }
    }
    #[test]
    fn adaptation_and_rest() {
        let mut a = Analyzer::new(48000.);
        for bpm in [124., 90., 155.] {
            let r = feed(&mut a, 48000., 9., |t| groove(t, bpm, true));
            println!(
                "new tempo {bpm} estimate={:.2} confidence={:.2}",
                r.bpm, r.lock
            );
            assert!((r.bpm - bpm).abs() < 2.5 && r.lock > 0.43);
        }
        let quiet = feed(&mut a, 48000., 4., |_| [0., 0.]);
        assert!(
            quiet.life < 0.001 && quiet.pattern < 0.02 && quiet.lock < 0.02 && quiet.kick < 0.01
        );
    }
    #[test]
    fn first_impact() {
        for hz in [38., 87., 550., 7900.] {
            let mut a = Analyzer::new(48000.);
            feed(&mut a, 48000., 0.4, |_| [0., 0.]);
            let mut onset = 0;
            for i in 0..8 {
                let block: [_; HOP] = std::array::from_fn(|k| {
                    [0.14 * (TAU * hz * (i * HOP + k) as f32 / 48000.).sin(); 2]
                });
                a.push(&block, (i + 1) as f64 * HOP as f64 / 48000.);
                let r = a.music.rhythm;
                let v = if hz < 150. {
                    r.kick
                } else if hz > 4000. {
                    r.glitter
                } else {
                    r.snap
                };
                if v > 0.2 && onset == 0 {
                    onset = i + 1;
                }
            }
            println!(
                "tone {hz} Hz, first accent after {:.2} ms",
                onset as f32 * HOP as f32 / 48.
            );
            assert!(onset > 0 && onset <= 4);
        }
    }
}

#[cfg(test)]
mod resilience {
    use crate::analysis::{Analyzer, HOP};
    use std::f32::consts::TAU;

    fn noise(i: usize) -> f32 {
        let seed = (i as u32).wrapping_mul(2654435761);
        ((seed ^ (seed >> 16)).wrapping_mul(2246822519) >> 8) as f32 / 8388608. - 1.
    }

    #[test]
    fn no_rhythm_in_noise_or_steady_chords() {
        for rate in [44100., 48000., 96000.] {
            for ambience in [true, false] {
                let mut a = Analyzer::new(rate);
                let mut certainty = 0.;
                let mut count = 0;
                for i in 0..(rate * 8.) as usize / HOP {
                    let x: [_; HOP] = std::array::from_fn(|k| {
                        let n = HOP * i + k;
                        let phase = TAU * n as f32 / rate;
                        if ambience {
                            [noise(n) * 0.23, noise(n + 3161) * 0.21]
                        } else {
                            let x = (phase * 86.9).sin()
                                + (phase * 129.7).sin()
                                + (phase * 219.7).sin();
                            [x * 0.036, x * 0.049]
                        }
                    });
                    a.push(&x, (i + 1) as f64 * HOP as f64 / rate as f64);
                    if i * HOP > (rate * 3.) as usize {
                        count += 1;
                        certainty += a.music.rhythm.lock;
                    }
                }
                println!(
                    "steady input rate {rate} noise={ambience} mean beat confidence {:.3}",
                    certainty / count as f32
                );
                assert!(certainty / (count as f32) < 0.19);
            }
        }
    }

    #[test]
    fn swung_subdivisions_compressed_drums_at_different_levels() {
        for level in [0.015, 0.91] {
            let bpm = 107.0;
            let rate = 44100.;
            let mut a = Analyzer::new(rate);
            for i in 0..(rate * 10.) as usize / HOP {
                let x: [_; HOP] = std::array::from_fn(|k| {
                    let n = i * HOP + k;
                    let t = n as f32 / rate;
                    let q = t * bpm / 60.;
                    let at = q.fract();
                    let beat = at * 60. / bpm;
                    let tap = if at > 0.608 { at - 0.608 } else { at };
                    let kick = 0.84
                        * (-14. * beat).exp()
                        * (TAU * (48. * beat + 1.34 * (1. - (-54. * beat).exp()))).sin();
                    let clicks = 0.31 * (-26. * tap).exp() * noise(n);
                    let pad = 0.11 * (TAU * 196. * t).sin() + 0.07 * (TAU * 313. * t).sin();
                    [
                        (1.91 * (kick + clicks + pad)).tanh() * level,
                        (1.91 * (kick - clicks + pad)).tanh() * level,
                    ]
                });
                a.push(&x, (i + 1) as f64 * HOP as f64 / rate as f64);
            }
            let r = a.music.rhythm;
            println!(
                "swing level={level}, estimate {:.2} bpm, confidence {:.3}, repeat {:.3}",
                r.bpm, r.lock, r.pattern
            );
            assert!((r.bpm - bpm).abs() < 2. && r.lock > 0.5 && r.pattern > 0.35);
        }
    }
}

#[cfg(test)]
#[path = "rhythm_lab.rs"]
mod lab;
