//! B3/S23 on the same twisted lattice that the camera flies around.
//! One column per word. The short way round is a rotation. Going the
//! long way round brings a ship back upside down.
use crate::analysis::{Music, BANDS, ROWS};

type Grid = [u64; BANDS];
const HEIGHT: usize = u64::BITS as usize;
pub(super) const WORDS: usize = BANDS * HEIGHT;
const HOP: usize = 6; // history rows per generation
const HALF: usize = ROWS / 2;
const _: () = assert!(ROWS == 240 && BANDS == 128);

fn generation(g: &Grid) -> Grid {
    std::array::from_fn(|x| {
        let left = if x == 0 {
            g[BANDS - 1].reverse_bits()
        } else {
            g[x - 1]
        };
        let right = if x + 1 == BANDS {
            g[0].reverse_bits()
        } else {
            g[x + 1]
        };
        let here = g[x];
        // All 64 neighbour counts in parallel. The high bit sticks
        // once we pass three so that eight cannot wrap to zero.
        let (mut one, mut two, mut many) = (0, 0, 0);
        for n in [
            left.rotate_left(1),
            left,
            left.rotate_right(1),
            here.rotate_left(1),
            here.rotate_right(1),
            right.rotate_left(1),
            right,
            right.rotate_right(1),
        ] {
            let carry = n & one;
            one ^= n;
            many |= two & carry;
            two ^= carry;
        }
        two & !many & (here | one)
    })
}

// Column masks from left to right, low bit at the foot of the board.
const GLIDER: &[u64] = &[1, 5, 3];
const PENTOMINO: &[u64] = &[2, 7, 4];
const SHIP: &[u64] = &[14, 9, 8, 8, 5];

fn plant(g: &mut Grid, x: usize, y: usize, shape: &[u64], up: bool) {
    let start = x + BANDS - shape.len() / 2;
    for (i, &bits) in shape.iter().enumerate() {
        let mut stripe = if up { bits } else { bits.reverse_bits() };
        stripe = stripe.rotate_left(y as u32);
        let lane = start + i;
        if !(BANDS..2 * BANDS).contains(&lane) {
            stripe = stripe.reverse_bits();
        }
        g[lane % BANDS] |= stripe;
    }
}

fn sow(g: &mut Grid, m: &Music, row: usize, variation: u8) {
    // A held note leaves a line of descendants. Stereophonic
    // placement separates two voices even within one register.
    for start in (0..BANDS).step_by(8) {
        // Look through the entire interval since the last planting.
        // A snare can arrive and decay between two generations.
        let mut peak = 0.;
        let mut note = start;
        let mut pan = 0;
        let mut side = 0;
        for ago in 0..2 * HOP {
            let r = (row + ROWS - ago) % ROWS;
            for k in start..start + 8 {
                let [p, difference, attack, _] = m.retained[r][k].to_le_bytes();
                let energy = m.history[r][k] + f32::from(attack) * 0.0031;
                if energy > peak {
                    peak = energy;
                    note = k;
                    pan = p;
                    side = difference;
                }
            }
        }
        if peak < 0.149 {
            continue;
        }
        let pattern = match note {
            0..=35 => PENTOMINO,
            36..=83 => SHIP,
            _ => GLIDER,
        };
        let place = note * 37 + row / HOP * 23 + usize::from(variation) * 13;
        let y = place + usize::from(pan) / 8;
        let direction = (place ^ usize::from(pan)) & 8 == 0;
        plant(g, note, y, pattern, direction ^ (side > 127));
    }
}

fn trace(m: &Music, start: usize, steps: usize, variation: u8) -> [Grid; 4] {
    let mut g = [0; BANDS];
    let mut out = [[0; BANDS]; 4];
    for i in 0..=steps {
        if i > 0 {
            g = generation(&g);
        }
        if i % 2 == 0 {
            sow(&mut g, m, (start + ROWS - 1 + HOP * i) % ROWS, variation);
        }
        if steps - i < out.len() {
            out[steps - i] = g;
        }
    }
    out
}

