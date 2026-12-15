//! Balance what fits this passage with what the listener has just seen.
//! Only evaluated at a cue. No allocations or random seed on the audio path.
use super::{unit, Conductor, Journey, Rhythm, WORLDS};

#[derive(Clone, Copy, PartialEq, Eq)]
enum Silhouette {
    Fan,
    Aperture,
    Figure,
    Fold,
    Horizon,
    Disc,
    Constellation,
    Current,
    Mask,
}
use Silhouette::*;

fn outline(index: usize) -> Silhouette {
    match index {
        0 | 8 | 13 | 24 | 47 => Fan,
        1 | 12 | 20 | 27 | 34 | 38 | 46 => Aperture,
        3 | 14 | 25 | 28 | 36 | 40 => Figure,
        7 | 9..=11 | 21 | 32 | 42 => Fold,
        15 | 16 | 22 | 33 | 37 => Horizon,
        2 | 4 | 18 | 23 | 39 | 45 => Disc,
        26 | 30 | 43 => Constellation,
        6 | 19 | 29 | 41 => Current,
        5 | 17 | 31 | 35 | 44 => Mask,
        _ => unreachable!(),
    }
}

impl Conductor {
    pub(super) fn cast(&self, r: &Rhythm, j: &Journey, affinities: [f32; WORLDS]) -> u32 {
        let mut best = f32::NEG_INFINITY;
        let mut strongest = 0;
        let mut scores = [f32::NEG_INFINITY; WORLDS];
        let last = outline(self.last as usize);
        let current = outline(j.current as usize);
        let [low, air, pulse, width, _, change] = self.mean;
        let [light, drive, surprise, echo] = j.climate;
        // Different tonal centres and stereo spreads bend the preference
        // towards different members of a group. The same performance through
        // the same analyzer produces the same sequence at any display rate.
        let timbre = j.pitch * 9.14 + j.warmth * 6.13 + width * 10.47 + change * 5.13;
        let accents = low * 5.31 + self.attacks * 3.77 + r.groove.swing * 4.77 + air * 7.21;
        let contour = self.singing * 4.09 + self.lead * 5.06 + light * 3.07 + surprise * 3.93;
        let tempo = r.phrase * 0.37 + pulse * 2.3 + r.lock * (r.bpm / 31.7);
        let base = *self.tour.visits.iter().min().unwrap();
        for (i, affinity) in affinities.into_iter().enumerate() {
            if i as u32 == j.current || i as u32 == self.last {
                continue;
            }
            let kind = outline(i);
            let repeats = self.tour.visits[i];
            let age = self.count.saturating_sub(self.tour.used[i]);
            let recent = if repeats == 0 {
                0.
            } else {
                0.77 * unit(1. - age as f32 / 17.)
            };
            let penalty = if kind == current {
                0.28
            } else if kind == last {
                0.114
            } else {
                0.
            };
            let k = i as f32 * 2.39996;
            let colour = (k + timbre * (1.37 * k).sin() + accents * (0.63 * k).cos()).sin();
            let shape = (k * 1.14 + contour * (1.193 * k).cos() + tempo).sin();
            // A response to a returning phrase can still acknowledge its old
            // visual vocabulary after the exact silhouette has worn out.
            let connection = match self.reserve {
                Some(id) if outline(id as usize) == kind => 0.26 * echo,
                _ => 0.,
            };
            let shade = match kind {
                Horizon => 0.119 * (1. - drive),
                Aperture => -0.053 + 0.099 * surprise,
                Fan => 0.041 + 0.067 * self.singing,
                Fold => 0.031 + 0.051 * pulse,
                Current => 0.085 * r.groove.swing,
                _ => 0.,
            };
            let preference = affinity + 0.137 * colour + 0.093 * shape + shade + connection;
            let score = preference - 0.878 * (repeats - base) as f32 - recent - penalty;
            scores[i] = score;
            if score > best {
                best = score;
                strongest = i as u32;
            }
        }

        // Adjacent phrases can have almost identical energy. Treat near-ties
        // as a small ensemble, with a smooth falloff for weaker matches.
        // Accents, colour and stereo motion select the seat in that ensemble.
        let mut sum = 0.;
        for value in &mut scores {
            let fit = unit(1. + (*value - best) / 0.514);
            *value = fit * fit;
            sum += *value;
        }
        let cue = 1.7 * tempo + 1.319 * timbre + 1.127 * accents + 2.11 * contour;
        let mut position = cue.fract().abs() * sum;
        for (i, value) in scores.into_iter().enumerate() {
            if position < value {
                return i as u32;
            }
            position -= value;
        }
        // Protect the range endpoint against accumulated roundoff.
        strongest
    }
    pub(super) fn reprise(&self) -> Option<u32> {
        self.reserve.filter(|&id| {
            let i = id as usize;
            // Let at least four other scenes unfold before a reprise. Repeating
            // a chorus every few bars should not monopolise the performance.
            let elapsed = self.count.saturating_sub(self.tour.used[i]);
            let minimum = if self.tour.visits[i] > 1 { 8 } else { 4 };
            elapsed >= minimum
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn every_scene_has_an_outline() {
        for i in 0..WORLDS {
            let _ = outline(i);
        }
    }
    #[test]
    fn a_recurring_vamp_cannot_monopolise_the_show() {
        let mut c = Conductor::default();
        c.count = 11;
        c.tour.used[3] = 8;
        c.reserve = Some(3);
        c.tour.visits[3] = 1;
        assert_eq!(c.reprise(), None);
        c.count += 1;
        assert_eq!(c.reprise(), Some(3));
        c.tour.visits[3] += 1;
        c.tour.used[3] = 12;
        c.count = 19;
        assert_eq!(c.reprise(), None);
        c.count += 1;
        assert_eq!(c.reprise(), Some(3));
    }
}
