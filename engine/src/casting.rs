//! Balance what fits this passage with what the listener has just seen.
//! Draw without replacement at cues. Live inputs get one seed at startup;
//! offline replays stay deterministic and independent of frame rate.
use super::{unit, Conductor, Journey, Rhythm, WORLDS};
use std::hash::{DefaultHasher, Hash, Hasher};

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
        0 | 8 | 13 | 24 | 47 | 57 | 68 | 82 | 115 | 117 | 123 | 144 | 154 | 159 | 167 | 170
        | 174 | 181 | 186 | 199 => Fan,
        1 | 12 | 20 | 27 | 34 | 38 | 46 | 63 | 72 | 83 | 86 | 92 | 101 | 107 | 110 | 121 | 136
        | 149 | 155 | 169 | 185 | 189 | 204 | 219 => Aperture,
        3 | 14 | 25 | 28 | 36 | 40 | 64 | 77 | 80 | 85 | 87 | 90 | 93 | 100 | 102 | 106 | 108
        | 114 | 122 | 125 | 128 | 142 | 150 | 158 | 166 | 168 | 173 | 178 | 191 | 195 | 206
        | 214 | 218 | 224 | 230 | 232 => Figure,
        7
        | 9..=11
        | 21
        | 32
        | 42
        | 49
        | 56
        | 61
        | 67
        | 70
        | 75
        | 79
        | 95
        | 105
        | 112
        | 120
        | 124
        | 130
        | 134
        | 143
        | 156
        | 163
        | 171
        | 180
        | 192
        | 205
        | 215
        | 221
        | 227
        | 233 => Fold,
        15 | 16 | 22 | 33 | 37 | 48 | 50 | 55 | 58 | 60 | 65 | 84 | 89 | 99 | 104 | 113 | 116
        | 118 | 138 | 139 | 151 | 153 | 157 | 162 | 176 | 187 | 194 | 201 | 207 | 210 | 217
        | 222 | 226 | 228 => Horizon,
        2 | 4 | 18 | 23 | 39 | 45 | 59 | 73 | 76 | 98 | 126 | 127 | 129 | 133 | 137 | 140 | 148
        | 177 | 183 | 202 | 209 | 211 | 216 | 223 | 229 => Disc,
        26 | 30 | 43 | 52 | 54 | 71 | 81 | 91 | 111 | 135 | 145 | 152 | 184 | 190 | 196 | 200
        | 213 | 220 | 225 => Constellation,
        6 | 19 | 29 | 41 | 51 | 53 | 62 | 66 | 69 | 74 | 78 | 88 | 94 | 103 | 109 | 119 | 131
        | 141 | 147 | 161 | 165 | 172 | 179 | 188 | 193 | 198 | 208 | 212 | 231 => Current,
        5 | 17 | 31 | 35 | 44 | 96 | 97 | 132 | 146 | 160 | 164 | 175 | 182 | 197 | 203 => Mask,
        _ => unreachable!(),
    }
}

pub(super) fn has_subject(id: usize) -> bool {
    matches!(outline(id), Figure | Mask)
        || matches!(
            id,
            8 | 13
                | 47
                | 50
                | 57
                | 60
                | 68
                | 73
                | 82
                | 115
                | 117
                | 120
                | 123
                | 130
                | 133
                | 135
                | 137
                | 144
                | 154
                | 159
                | 181
                | 186
                | 188
                | 199
                | 204
                | 209
                | 220
                | 225
                | 226
                | 233
        )
}

impl Conductor {
    pub(super) fn cast(&self, r: &Rhythm, j: &Journey, affinities: [f32; WORLDS]) -> u32 {
        let mut best = f32::NEG_INFINITY;
        let mut strongest = 0;
        let mut scores = [0.; WORLDS];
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
        // The opening counts as a visit. Until the entire round finishes,
        // only scenes at the lowest visit count can be selected. At the
        // boundary, also spare the last half of the previous round. This
        // cannot exhaust the pool: after half a round all old scenes qualify.
        let round = self.tour.visits.iter().copied().min().unwrap();
        let mut sum = 0.;
        for (i, affinity) in affinities.into_iter().enumerate() {
            if self.tour.visits[i] != round
                || i as u32 == j.current
                || (round > 0 && self.count.saturating_sub(self.tour.used[i]) < WORLDS / 2)
            {
                continue;
            }
            let kind = outline(i);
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
            // Every eligible world gets a ticket. Music favours good
            // matches without restricting the draw to a few near-ties.
            let score = 0.35 + unit(0.60 * preference - penalty);
            scores[i] = score;
            sum += score;
            if score > best {
                best = score;
                strongest = i as u32;
            }
        }
        debug_assert!(sum > 0.);
        let mut draw = DefaultHasher::new();
        (self.shuffle_seed, self.count, j.current).hash(&mut draw);
        let random = (draw.finish() >> 40) as f32 / 16_777_216.;
        let cue = 1.7 * tempo + 1.319 * timbre + 1.127 * accents + 2.11 * contour;
        let mut position = (cue.fract().abs() + random).fract() * sum;
        for (i, value) in scores.into_iter().enumerate() {
            if position < value {
                return i as u32;
            }
            position -= value;
        }
        // Protect the range endpoint against accumulated roundoff.
        strongest
    }

