//! Fast impact, slower phrase contrast and pitch of sustained sub-bass.
//! Time constants are in seconds, so neither display refresh nor block
//! boundaries set musical timing.
use super::{follow, unit, Pair};

#[derive(Default, Clone, Copy, Debug)]
pub struct Dynamics {
    /// Short-term level relative to this performance's own recent peaks.
    pub level: f32,
    /// Signed phrase-scale emphasis, including fades and crescendos.
    pub swell: f32,
    /// A return of bass or overall level after a quieter interval.
    pub drop: f32,
    /// Current low-register pitch, its reliability and signed glide.
    pub fundamental: f32,
    pub confidence: f32,
    pub glide: f32,
}

pub(super) struct SubPitch {
    scale: f64,
    previous: [Pair; 2],
    block: [f64; 3],
    mean: [f64; 3],
    reference: f32,
}
impl SubPitch {
    pub(super) fn new(rate: f32) -> Self {
        Self {
            scale: (rate as f64 / std::f64::consts::TAU).powi(2),
            previous: Default::default(),
            block: [0.; 3],
            mean: [0.; 3],
            reference: 0.,
        }
    }
    #[inline(always)]
    pub(super) fn tick(&mut self, next: Pair) {
        // For a low sine, the negative second difference is proportional
        // to frequency squared times displacement. Estimate the slope
        // and its residual with both channels independently contributing.
        let [a, b] = self.previous;
        let curvature = ((b - a) + (b - next)) * self.scale;
        self.block[0] += b.norm_sqr();
        self.block[1] += b.re * curvature.re + b.im * curvature.im;
        self.block[2] += curvature.norm_sqr();
        self.previous = [b, next];
    }
    pub(super) fn update(&mut self, out: &mut Dynamics, dt: f32, amount: f32) {
        let w = 1. - (-dt as f64 / 0.024).exp();
        for (m, x) in self.mean.iter_mut().zip(self.block) {
            *m += w * (x - *m);
        }
        self.block = [0.; 3];
        let [power, cross, derivative] = self.mean;
        let freq = (cross.max(0.) / power.max(1e-12)).sqrt() as f32;
        let purity = (cross / (power * derivative).max(1e-24).sqrt()) as f32;
        let certainty = unit((purity - 0.52) * 2.36)
            * unit((freq - 17.) * 0.21)
            * unit((86. - freq) * 0.07)
            * unit((power as f32) * 64000.)
            * unit(1.8 * amount);
        follow(&mut out.confidence, certainty, dt, 0.036, 0.083);
        if certainty > 0.15 {
            if out.fundamental == 0. || out.confidence < 0.039 {
                out.fundamental = freq;
                self.reference = freq;
            }
            let past = self.reference;
            let target = freq.clamp(18., 86.);
            follow(&mut out.fundamental, target, dt, 0.021, 0.021);
            follow(&mut self.reference, target, dt, 0.189, 0.189);
            let bend = (3.61 * ((out.fundamental + 0.01) / (past + 0.01)).log2()).clamp(-1., 1.);
            follow(&mut out.glide, bend * certainty, dt, 0.044, 0.044);
        } else {
            follow(&mut out.glide, 0., dt, 0.081, 0.081);
        }
    }
}

#[derive(Default)]
pub(super) struct Expression {
    loud: f32,
    fast: f32,
    phrase: f32,
    floor: f32,
    potential: f32,
    playing: f32,
    release: f32,
}

impl Expression {
    pub(super) fn update(
        &mut self,
        out: &mut Dynamics,
        dt: f32,
        power: f32,
        bass: f32,
        impact: f32,
    ) {
        follow(&mut self.fast, power, dt, 0.032, 0.145);
        let volume = self.fast.sqrt();
        follow(&mut self.loud, volume, dt, 0.028, 6.74);
        let level = unit(volume / self.loud.max(0.00043));
        follow(&mut out.level, level, dt, 0.019, 0.13);
        let in_use = unit((volume - 0.000022) * 17100.);
        let d = (volume + 0.000012).log2();
        if self.playing < 0.064 {
            self.phrase = d;
        }
        self.playing = (self.playing + dt * in_use).min(3.);
        let contrast = (d - self.phrase).clamp(-2.31, 1.87);
        // Bound the effect of silence on the local reference. A pause
        // cannot increase the gain applied to the next live spectrum.
        self.phrase += (1. - (-dt / 2.681).exp()) * contrast * in_use;
        follow(
            &mut out.swell,
            (0.69 * contrast).tanh() * in_use,
            dt,
            0.239,
            0.364,
        );
        follow(&mut self.floor, bass, dt, 0.137, 0.42);
        self.release = (self.release - dt).max(0.);
        out.drop *= (-dt / 0.784).exp();
        let return_of_bass = unit((bass - self.floor - 0.082) * 2.7);
        let surge = unit(0.901 * contrast - 0.13);
        let chance =
            self.potential * unit(0.22 + 0.88 * impact) * (0.51 * return_of_bass + 0.83 * surge);
        if self.release == 0. && chance > 0.33 {
            out.drop = unit(chance);
            self.release = 1.87;
        } else if self.release > 1.77 {
            out.drop = out.drop.max(unit(chance));
        }
        let lull = unit((0.77 - level) * 1.61) * 0.67 + 0.33 * unit(1. - self.floor * 2.04);
        let gate = unit((self.playing - 1.03) * 0.79);
        follow(&mut self.potential, gate * lull, dt, 0.41, 0.21);
    }
}

