//! Choreography at the time scale of a stroke, a beat and a bar.
//! Keep these envelopes in audio time. Even an attack that begins and
//! finishes between display frames should leave a trail in the cloth.
use super::{smooth, unit, Journey, Rhythm};
use std::f32::consts::TAU;

#[derive(Clone, Copy, Debug, Default)]
pub struct Movement {
    /// For each of the three registers, first ages and then velocities.
    pub marks: [[f32; 4]; 6],
    pub side: [[f32; 4]; 3],
    pub glint: [f32; 4],
    /// Horizontal and vertical sway, bass deflection and shift in perspective.
    pub pose: [f32; 4],
    /// Sub register, sub glide, arrival after a lull, and rolling subdivision.
    pub tone: [f32; 4],
    /// Continuous rotations in beats, swung beats, accent groups and confidence.
    pub wheel: [f32; 4],
}

// A new best estimate can be half a beat away from the old one. Never
// teleport or reverse a rotating object when that happens. Pull the phase
// into alignment by changing *speed*, with a separate limit on each axis.
// Rotations in the shaders divide 384 exactly, so the wrap is invisible.
const CYCLE: f64 = 384.;
#[derive(Default)]
struct Arbor(f64);
impl Arbor {
    fn run(&mut self, phase: f32, rate: f32, dt: f32, weight: f32, stiffness: f32) -> f32 {
        let distance = rate * dt;
        let residual = (phase - self.0.fract() as f32 - distance + 0.5).rem_euclid(1.) - 0.5;
        let correction = residual * weight * (1. - (-dt * stiffness).exp());
        let delta = distance + correction.clamp(-0.61 * distance, 0.69 * distance);
        self.0 = (self.0 + delta as f64).rem_euclid(CYCLE);
        self.0 as f32
    }
}
#[derive(Default)]
struct Mechanism {
    beat: Arbor,
    group: Arbor,
    offbeat: f32,
    trust: f32,
}
impl Mechanism {
    fn advance(&mut self, r: &Rhythm, dt: f32) -> [f32; 4] {
        let g = r.groove;
        let locked = unit((r.lock - 0.144) * 2.71);
        let light = unit(r.life * 2.91);
        let steady = 0.637 + 0.29 * r.body + 0.58 * r.sub + 0.52 * r.turn + 0.34 * r.glitter;
        let measured = (r.bpm / 60.).clamp(0.63, 3.63);
        let hz = (steady + locked * (measured - steady)) * light;
        let beat = self.beat.run(r.phase, hz, dt, locked, 11.53);
        let count = if g.beats >= 2 { g.beats as f32 } else { 4. };
        let group = self.group.run(
            (g.index as f32 + r.phase) / count,
            hz / count,
            dt,
            locked * unit(2.21 * g.certainty),
            5.91,
        );
        smooth(&mut self.trust, locked, dt, 0.071);
        smooth(&mut self.offbeat, self.trust * g.swing, dt * light, 0.61);
        let swing = 0.5 + 0.155 * self.offbeat;
        let f = beat.fract();
        let lilt = if f < swing {
            0.5 * f / swing
        } else {
            1. - 0.5 * (1. - f) / (1. - swing)
        };
        [beat, beat.floor() + lilt, group, self.trust]
    }
}