    // Take one reading at the cue. Changing shape while the scene is in
    // view can flip a whole composition, even in a nearly-silent passage.
    // A quiet entry gets the original silhouette. Bass, bright percussion,
    // singing and stereo width can each select a different starting pose.
    pub(super) fn entrance(&self, r: &Rhythm, j: &Journey) -> u8 {
        let [bass, treble, _, width, _, _] = self.mean;
        let weights = [
            0.411 + 0.147 * (1. - j.climate[1]),
            0.649 * bass + 0.339 * r.sub + 0.17 * r.dynamics.drop,
            1.17 * treble + 0.571 * self.attacks,
            0.79 * self.singing + 0.19 * self.lead,
            1.473 * width,
        ];
        let mut strongest = 0;
        for i in 1..weights.len() {
            if weights[i] > weights[strongest] {
                strongest = i;
            }
        }
        strongest as u8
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
    fn entrances_follow_instrumentation_at_equal_drive() {
        let mut j = Journey::default();
        j.climate[1] = 0.6;
        let r = Rhythm::default();
        let mut c = Conductor::default();
        assert_eq!(c.entrance(&r, &j), 0);
        for (lane, expected) in [(0, 1), (1, 2), (3, 4)] {
            c.mean = [0.; 6];
            c.mean[lane] = 0.85;
            assert_eq!(c.entrance(&r, &j), expected);
        }
        c.mean = [0.; 6];
        c.singing = 0.85;
        assert_eq!(c.entrance(&r, &j), 3);
    }

    #[test]
    fn a_full_round_is_unique_even_when_a_theme_keeps_returning() {
        for first in 0..WORLDS {
            let mut c = Conductor::default();
            c.shuffle_seed = first as u64;
            let mut j = Journey::opening(first as u32);
            let rhythm = Rhythm {
                life: 1.,
                ..Default::default()
            };
            let advance = |c: &mut Conductor, j: &mut Journey, dt| {
                c.step(
                    &rhythm,
                    &[0.; 128],
                    &Default::default(),
                    &Default::default(),
                    dt,
                    j,
                );
            };
            advance(&mut c, &mut j, 0.01);
            let mut order = vec![first as u32];
            for _ in 1..WORLDS * 4 {
                c.reserve = Some(first as u32);
                c.expiry = 5.;
                c.length = 99.;
                c.eligible = 3.;
                advance(&mut c, &mut j, 0.01);
                assert!(!order.iter().rev().take(WORLDS / 2).any(|id| *id == j.next));
                assert_eq!(j.appearance[1] as usize, order.len() / WORLDS);
                order.push(j.next);
                // A Special holds the fold. Allow it to finish even in
                // this accelerated tour that jumps between draws.
                if j.special.is_some() {
                    for _ in 0..32 {
                        advance(&mut c, &mut j, 1.);
                        if j.special.is_none() {
                            break;
                        }
                    }
                    assert!(j.special.is_none());
                    assert_eq!(j.current, *order.last().unwrap());
                }
                c.fold(&mut j, 10.);
            }
            for round in order.chunks_exact_mut(WORLDS) {
                round.sort_unstable();
                assert!(round.iter().copied().eq(0..WORLDS as u32));
            }
        }
    }

    #[test]
    fn different_seeds_give_a_wide_draw_on_identical_music() {
        let mut c = Conductor::default();
        let j = Journey::opening(0);
        c.tour.visits[0] = 1;
        let mut seen = [false; WORLDS];
        for seed in 0..512 {
            c.shuffle_seed = seed;
            let next = c.choose(&Rhythm::default(), &j);
            assert_eq!(next, c.choose(&Rhythm::default(), &j));
            seen[next as usize] = true;
        }
        assert!(!seen[0]);
        assert!(seen.into_iter().filter(|v| *v).count() > 75);
    }
}
