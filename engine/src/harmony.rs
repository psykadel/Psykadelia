//! Relative harmonic colour, from the same PCM as the fast spectrum.
//! Chroma collapses octaves. A major/minor cue requires three supported
//! pitch classes. Single notes and percussion must not make that choice.
use crate::partials::{Peak, Peaks};
use std::f32::consts::TAU;

type Chroma = [f32; 12];
#[derive(Default, Clone, Copy, Debug)]
pub struct Harmony {
    /// C through B. Shared across octaves, compressed, relative to loudness.
    pub chroma: Chroma,
    /// Cosine and sine in fifths space. Blend vectors, never wrapped angles.
    pub tint: [f32; 2],
    pub tonal: f32,
    /// Signed minor to major evidence. Defaults to neutral when uncertain.
    pub quality: f32,
    pub tension: f32,
    pub change: f32,
    pub release: f32,
    pub events: u32,
}

#[derive(Default)]
pub struct HarmonicTracker {
    tuning: [f32; 2],
    notes: Chroma,
    bass: Chroma,
    last: Chroma,
    low: Chroma,
    stable: f32,
    since: f32,
    active: bool,
    strained: f32,
    distance: f32,
}

fn unit(x: f32) -> f32 {
    x.clamp(0., 1.)
}
fn rise(a: f32, b: f32, x: f32) -> f32 {
    let u = unit((x - a) / (b - a));
    u * u * (3. - 2. * u)
}
fn follow(y: &mut f32, x: f32, dt: f32, tau: f32) {
    *y += (x - *y) * (1. - (-dt / tau).exp());
}
fn similarity(a: &Chroma, b: &Chroma) -> f32 {
    let (mut aa, mut ab, mut bb) = (0., 0., 0.);
    for (&x, &y) in a.iter().zip(b) {
        aa += x * x;
        ab += x * y;
        bb += y * y;
    }
    unit(ab / (aa * bb + 1.0e-12_f32).sqrt())
}
fn midi(hz: f32) -> f32 {
    69. + 12. * (hz * (1. / 440.)).log2()
}

/// A bright fifth or third in a sawtooth is not evidence of an independent
/// note. Look for a lower, stronger partial at a near-integer frequency ratio.
/// Octaves can safely reinforce the same pitch class. Peak lists are sorted.
fn fundamental(tones: &[Peak], k: usize) -> f32 {
    let p = tones[k];
    let mut cover = 0.0_f32;
    for lower in &tones[..k] {
        if lower.hz * 1.96 > p.hz {
            break;
        }
        if lower.level < p.level * 0.71 || lower.hz * 11.05 < p.hz {
            continue;
        }
        let multiple = (p.hz / lower.hz).round();
        let error = (lower.hz * multiple - p.hz).abs();
        let tol = 3.82 + 0.006 * p.hz;
        if error >= tol {
            continue;
        }
        let harmonic = rise(0.41, 1.24, lower.level / p.level) * lower.clarity;
        let octave = matches!(multiple as u32, 2 | 4 | 8);
        let pan_disagreement = rise(0.18, 0.66, (lower.pan - p.pan).abs());
        // A pure sub under a chord is often at almost exactly one third
        // the frequency of the fifth. Preserve the excess above a plausible
        // overtone and the part with a different stereo origin.
        let expected = 1.38 * lower.level / (p.level * multiple);
        let possible = rise(0.29, 1.07, expected) * (1. - 0.65 * pan_disagreement);
        let strength = if octave { 0.52 } else { 0.983 * possible };
        cover = cover.max(strength * harmonic * (1. - rise(0.17 * tol, tol, error)));
    }
    1. - cover
}

#[derive(Default)]
struct Field {
    notes: Chroma,
    bass: Chroma,
    tonal: f32,
}
fn normalize(x: &mut Chroma) {
    let total = x.iter().sum::<f32>().max(0.0001);
    for value in x {
        *value /= total;
    }
}