#[derive(Default)]
pub(super) struct Dancer {
    active: bool,
    bar: f32,
    momentum: f32,
    wave: f32,
    lift: f32,
    last_snap: f32,
    mechanism: Mechanism,
}
impl Dancer {
    pub(super) fn step(&mut self, r: &Rhythm, dt: f32, j: &mut Journey) -> (bool, bool) {
        if !self.active {
            self.active = true;
            j.ripples = [8.; 4];
            for lane in j.movement.marks.chunks_exact_mut(2) {
                lane[0] = [8.; 4];
            }
        }
        let m = &mut j.movement;
        m.wheel = self.mechanism.advance(r, dt);
        if r.strikes[2] > 0. {
            m.glint.rotate_right(1);
            m.glint[0] = if r.glint > 0. { r.glint } else { 0.861 };
        }
        for (i, lane) in m.marks.chunks_exact_mut(2).enumerate() {
            for age in &mut lane[0] {
                *age = (*age + dt).min(8.);
            }
            let (strike, peak) = if i == 0 {
                (r.impact, r.impact_peak)
            } else {
                (r.strikes[i], r.percussion[i])
            };
            // Late peaks brighten the same event without changing its origin.
            if strike > 0. {
                lane[0].rotate_right(1);
                lane[1].rotate_right(1);
                m.side[i].rotate_right(1);
                lane[0][0] = 0.;
                lane[1][0] = peak;
                m.side[i][0] = r.placement[i];
            } else if lane[0][0] < 0.033 {
                lane[1][0] = lane[1][0].max(peak);
                smooth(&mut m.side[i][0], r.placement[i], dt, 0.011);
            }
        }

        let on = r.strikes[0] > 0.;
        let snare = r.strikes[1] > 0.;
        let accent = snare || ((r.snap - self.last_snap) > 0.27 && r.snap > 0.53);
        self.last_snap = r.snap;
        let [low, drum, _] = r.percussion;
        // The lens carries a larger, slower echo of the individual marks.
        // Keep its waves more sparsely spaced than the per-lane strikes.
        for age in &mut j.ripples {
            *age = (*age + dt).min(8.);
        }
        if (on || accent) && j.ripples[0] > 0.134 {
            j.ripples.rotate_right(1);
            j.weights.rotate_right(1);
            j.ripples[0] = 0.;
            j.weights[0] = if on {
                0.26 + 0.74 * low
            } else {
                0.39 * drum.max(0.71 * r.snap)
            };
        } else if j.ripples[0] < 0.04 {
            j.weights[0] = j.weights[0].max(low).max(0.39 * drum);
        }
        // Damped acceleration keeps a snappy impact from moving the camera
        // several percent in a single display frame.
        let attack = unit(low * 1.23 + drum * 0.23 + r.kick * 0.07);
        self.momentum += (attack - j.depth) * dt * 283.;
        self.momentum *= (-dt * 25.8).exp();
        j.depth = unit(j.depth + dt * self.momentum);

        let d = r.dynamics;
        let g = r.groove;
        let sub_note = (d.fundamental.max(18.) / 42.).log2().clamp(-1., 1.);
        smooth(&mut m.tone[0], sub_note * d.confidence, dt, 0.074);
        smooth(&mut m.tone[1], d.glide, dt, 0.051);
        smooth(&mut m.tone[2], d.drop, dt, 0.074);
        // The weak half of a swung pair comes later than halfway. Bend a
        // continuous clock around that arrival without wrapping the pose.
        // No lights or impacts are ever triggered by the predicted pulse.
        let split = 0.5 + 0.155 * g.swing;
        let u = if r.phase < split {
            0.5 * r.phase / split
        } else {
            1. - 0.5 * (1. - r.phase) / (1. - split)
        };
        let sway = (g.index as f32 + u) / g.beats.max(1) as f32;
        let lock = r.lock * unit(2.4 * r.life);
        smooth(&mut self.bar, (TAU * sway).sin() * g.certainty, dt, 0.112);
        smooth(&mut self.wave, (TAU * u).sin() * lock, dt, 0.078);
        smooth(&mut self.lift, (TAU * u).cos() * lock, dt, 0.093);
        let lilt = 0.29 * g.swing + 0.21 * g.syncopation + 0.21 * g.fill;
        m.pose[0] = self.bar + self.wave * lilt;
        m.pose[1] = self.lift * (0.37 + lilt);
        m.pose[2] = m.tone[0] * 0.61 + 0.69 * m.tone[1];
        m.tone[3] = self.wave;
        let reach = (0.17 * (d.level - 0.44) + 0.73 * d.swell) * r.life + m.tone[2];
        smooth(&mut m.pose[3], reach, dt, 0.141);
        (on, accent)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::analysis::{Analyzer, HOP};

    #[test]
    fn mechanisms_keep_turning_when_tempo_is_revised() {
        let mut m = Mechanism::default();
        let mut r = Rhythm {
            bpm: 64.,
            lock: 1.,
            life: 1.,
            ..Default::default()
        };
        r.groove.beats = 4;
        r.groove.certainty = 1.;
        let dt = 256. / 48000.;
        let mut last = [0.; 4];
        let mut wraps = 0;
        for k in 0..67000 {
            if k % 1331 == 0 {
                r.bpm = [52., 179.3, 91., 123., 72.6, 148.1][(k / 1331) % 6];
                r.phase = (r.phase + 0.481).fract();
                r.groove.beats = [3, 4, 6, 5][(k / 1331) % 4];
                r.groove.swing = if k % 2 == 0 { 1. } else { 0. };
            }
            r.phase += r.bpm / 60. * dt;
            if r.phase >= 1. {
                r.phase -= 1.;
                r.groove.index = (r.groove.index + 1) % r.groove.beats;
            }
            let now = m.advance(&r, dt);
            for j in 0..3 {
                let dx = now[j] - last[j];
                let delta = if dx < -192. { dx + 384. } else { dx };
                assert!(
                    (0.0..0.057).contains(&delta),
                    "axis={j} step={k} delta={delta}"
                );
            }
            if now[0] < last[0] {
                wraps += 1;
            }
            if k % 1331 > 811 {
                let drift = (now[0].fract() - r.phase + 0.5).rem_euclid(1.) - 0.5;
                assert!(drift.abs() < 0.0021, "step={k} drift={drift}");
            }
            last = now;
        }
        assert!(wraps > 0);
        r.life = 0.;
        for _ in 0..1000 {
            r.phase = (r.phase + 0.214).fract();
            assert_eq!(m.advance(&r, dt)[..3], last[..3]);
        }
    }

    #[test]
    fn clockwheel_respects_the_delay_of_a_swung_half_beat() {
        let mut m = Mechanism::default();
        let mut r = Rhythm {
            bpm: 60.,
            lock: 1.,
            life: 1.,
            ..Default::default()
        };
        r.groove.swing = 1.;
        for i in 1..=8655 {
            r.phase = (i % 1000) as f32 * 0.001;
            let [beat, swing, ..] = m.advance(&r, 0.001);
            if i == 8655 {
                assert!((beat - 8.655).abs() < 0.001);
                assert!((swing - 8.5).abs() < 0.001);
            }
        }
    }

    #[test]
    fn nearby_hits_keep_their_own_strength_time_and_position() {
        let mut dancer = Dancer::default();
        let mut j = Journey::default();
        let mut r = Rhythm::default();
        for i in 0..100 {
            let hit = i < 48 && i % 12 == 0;
            r.phase = i as f32 % 40. / 40.;
            r.lock = 1.;
            r.life = 1.;
            r.strikes[2] = if hit { 0.94 } else { 0. };
            r.percussion[2] = if i < 48 {
                (1. + (i / 12) as f32) * 0.2
            } else {
                0.
            };
            r.placement[2] = if (i / 12) % 2 == 0 { -1. } else { 1. };
            dancer.step(&r, 0.005, &mut j);
            assert_eq!(j.ripples, [8.; 4]);
            assert_eq!(j.movement.marks[0], [8.; 4]);
            assert_eq!(j.movement.marks[2], [8.; 4]);
        }
        let m = j.movement;
        for k in 0..4 {
            assert!((m.marks[4][k] - 0.005 * (63 + 12 * k) as f32).abs() < 0.0001);
            assert!((m.marks[5][k] - 0.2 * (4 - k) as f32).abs() < 0.0001);
        }
        assert_eq!(m.side[2], [1., -1., 1., -1.]);
    }

    #[test]
    fn bass_and_treble_have_independent_stereo_origins() {
        for rate in [44100, 48000, 96000] {
            for sign in [-1.0_f32, 1.] {
                let mut a = Analyzer::new(rate as f32);
                for i in 0..rate * 39 / 100 / HOP {
                    let samples: [_; HOP] = std::array::from_fn(|k| {
                        let t = (i * HOP + k) as f32 / rate as f32 - 0.18;
                        let x = t.max(0.);
                        let y = (t - 0.052).max(0.);
                        let bass = 0.63 * (TAU * 76. * x).sin() * (-5.6 * x).exp();
                        let hat = 0.16 * (TAU * 8851. * y).sin() * (-33.8 * y).exp();
                        if sign > 0. {
                            [hat, bass]
                        } else {
                            [bass, hat]
                        }
                    });
                    a.push(&samples, ((i + 1) * HOP) as f64 / rate as f64);
                }
                let m = a.music.journey.movement;
                assert!(m.marks[0][0] < 0.23 && m.marks[4][0] < 0.18, "{rate} {m:?}");
                assert!(
                    sign * m.side[0][0] > 0.94 && sign * m.side[2][0] < -0.94,
                    "{rate} {m:?}"
                );
            }
        }
    }

    #[test]
    fn a_kick_under_a_wide_bass_note_still_moves_the_picture() {
        // The held note cancels in mono. Each kick begins at a different phase.
        // Bright ticks continue independently through the gaps.
        let strikes = [0.508, 0.873, 1.411, 1.547, 2.235, 2.611, 3.317, 3.778];
        for rate in [44100, 48000, 96000, 192000] {
            for gain in [0.13, 0.89] {
                let mut a = Analyzer::new(rate as f32);
                let mut marks = Vec::new();
                for i in 0..4 * rate / HOP {
                    let samples: [_; HOP] = std::array::from_fn(|k| {
                        let t = (i * HOP + k) as f32 / rate as f32;
                        let bass = 0.24 * (TAU * 91. * t).sin();
                        let tick = 0.06 * (TAU * 6875. * t).sin() * (-48. * (t % 0.213)).exp();
                        let age = strikes
                            .iter()
                            .rev()
                            .find(|&&s| s <= t)
                            .map_or(4., |s| t - s);
                        let sweep = 75. * age + 1.91 * (1. - (-53. * age).exp());
                        let kick = 0.38 * (TAU * sweep).sin() * (-16. * age).exp();
                        [gain * (kick + bass + tick), gain * (kick - bass + tick)]
                    });
                    let end = (i + 1) as f64 * HOP as f64 / rate as f64;
                    a.push(&samples, end);
                    if end > 0.3 && a.music.journey.movement.marks[0][0] == 0. {
                        marks.push(end as f32);
                    }
                }
                assert_eq!(
                    marks.len(),
                    strikes.len(),
                    "rate={rate}, gain={gain}, {marks:?}"
                );
                for (observed, strike) in marks.iter().zip(strikes) {
                    assert!(
                        (0.0..0.020).contains(&(observed - strike)),
                        "rate={rate}, gain={gain}, strike={strike}, marks={marks:?}"
                    );
                }
            }
        }
    }
}