#[cfg(test)]
mod tests {
    use crate::analysis::{Analyzer, HOP};
    use crate::rhythm::Rhythm;
    use std::f32::consts::TAU;

    fn series(rate: f32, seconds: f32, mut signal: impl FnMut(f32) -> f32) -> Vec<Rhythm> {
        let mut a = Analyzer::new(rate);
        let n = (seconds * rate) as usize / HOP;
        (0..n)
            .map(|i| {
                let block: [_; HOP] = std::array::from_fn(|k| {
                    let x = signal((i * HOP + k) as f32 / rate);
                    [x, -0.71 * x]
                });
                a.push(&block, ((i + 1) * HOP) as f64 / rate as f64);
                a.music.rhythm
            })
            .collect()
    }

    #[test]
    fn sub_register_and_confidence() {
        for rate in [44100., 48000., 96000., 192000.] {
            for freq in [23.6, 29., 36.7, 44., 58.3, 69., 110., 440.] {
                let rs = series(rate, 0.6, |t| (TAU * t * freq).sin() * 0.173);
                let d = rs.last().unwrap().dynamics;
                println!(
                    "register rate={rate} reference={freq} freq={:.3} confidence={:.2}",
                    d.fundamental, d.confidence
                );
                if freq < 70. {
                    assert!(
                        d.confidence > 0.59 && (d.fundamental - freq).abs() < 0.36,
                        "{d:?}"
                    );
                } else {
                    assert!(d.confidence < 0.15);
                }
            }
        }
    }

    #[test]
    fn glides_and_release() {
        let rs = series(48000., 4.9, |t| {
            if t > 4. {
                return 0.;
            }
            let cycles = if t < 2. {
                28. * t + 7.6 * t * t
            } else {
                86.4 + 58.4 * (t - 2.) - 7.6 * (t - 2.).powi(2)
            };
            (TAU * cycles).sin() * 0.13
        });
        let a = rs[262].dynamics;
        let b = rs[604].dynamics;
        println!("sub rising={a:?} falling={b:?}");
        assert!(a.glide > 0.13 && b.glide < -0.13);
        let quiet = rs.last().unwrap().dynamics;
        assert!(quiet.level < 0.12 && quiet.confidence < 0.01 && quiet.glide.abs() < 0.01);
    }

    #[test]
    fn velocity_and_release_are_level_relative() {
        let velocities = [1., 0.18, 0.51, 0.85, 0.32, 1.];
        for gain in [0.007, 0.74] {
            let rs = series(48000., 3., |t| {
                let k = (t * 2.).floor() as usize;
                let u = t % 0.5;
                let y = (TAU * (43. * u + 1.51 * (1. - (-52. * u).exp()))).sin() * (-14. * u).exp();
                y * gain * velocities[k]
            });
            let peaks: [f32; 6] = std::array::from_fn(|i| {
                rs[i * 24000 / HOP..i * 24000 / HOP + 19]
                    .iter()
                    .map(|v| v.percussion[0])
                    .fold(0., f32::max)
            });
            println!("gain={gain} accent envelope: {peaks:?}");
            assert!(
                peaks[1] < peaks[4]
                    && peaks[4] < peaks[2]
                    && peaks[2] < peaks[3]
                    && peaks[3] < peaks[5],
                "{peaks:?}"
            );
        }
    }

    #[test]
    fn entrance_after_a_break() {
        for gain in [0.0061, 0.71] {
            let rs = series(48000., 10., |t| {
                let pad =
                    (TAU * 271. * t).sin() * if (4.0..6.0).contains(&t) { 0.025 } else { 0.24 };
                let bass = if t >= 6. || t < 4. {
                    0.29 * (TAU * 38. * t).sin()
                } else {
                    0.
                };
                gain * (pad + bass)
            });
            let range = |a: usize, b: usize| &rs[a * 48000 / HOP..b * 48000 / HOP];
            let sustained = range(1, 4)
                .iter()
                .map(|r| r.dynamics.drop)
                .fold(0., f32::max);
            let before = rs[1090].dynamics.swell;
            let crest = range(6, 7)
                .iter()
                .map(|r| r.dynamics.drop)
                .fold(0., f32::max);
            let rise = rs[1240].dynamics.swell;
            println!("section gain={gain} sustained={sustained:.3} before={before:.3} return={crest:.3} rise={rise:.3}");
            assert!(sustained < 0.13 && before < -0.4 && crest > 0.55 && rise > 0.31);
        }
    }
}