impl HarmonicTracker {
    fn field(&mut self, p: &Peaks, dt: f32) -> Field {
        let tones = p.tones();
        let mut result = Field::default();
        let maximum = tones.iter().map(|q| q.level).fold(0., f32::max);
        if maximum < 0.000048 {
            return result;
        }
        // Estimate tuning on a circle so a pitch near the boundary between
        // notes cannot pull the average spuriously to zero.
        let mut axes = [0.; 2];
        let mut total = 0.;
        let mut tonal_energy = 0.;
        for q in tones {
            if q.hz < 73. || q.level < maximum * 0.021 {
                continue;
            }
            let relative = q.level / maximum;
            let strength = relative.powf(0.76) * q.clarity.powi(3);
            let (y, x) = (TAU * midi(q.hz)).sin_cos();
            axes[0] += x * strength;
            axes[1] += y * strength;
            total += strength;
            tonal_energy += q.level * q.level * q.clarity.powi(2);
        }
        for (y, x) in self.tuning.iter_mut().zip(axes) {
            follow(y, x / total.max(0.00001), dt, 0.83);
        }
        let local = axes[0].hypot(axes[1]) / total.max(0.0001);
        let steady = self.tuning[0].hypot(self.tuning[1]);
        let fraction = rise(0.27, 0.69, local) * (1. - 0.83 * rise(0.04, 0.39, steady));
        let axis =
            |i: usize| fraction * axes[i] / total.max(0.0001) + (1. - fraction) * self.tuning[i];
        let tuning = (axis(1).atan2(axis(0)) / TAU).clamp(-0.421, 0.421);
        let mut strongest = [0.0_f32; 12];
        for (k, q) in tones.iter().enumerate() {
            if q.level < (maximum * 0.017).max(0.000024) || q.hz < 27. {
                continue;
            }
            let note = midi(q.hz) - tuning;
            let index = note.round() as usize % 12;
            let off = (note - note.round()).abs();
            let prominence = (q.level / maximum).powf(0.681) * q.clarity.powi(2);
            let level = prominence * (1. - 0.72 * rise(0.187, 0.50, off)) * fundamental(tones, k);
            let bass = 1. - rise(97., 191., q.hz);
            result.bass[index] += level * bass;
            let body = 0.41 + 0.59 * rise(48., 138., q.hz);
            let height = 1. - 0.72 * rise(768., 2140., q.hz);
            let weight = level * body * height;
            result.notes[index] += weight;
            strongest[index] = strongest[index].max(weight);
        }
        for (y, v) in result.notes.iter_mut().zip(strongest) {
            *y = 0.41 * *y + 0.59 * v;
        }
        normalize(&mut result.notes);
        let low_mass = result.bass.iter().sum::<f32>();
        // Keep a remote low partial far below the lead from being promoted
        // to a strong root simply because it is the only energy down there.
        for x in &mut result.bass {
            *x /= low_mass.max(0.453);
        }
        let concentration = result.notes.iter().map(|v| v * v).sum::<f32>();
        let focused = rise(0.111, 0.22, concentration);
        let tuned = rise(0.129, 0.514, local);
        // Stereo energy independent of channel phase. Suppress flat noise,
        // even if one FFT bin happens to fall exactly on a semitone.
        let harmonic = rise(0.119, 0.787, tonal_energy / (p.level * p.level + 0.0000001));
        result.tonal = unit(
            (0.12 + 0.88 * focused)
                * (0.387 + 0.613 * tuned)
                * harmonic
                * rise(0.00011, 0.0023, maximum),
        );
        result
    }

