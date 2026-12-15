//! Performed accents are independent of the estimated clock. Each input is
//! a pair of stereo powers, so a wide snare or a left-only bell can land
//! between bass hits even when the mastering limiter hides the RMS change.
use super::{follow, unit, Rhythm};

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
    age: f32,
    pub(super) peak: f32,
    previous: f32,
    reference: f32,
}
impl Default for Tap {
    fn default() -> Self {
        Self {
            age: 8.,
            peak: 0.,
            previous: 0.,
            reference: 0.,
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
    ) -> f32 {
        self.age += dt;
        self.peak *= (-dt / (gap * 1.18)).exp();
        self.reference = level.max(self.reference * (-dt / 5.72).exp());
        let velocity = unit(level / self.reference.max(0.000097));
        let on = strength > sensitivity
            && self.age >= gap
            && (strength - self.previous > 0.072 || self.previous < sensitivity);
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

#[derive(Default)]
pub(super) struct Kit {
    mid: Rise,
    upper: Rise,
    taps: [Tap; 3],
}

impl Kit {
    pub(super) fn step(&mut self, dt: f32, rms: f32, levels: [f32; 3], r: &mut Rhythm) -> [f32; 3] {
        let [_, middle, air] = levels;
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
        let thresholds = [0.27, 0.34, 0.29];
        let gaps = [0.103, 0.081, 0.056];
        let mut accents = [0.; 3];
        for (i, tap) in self.taps.iter_mut().enumerate() {
            r.strikes[i] = tap.tick(strengths[i], levels[i], thresholds[i], dt, gaps[i]);
            r.percussion[i] = tap.peak;
            // Refine an accent during its first few milliseconds without
            // moving the timestamp or waiting to show a weaker initial hit.
            if tap.age < 0.022 {
                accents[i] = 0.53 * strengths[i] + 0.47 * tap.peak;
            }
        }
        accents
    }
}
