//! Two pigments diffuse over a surface with no boundary. Rebuild
//! the field from a short window of the spectrum. A missed drawing
//! or a repeated snapshot doesn't change the age of the pattern.
use crate::analysis::{Music, BANDS, ROWS};

const H: usize = 64;
const W: usize = BANDS;
const PITCH: usize = W + 2;
const CELLS: usize = (H + 2) * PITCH;
const AGE: usize = 96;
pub(super) const WORDS: usize = W * H;
struct Plate {
    a: Vec<f32>,
    b: Vec<f32>,
}
impl Plate {
    fn new() -> Self {
        Self {
            a: vec![1.; CELLS],
            b: vec![0.; CELLS],
        }
    }
    fn wrap(&mut self) {
        for sheet in [&mut self.a, &mut self.b] {
            for row in sheet.chunks_exact_mut(PITCH) {
                row[0] = row[W];
                row[W + 1] = row[1];
            }
            sheet.copy_within(H * PITCH..(H + 1) * PITCH, 0);
            sheet.copy_within(PITCH..2 * PITCH, (H + 1) * PITCH);
        }
    }
}

// A nine-point Gray-Scott step. The halo makes the stencil identical
// at every site, including the two seams of the torus.
fn diffuse(plate: &mut Plate, out: &mut Plate, feed: f32, loss: f32) {
    plate.wrap();
    // Update the side padding as well. The next wrap replaces it.
    // Separate planes let the compiler vectorize one contiguous run.
    let a = &plate.a[..CELLS];
    let b = &plate.b[..CELLS];
    let c = &mut out.a[..CELLS];
    let d = &mut out.b[..CELLS];
    for i in PITCH + 1..CELLS - PITCH - 1 {
        let lap = |v: &[f32]| {
            let n = i - PITCH;
            let s = i + PITCH;
            let sides = v[n] + v[s] + v[i - 1] + v[i + 1];
            let corners = v[n - 1] + v[n + 1] + v[s - 1] + v[s + 1];
            0.2 * sides + 0.05 * corners - v[i]
        };
        let x = a[i];
        let y = b[i];
        let transfer = x * y * y;
        c[i] = x + lap(a) - transfer + feed * (1. - x);
        d[i] = y + 0.5 * lap(b) + transfer - (feed + loss) * y;
    }
}

fn spots(plate: &mut Plate, variation: u8) {
    let mut seed = 107943 + u32::from(variation);
    let mut roll = || {
        seed = seed.wrapping_mul(1664525).wrapping_add(1013904223);
        (seed >> 16) as usize
    };
    for _ in 0..51 {
        let x = roll() % W;
        let y = roll() % H;
        let span = 3 + roll() % 4;
        for j in 0..span {
            for i in 0..span {
                let q = (1 + (y + j) % H) * PITCH + 1 + (x + i) % W;
                plate.a[q] = 0.17;
                plate.b[q] = 0.71;
            }
        }
    }
}

fn pen(plate: &mut Plate, music: &Music, row: usize, age: usize) {
    // Roll two pens round opposite sides of the ring. An attack
    // leaves a sharp mark. Held notes also deposit some colour.
    let softness = (age as f32 / 21.).min(1.);
    // Sample in between writes, including the live spectrum that
    // will enter the newest row. Advance the pens by the same
    // fraction so neither colour nor latitude jumps on a write.
    let f = music.fraction;
    let next = (row + 1) % ROWS;
    let (levels, details) = if next == music.next {
        (&music.spectrum, &music.detail)
    } else {
        (&music.history[next], &music.retained[next])
    };
    let mix = |a: f32, b: f32| a * (1. - f) + b * f;
    for x in 0..W {
        let level = mix(music.history[row][x], levels[x]);
        let a = music.retained[row][x].to_le_bytes();
        let b = details[x].to_le_bytes();
        let pan = mix(a[0] as f32, b[0] as f32) / 255.;
        let hit = mix(a[2] as f32, b[2] as f32) / 255.;
        let ink = (0.233 * level + 0.537 * hit).min(0.79) * softness;
        // A helical stroke visits every latitude once per circuit.
        let position = (row * H + x * (ROWS / 2)) as f32 + f * H as f32;
        let y = position as usize / ROWS;
        let offset = (position - (y * ROWS) as f32) / ROWS as f32;
        for (side, amount) in [(0, 1. - pan), (H / 2, pan)] {
            for (height, weight) in [(y, 1. - offset), (y + 1, offset)] {
                let index = (1 + (height + side) % H) * PITCH + 1 + x;
                let a = ink * (0.23 + 0.77 * amount) * weight;
                plate.a[index] *= 1. - a;
                plate.b[index] += a * (0.791 - plate.b[index]);
            }
        }
    }
}