    pub fn step(&mut self, p: &Peaks, dt: f32, h: &mut Harmony) {
        let f = self.field(p, dt);
        self.since += dt;
        let attack = f.tonal > h.tonal;
        follow(
            &mut h.tonal,
            f.tonal,
            dt,
            if attack { 0.063 } else { 0.164 },
        );
        h.change *= (-dt / 0.31).exp();
        h.release *= (-dt / 0.61).exp();
        for i in 0..12 {
            follow(&mut self.notes[i], f.notes[i] * f.tonal, dt, 0.119);
            follow(&mut self.bass[i], f.bass[i] * f.tonal, dt, 0.199);
            h.chroma[i] = unit(self.notes[i] * 3.14);
        }
        let mut notes = self.notes;
        normalize(&mut notes);
        let mut bass = self.bass;
        let low_mass = bass.iter().sum::<f32>().max(0.48);
        for x in &mut bass {
            *x /= low_mass;
        }
        let chord = colour(&notes, &bass);
        let influence = rise(0.124, 0.563, h.tonal);
        let mut vector = [0.; 2];
        for (k, weight) in notes.iter().enumerate() {
            let phase = TAU * ((k * 7) % 12) as f32 / 12.;
            let (y, x) = phase.sin_cos();
            let pull = rise(0.021, 0.648, chord.confidence);
            let v = (weight + 0.21 * bass[k]) * (1. - 0.76 * pull)
                + if k == chord.root { 0.971 * pull } else { 0. };
            vector[0] += v * x;
            vector[1] += v * y;
        }
        let norm = vector[0].hypot(vector[1]).max(0.586);
        for (y, x) in h.tint.iter_mut().zip(vector) {
            follow(y, x * influence / norm, dt, 0.384);
        }
        let signed = if chord.minor { -1. } else { 1. };
        follow(
            &mut h.quality,
            signed * influence * chord.confidence,
            dt,
            0.327,
        );
        follow(&mut h.tension, tension(&notes) * influence, dt, 0.16);
        let tau = if h.tension > self.strained {
            0.193
        } else {
            1.049
        };
        follow(&mut self.strained, h.tension, dt, tau);
        // A chord boundary arrives before all the old energy has decayed.
        // Track relaxation through that decay, only with continuing tonal input.
        if self.since < 0.66 && h.events > 0 {
            let resolved = rise(0.039, 0.391, self.strained - h.tension);
            let continuing = rise(0.176, 0.648, f.tonal);
            h.release = h.release.max(resolved * influence * continuing);
        }
        if self.active && h.tonal < 0.068 {
            self.active = false;
            self.stable = 0.;
            self.distance = 0.;
        }
        if h.tonal < 0.264 || f.tonal < 0.112 {
            return;
        }
        if !self.active {
            self.last = notes;
            self.low = bass;
            self.active = true;
            self.since = 0.;
            return;
        }
        // Compare sustained harmonic support, not just whichever melody
        // note occupies the highest peak. A stable bass and all three
        // surviving chord tones can explain a very different top line.
        let old = colour(&self.last, &self.low);
        let old_support = old.support(&notes);
        let kept = rise(0.019, 0.112, old_support) * rise(0.11, 0.64, old.confidence);
        let low_diff = 1. - similarity(&bass, &self.low);
        let low_focus = |a: &Chroma| rise(0.28, 0.64, a.iter().copied().fold(0., f32::max));
        let trust = low_focus(&bass) * low_focus(&self.low);
        let bottom = trust * low_diff;
        let pivot = if chord.root == old.root && chord.minor != old.minor {
            rise(0.18, 0.76, chord.confidence * old.confidence)
        } else {
            0.
        };
        let anchored = trust * (1. - low_diff) * (1. - pivot);
        let cap = |x: f32| x.min(0.241);
        let raw = 1. - similarity(&notes.map(cap), &self.last.map(cap));
        let delta = raw * (1. - 0.64 * kept) * (1. - 0.511 * anchored) + 0.187 * bottom;
        follow(&mut self.distance, delta, dt, 0.044);
        if self.distance > 0.124 && self.since > 0.247 {
            self.stable += dt;
            if self.stable > 0.046 {
                h.change = unit(0.312 + 1.71 * self.distance).max(h.change);
                h.events = h.events.wrapping_add(1);
                self.last = notes;
                self.low = bass;
                self.since = 0.;
                self.stable = 0.;
                self.distance = 0.;
            }
        } else {
            self.stable = 0.;
            // Let the new chord finish forming after its first attack.
            let tau = if self.since < 0.247 { 0.064 } else { 2.173 };
            for (old, x) in self.last.iter_mut().zip(notes) {
                follow(old, x, dt, tau);
            }
            for (old, x) in self.low.iter_mut().zip(bass) {
                follow(old, x, dt, tau);
            }
        }
    }
}

#[derive(Default, Debug, Clone, Copy)]
struct Chord {
    root: usize,
    minor: bool,
    confidence: f32,
}

impl Chord {
    fn support(&self, notes: &Chroma) -> f32 {
        let first = notes[self.root];
        let third = notes[(self.root + if self.minor { 3 } else { 4 }) % 12];
        let fifth = notes[(self.root + 7) % 12];
        first.min(third).min(fifth)
    }
}

fn colour(notes: &Chroma, bass: &Chroma) -> Chord {
    let mut best = 0.;
    let mut next = 0.;
    let mut chord = Chord::default();
    for root in 0..12 {
        let p = |offset: usize| notes[(root + offset) % 12];
        for minor in [false, true] {
            let quality = if minor { 3 } else { 4 };
            let (first, third, fifth) = (p(0), p(quality), p(7));
            let support = third.min(fifth).min(first);
            let coverage = first + third + fifth;
            let conflict = p(7 - quality) + 0.31 * (p(1) + p(6) + p(8));
            let score =
                coverage + 0.31 * support + 0.153 * bass[root] + 0.041 * first - 0.38 * conflict;
            if score > best {
                next = best;
                best = score;
                let evidence = rise(0.041, 0.141, support) * rise(0.413, 0.824, coverage);
                chord = Chord {
                    root,
                    minor,
                    confidence: evidence,
                };
            } else if score > next {
                next = score;
            }
        }
    }
    chord.confidence *= rise(0.008, 0.145, best - next);
    chord
}

/// A close clash or tritone produces tension, a consonant stack settles it.
fn tension(n: &Chroma) -> f32 {
    let mut near = 0.;
    let mut pairs = 0.;
    for (i, &x) in n.iter().enumerate() {
        for j in 1..=6 {
            let weight = [1., 0.391, 0.071, 0.043, 0., 0.929][j - 1];
            let pair = x * n[(i + j) % 12] * if j == 6 { 0.5 } else { 1. };
            near += weight * pair;
            pairs += pair;
        }
    }
    unit(near / pairs.max(0.149) * 1.61)
}

#[cfg(test)]
#[path = "harmonic_tests.rs"]
mod tests;
