//! Performed accents are independent of the estimated clock. Each input is
//! a pair of stereo powers, so a wide snare or a left-only bell can land
//! between bass hits even when the mastering limiter hides the RMS change.
use super::{follow, unit, Pair, Rhythm};

const BASS_THRESHOLD: f32 = 0.27;
const BASS_GAP: f32 = 0.103;

/// A held note can hide a kick even from the narrow punch filter. Predict
/// the repeating part of the bass waveform and listen for a sudden departure.
/// Both stereo channels contribute, including notes that cancel in mono.
#[derive(Default)]
pub(super) struct BassResidual {
    stride: usize,
    count: usize,
    sum: Pair,
    past: [Pair; 13],
    weights: [f64; 12],
    fast: f32,
    bed: f32,
    upper: f32,
}

impl BassResidual {
    pub(super) fn new(rate: f32) -> Self {
        // The existing 74–181 Hz filter has already isolated the drum band.
        // Average it into a common time base before training the predictor.
        Self {
            stride: ((rate / 1600.).round() as usize).max(1),
            ..Self::default()
        }
    }

    #[inline]
    pub(super) fn push(&mut self, bass: Pair) {
        self.sum += bass;
        self.count += 1;
        if self.count < self.stride {
            return;
        }
        let x = self.sum / self.count as f64;
        self.count = 0;
        self.sum = Pair::default();

        // Leave one sample between history and target so we don't just
        // extrapolate the first smooth curve at the front of a drum hit.
        let history = &self.past[1..];
        let mut expected = Pair::default();
        let mut power = 0.;
        for (v, w) in history.iter().zip(self.weights) {
            expected += v * w;
            power += v.norm_sqr();
        }
        let error = x - expected;
        // Leaky normalized LMS. Include the target energy to bound the
        // update when sound starts abruptly after a silent passage.
        let step = 0.34 / (power + 0.5 * x.norm_sqr() + 0.000001);
        for (v, w) in history.iter().zip(&mut self.weights) {
            *w = 0.99996 * *w + step * (error.re * v.re + error.im * v.im);
        }
        self.past.rotate_right(1);
        self.past[0] = x;
        // About 6 and 57 ms at 1.6 kHz. Neither path needs future samples.
        let energy = 0.5 * error.norm_sqr() as f32;
        self.fast += 0.101 * (energy - self.fast);
        self.bed += 0.011 * (energy - self.bed);
    }

    pub(super) fn accent(
        &mut self,
        dt: f32,
        low: f32,
        high: f32,
        peak: f32,
        recent_low: f32,
        recent_full: f32,
    ) -> f32 {
        // The residual alone also responds to snares and smooth changes
        // of pitch. Require a low attack with space above the sustained mix.
        self.upper = high.max(self.upper * (-dt / 0.098).exp());
        let scale = peak.max(0.001);
        let error = self.fast.sqrt();
        let change = unit((error / (self.bed.sqrt() + 0.00003) - 1.27) * 2.6);
        let clear = unit((error / (self.upper + 0.0001) - 1.03) * 2.45);
        let weight = unit((low / scale - 0.32) * 5.);
        let rise = unit(((low - 0.5 * recent_low) / (recent_full + 0.00016) - 0.45) / 0.16);
        let contrast = unit((0.83 * scale - recent_full) / (0.162 * scale + 0.0015));
        0.74 * change * clear * weight * rise * contrast
    }
}

#[derive(Default)]
struct Rise {
    recent: f32,
    reference: f32,
}

impl Rise {
    fn estimate(&mut self, x: f32, dt: f32, floor: f32) -> f32 {
        // A short innovation and a longer, peak-relative scale. A soft
        // subdivision should not have to compete with the loudest snare.
        let difference = (x - 1.47 * self.recent - floor).max(0.);
        let headroom = 0.42 * x + 0.121 * self.reference + 0.37 * floor;
        follow(&mut self.recent, x, dt, 0.011, 0.032);
        follow(&mut self.reference, x, dt, 0.006, 1.53);
        unit(difference / headroom)
    }
}

pub(super) struct Tap {
    pub(super) age: f32,
    pub(super) peak: f32,
    previous: f32,
    reference: f32,
    pending: bool,
}
impl Default for Tap {
    fn default() -> Self {
        Self {
            age: 8.,
            peak: 0.,
            previous: 0.,
            reference: 0.,
            pending: false,
        }
    }
}
impl Tap {
    pub(super) fn tick(
        &mut self,
        strength: f32,
        level: f32,
        sensitivity: f32,
        dt: f32,
        gap: f32,
        grace: f32,
    ) -> f32 {
        self.age += dt;
        self.peak *= (-dt / (gap * 1.18)).exp();
        self.reference = level.max(self.reference * (-dt / 5.72).exp());
        let velocity = unit(level / self.reference.max(0.000097));
        let rise = strength - self.previous;
        let on = strength > sensitivity
            && self.age >= gap
            && (rise > 0.072 || self.previous < sensitivity || self.pending);
        // A bass pickup can land just before a kick. Retain a distinct
        // second edge until the first eligible hop, only while it's audible.
        // Never shorten the spacing between waves or retrigger on a tail.
        self.pending = self.age < gap
            && self.age >= gap - grace
            && strength > sensitivity
            && (self.pending || (strength > 0.4 && rise > 0.14));
        self.previous = strength;
        if on {
            self.age = 0.;
        }
        if self.age < 0.032 {
            self.peak = self
                .peak
                .max(strength * (0.21 + 0.79 * velocity.powf(0.72)));
        }
        if on {
            strength
        } else {
            0.
        }
    }
}