pub(super) fn develop(m: &Music, variation: u8) -> Vec<u32> {
    let mut plate = Plate::new();
    let mut spare = Plate::new();
    spots(&mut plate, variation);
    for i in 0..AGE {
        let row = (m.next + ROWS - AGE + i) % ROWS;
        pen(&mut plate, m, row, i);
        diffuse(&mut plate, &mut spare, 0.055, 0.062);
        std::mem::swap(&mut plate, &mut spare);
    }
    plate.wrap();
    // RG holds concentration, BA the derivatives of the raised
    // pigment. The little-endian bytes map to unpack4x8unorm.
    let mut relief = Vec::with_capacity(WORDS);
    let byte = |f: f32| (f * 255. + 0.5) as u8;
    for j in 1..H + 1 {
        for i in 1..W + 1 {
            let q = j * PITCH + i;
            let (x, y) = (plate.a[q], plate.b[q]);
            let du = plate.b[q + 1] - plate.b[q - 1];
            let dv = plate.b[q + PITCH] - plate.b[q - PITCH];
            relief.push(u32::from_le_bytes([
                byte(x),
                byte(y),
                byte(0.5 + du),
                byte(0.5 + dv),
            ]));
        }
    }
    relief
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn one_mark_diffuses_around_both_seams() {
        let mut plate = Plate::new();
        let mut out = Plate::new();
        plate.b[PITCH + 1] = 0.5;
        diffuse(&mut plate, &mut out, 0.055, 0.062);
        let on_edge = out.b[PITCH + 2];
        assert!(on_edge > 0.);
        assert_eq!(out.b[PITCH + W], on_edge);
        assert_eq!(out.b[H * PITCH + 1], on_edge);
        assert_eq!(out.b[H * PITCH + W], on_edge * 0.25);
    }

    #[test]
    fn developing_across_the_last_write_preserves_every_pixel() {
        let mut m = Music::default();
        m.next = ROWS - 1;
        m.spectrum[18..26].fill(0.73);
        m.detail[19] = 183 << 16;
        for j in 1..=AGE {
            m.history[m.next - j][j] = 0.77;
            m.retained[m.next - j][j] = (j as u32) << 16 | 231;
        }
        m.fraction = 1.;
        let last = develop(&m, 71);
        m.history[m.next] = m.spectrum;
        m.retained[m.next] = m.detail;
        m.next = 0;
        m.fraction = 0.;
        assert_eq!(last, develop(&m, 71));
    }

    #[test]
    fn ear_and_age_choose_the_turn_of_the_helix() {
        let mut m = Music::default();
        let blank = develop(&m, 17);
        assert_eq!(blank.len(), WORDS);
        m.history[ROWS - 1][8] = 1.;
        m.retained[ROWS - 1][8] = 255 << 16;
        let left = develop(&m, 17);
        m.retained[ROWS - 1][8] |= 255;
        let right = develop(&m, 17);
        let tint = |p: &[u32], y: usize| p[W * y + 8].to_le_bytes()[1];
        assert!(tint(&left, 4) > tint(&right, 4));
        assert!(tint(&right, 4 + H / 2) > tint(&left, 4 + H / 2));
        assert_eq!(right, develop(&m, 17));
        m.next = AGE;
        assert_eq!(blank, develop(&m, 17));
    }
}
