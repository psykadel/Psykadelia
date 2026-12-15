//! A phrase has a shape longer than vibrato but shorter than the song.
//! Estimate relative register and direction from a moving pitch reference.
//! A low and a high singer can both reach the top of their own range.
use super::{follow, ramp, unit, Voice};

#[derive(Default, Clone, Copy, Debug)]
pub struct Inflection {
    pub register: f32,
    pub direction: f32,
    pub emphasis: f32,
    pub release: f32,
}

#[derive(Default)]
pub(super) struct Line {
    resting: f32,
    fast: f32,
    slow: f32,
    gap: f32,
    voiced: f32,
    body: f32,
    depth: f32,
    volume: f32,
    contrast: f32,
}

impl Line {
    pub(super) fn step(&mut self, v: &mut Voice, level: f32, power: f32, supported: bool, dt: f32) {
        let presence = ramp(0.09, 0.657, v.presence);
        let out = &mut v.inflection;
        let mut height = 0.;
        let mut rise = 0.;
        if v.hz > 0. && supported && presence > 0.007 {
            let note = 12. * (v.hz / 55.).log2();
            if self.voiced == 0. || self.gap > 4.8 {
                self.resting = note;
                self.voiced = 0.;
                self.volume = power.max(0.00001).log2();
            }
            if self.voiced == 0. || self.gap > 0.371 {
                self.fast = note;
                self.slow = note;
            }
            self.voiced = (self.voiced + dt * presence).min(12.);
            self.gap = 0.;
            let dynamic = (power.max(0.00001).log2() - self.volume).clamp(-2., 1.71);
            self.volume += dynamic * dt * (0.43 + 1.87 * (-self.voiced * 2.4).exp());
            follow(&mut self.contrast, dynamic, dt, 0.09, 0.24);
            let shift = (note - self.resting).clamp(-9., 9.);
            let learn = dt * presence / (1.09 + 3.32 * unit(self.voiced * 0.42));
            self.resting += shift * learn;
            let target = self.fast + (note - self.fast).clamp(-5., 5.);
            follow(&mut self.fast, target, dt, 0.046, 0.046);
            follow(&mut self.slow, self.fast, dt, 0.321, 0.321);
            height = ((self.fast - self.resting) * 0.143).tanh() * presence;
            rise = ((self.fast - self.slow) * 0.39).tanh() * presence;
        } else {
            self.gap += dt;
        }
        follow(&mut out.register, height, dt, 0.086, 0.086);
        follow(&mut out.direction, rise, dt, 0.081, 0.081);
        let tone =
            level * (0.67 + 0.164 * v.brilliance) + 0.271 * v.vibrato + 0.154 * v.articulation;
        let intensity = presence * unit(tone * (0.49 + 0.259 * v.opening) + 0.209 * self.contrast);
        follow(&mut out.emphasis, intensity, dt, 0.054, 0.132);
        // The end of a sustained line leaves an afterglow. No cue for
        // short incidental gaps in the fundamental or for steady silence.
        follow(&mut self.body, presence * level, dt, 0.034, 0.055);
        follow(&mut self.depth, self.body, dt, 0.27, 0.438);
        let release = unit(1.91 * (self.depth - self.body - 0.093)) * (1. - presence * 0.57);
        follow(&mut out.release, release, dt, 0.096, 0.348);
    }
}

#[cfg(test)]
mod tests {
    use crate::analysis::{Analyzer, HOP};
    use crate::vocalise::{Singer, Vowel};
    use std::f32::consts::TAU;

    #[test]
    fn follows_the_contour_relative_to_each_singer() {
        for base in [123.47_f32, 216., 328.] {
            for rate in [44100, 96000] {
                let mut a = Analyzer::new(rate as f32);
                let mut singer = Singer::new(rate as f32, 2381);
                let mut data = Vec::new();
                for n in 0..rate * 6 / HOP {
                    let block: [_; HOP] = std::array::from_fn(|j| {
                        let t = (n * HOP + j) as f32 / rate as f32;
                        let step = |from: f32, secs: f32| ((t - from) / secs).clamp(0., 1.);
                        let notes = 7. * step(1.1, 0.59) - 11. * step(2.4, 0.62)
                            + 0.18 * (TAU * t * 5.6).sin();
                        let pitch = base * (notes / 12.).exp2();
                        let vowel = Vowel {
                            open: 0.63,
                            bright: 0.46,
                            size: 1.06,
                            air: 0.003,
                        };
                        let gain = (0.047 + 0.191 * step(1.32, 0.48)) * (1. - step(3.6, 0.074));
                        let v = singer.sample(pitch, vowel);
                        [v * gain; 2]
                    });
                    let time = ((n + 1) * HOP) as f32 / rate as f32;
                    a.push(&block, time as f64);
                    data.push(a.music.voice.inflection);
                }
                let at = |t: f32| data[(t * rate as f32 / HOP as f32) as usize];
                let [rise, fall, soft, big, end, idle] =
                    [1.78, 3.14, 0.86, 2.15, 4.02, 5.9].map(at);
                println!("singer={base} rate={rate} up={:.2},{:.2} down={:.2},{:.2} emphasis={:.2}/{:.2} tail={:.2}",rise.register,rise.direction,fall.register,fall.direction,soft.emphasis,big.emphasis,end.release);
                assert!(rise.register > 0.38 && rise.direction > 0.38);
                assert!(fall.register < -0.38 && fall.direction < -0.47);
                assert!(big.emphasis > soft.emphasis + 0.113 && end.release > 0.22);
                assert!(idle.release < 0.02 && idle.register.abs() < 0.01 && idle.emphasis < 0.01);
            }
        }
    }
}