// Evidence for the camera only. The tempo taps still hear the unmodified kick.
pub(super) struct BassAttack {
    pub onset: f32,
    pub depth: f32,
    pub pickup: f32,
}

#[derive(Default)]
pub(super) struct Kit {
    mid: Rise,
    upper: Rise,
    taps: [Tap; 3],
    impact: Tap,
}

impl Kit {
    pub(super) fn step(
        &mut self,
        dt: f32,
        rms: f32,
        levels: [f32; 3],
        bass: BassAttack,
        r: &mut Rhythm,
    ) -> [f32; 3] {
        let [low, middle, air] = levels;
        let noise = 0.000009;
        let mid = self.mid.estimate(middle, dt, noise);
        let high = self.upper.estimate(air, dt, noise);
        let mid_ratio = middle / (rms + noise);
        let high_ratio = air / (rms + noise);
        let body = unit(8.41 * mid_ratio - 0.389);
        let bite = unit(6.72 * high_ratio - 0.19);
        // Broadband crack and bright edge have partially independent clocks.
        // Requiring a rise in both bands reduces false strokes on voiced leads.
        let depth = unit(8.64 * (middle / (air + noise) - 0.106));
        let snare = mid * (0.15 + 0.85 * high) * body * bite * depth;
        let metal = high * unit(9.71 * high_ratio - 0.45);
        let strengths = [r.kick, snare, metal];
        let thresholds = [BASS_THRESHOLD, 0.34, 0.29];
        let gaps = [BASS_GAP, 0.081, 0.056];
        let mut accents = [0.; 3];
        for (i, tap) in self.taps.iter_mut().enumerate() {
            r.strikes[i] = tap.tick(strengths[i], levels[i], thresholds[i], dt, gaps[i], 0.);
            r.percussion[i] = tap.peak;
            // Refine an accent during its first few milliseconds without
            // moving the timestamp or waiting to show a weaker initial hit.
            if tap.age < 0.022 {
                accents[i] = 0.53 * strengths[i] + 0.47 * tap.peak;
            }
        }

        // Qualify the hit before starting the 103 ms refractory period.
        // A ringing snare can otherwise consume that entire window
        // even when its camera movement is almost invisible.
        let mask = 1. - unit(2.4 * r.percussion[1]) * (1. - bass.depth);
        // Only use the decaying envelope to refine a hit already in flight.
        let front = if self.impact.age < 0.032 {
            r.kick.max(bass.onset)
        } else {
            bass.onset
        };
        // The first attack envelope lasts 33 ms. A second low edge can
        // break through the snare tail before the normal detector rearms.
        let second = if (0.033..0.12).contains(&self.taps[1].age) {
            bass.pickup
        } else {
            0.
        };
        let accent = (front * mask).max(second);
        r.impact = self
            .impact
            .tick(accent, low, BASS_THRESHOLD, dt, BASS_GAP, 0.012);
        r.impact_peak = self.impact.peak;
        accents
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_pickup_does_not_swallow_the_following_kick_or_repeat_on_a_tail() {
        for rate in [44100., 48000., 96000., 192000.] {
            let dt = crate::analysis::HOP as f32 / rate;
            for (rise, sustained, expected) in [
                (0.62, true, 2),  // distinct new attack just before the gate opens
                (0.32, true, 1),  // small ripple on a sustained bass
                (0.62, false, 1), // transient already gone when the gate opens
            ] {
                let mut kit = Kit::default();
                let mut r = Rhythm::default();
                let mut times = vec![];
                for i in 0..(0.4 / dt) as usize {
                    let t = i as f32 * dt;
                    r.kick = if i == 0 {
                        0.39
                    } else if t < 0.093 {
                        0.3
                    } else if t < 0.1 || sustained {
                        rise
                    } else {
                        0.
                    };
                    let bass = BassAttack {
                        onset: r.kick,
                        depth: 1.,
                        pickup: 0.,
                    };
                    kit.step(dt, 0.5, [0.5, 0., 0.], bass, &mut r);
                    if r.impact > 0. {
                        times.push(t);
                    }
                    if i > 0 {
                        assert_eq!(r.strikes[0], 0., "the pickup must not reset the clock");
                    }
                }
                assert_eq!(times.len(), expected, "rate={rate} times={times:?}");
                if expected == 2 {
                    assert!((0.103..=0.103 + dt).contains(&times[1]));
                }
            }
        }
    }
}