pub(super) fn colony(m: &Music, variation: u8) -> Vec<u32> {
    // Stagger the two plates by two seconds. Retire the older one
    // before the first note it uses is lost. Drawing a frame twice,
    // or missing one, never affects the fate of a colony.
    let start = m.next / HALF * HALF;
    let steps = (m.next - start) / HOP;
    let dt = ((m.next % HOP) as f32 + m.fraction) / HOP as f32;
    let x = ((steps as f32 + dt - 4.) / 12.).clamp(0., 1.);
    let blend = (255. * x * x * (3. - 2. * x) + 0.5) as u32;
    let empty = [[0; BANDS]; 4];
    let old = if blend < 255 {
        trace(m, (start + HALF) % ROWS, HALF / HOP + steps, variation)
    } else {
        empty
    };
    let young = if blend > 0 {
        trace(m, start, steps, variation)
    } else {
        empty
    };
    // Four phosphor samples for interpolation and a short wake.
    let mut out = Vec::with_capacity(WORDS);
    for y in 0..HEIGHT {
        for x in 0..BANDS {
            let mut colour = 0u32;
            for i in 0..4 {
                let a = ((old[i][x] >> y) & 1) as u32;
                let b = ((young[i][x] >> y) & 1) as u32;
                colour |= ((255 - blend) * a + blend * b) << (i * 8);
            }
            out.push(colour);
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn cell(x: i32, y: i32) -> (usize, u64) {
        let row = if (0..128).contains(&x) { y } else { -y - 1 };
        (x.rem_euclid(128) as usize, 1 << row.rem_euclid(64))
    }

    #[test]
    fn life_matches_the_rule_at_both_seams_and_their_corners() {
        for (x, y) in [(0, 0), (127, 63), (51, 0), (127, 11), (70, 49)] {
            for pattern in 0..512u32 {
                let mut g = [0; BANDS];
                for k in 0..9 {
                    if pattern & (1 << k) != 0 {
                        let (lane, b) = cell(x + k % 3 - 1, y + k / 3 - 1);
                        g[lane] |= b;
                    }
                }
                let n = (pattern & !16).count_ones();
                let expected = n == 3 || n == 2 && pattern & 16 != 0;
                let (lane, b) = cell(x, y);
                assert_eq!(generation(&g)[lane] & b != 0, expected);
            }
        }
    }

    #[test]
    fn a_short_note_between_steps_launches_a_ship_at_its_own_pitch() {
        let mut m = Music::default();
        for row in 0..12 {
            m.history[row][42] = 0.51;
            let mut g = [0; BANDS];
            sow(&mut g, &m, 11, 0);
            assert_eq!(g.iter().map(|c| c.count_ones()).sum::<u32>(), 9);
            assert!(g[40..45].iter().all(|x| *x != 0));
            m.history[row][42] = 0.;
        }
    }

    #[test]
    fn glider_returns_inverted_after_one_lap() {
        let mut g = [0; BANDS];
        plant(&mut g, 31, 21, GLIDER, true);
        let expected = g.map(u64::reverse_bits);
        for _ in 0..4 * BANDS {
            g = generation(&g);
        }
        assert_eq!(g, expected);
    }

    #[test]
    fn the_last_history_row_survives_the_change_of_plates() {
        let mut m = Music::default();
        for row in 0..ROWS {
            m.history[row][row % 128] = 0.8;
        }
        for next in [6, 60, 120, 180, 240] {
            m.next = next - 1;
            m.fraction = 1.;
            let a = colony(&m, 11);
            m.next = next % ROWS;
            m.fraction = 0.;
            let b = colony(&m, 11);
            assert!(a.iter().any(|&p| p > 0));
            assert!(a.iter().zip(b).all(|(&p, q)| p << 8 == (q & !255)));
        }
    }
}
