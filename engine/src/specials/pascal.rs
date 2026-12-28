//! Pascal. Send the two channels through independent Rule 90 looms.
//! One generation represents four rows of the audio history. Each bit
//! covers two adjacent bands. Nothing persists across listening sessions.
use crate::analysis::{Music, BANDS, ROWS};

const STEP: usize = 4;
const CELLS: usize = 64;
pub(super) const HEIGHT: usize = 28;
pub(super) type Cloth = [[u32; 4]; HEIGHT];

fn evolve(word: u64) -> u64 {
    word.rotate_left(1) ^ word.rotate_right(1)
}

// Start a triangle on an attack. Thread a sustained sound back through
// once every few generations so even a held note makes a pattern.
// Take the strongest peak in each octave-sized span, separately per ear.
fn seeds(m: &Music, start: usize) -> [u64; 2] {
    let mut masks = [0u64; 2];
    for group in 0..8 {
        let mut strongest = [0.089; 2];
        let mut place = [0; 2];
        let hold = (start / STEP + group) % 5 == 0;
        for j in start..start + STEP {
            for b in 16 * group..16 * (group + 1) {
                let info = m.retained[j][b];
                let right = (info & 255) as f32 / 255.;
                let attack = ((info >> 16) & 255) as f32 / 255.;
                let level = m.history[j][b];
                let gain = (if hold { 0.91 } else { 0.117 }) * level + 0.81 * attack;
                for (channel, balance) in [1. - right, right].into_iter().enumerate() {
                    let weight = balance * gain;
                    if weight > strongest[channel] {
                        strongest[channel] = weight;
                        place[channel] = 1 << (b / 2);
                    }
                }
            }
        }
        for (mask, bits) in masks.iter_mut().zip(place) {
            *mask |= bits;
        }
    }
    masks
}

pub(super) fn weave(m: &Music) -> Cloth {
    const _: () = assert!(BANDS == 2 * CELLS && ROWS == STEP * (HEIGHT + CELLS / 2));
    let mut pattern = [[0; 4]; HEIGHT];
    let mut state = [0u64; 2];
    let end = m.next - m.next % STEP;
    // The two neighbors cancel after 32 generations on a ring of
    // 64 cells. Exactly 31 earlier generations therefore suffice to
    // reconstruct the whole visible panel, even after a dropped frame.
    // Leave the partial group at the head for the live seam.
    for age in (0..HEIGHT + CELLS / 2 - 1).rev() {
        let start = (end + ROWS - (age + 1) * STEP) % ROWS;
        let notes = seeds(m, start);
        for (cell, seed) in state.iter_mut().zip(notes) {
            *cell = evolve(*cell) ^ seed;
        }
        if age < HEIGHT {
            let [l, r] = state;
            pattern[age] = [l as u32, (l >> 32) as u32, r as u32, (r >> 32) as u32];
        }
    }
    pattern
}

#[test]
fn one_attack_grows_pascal_triangles_in_just_one_ear() {
    let mut m = Music::default();
    // One high note on the right. The 8th generation is two
    // individual stitches, the 7th generation is eight of them.
    let j = ROWS - 9 * STEP;
    m.retained[j][80] = 255 | (255 << 16);
    let panel = weave(&m);
    for (age, [l0, l1, r0, r1]) in panel.into_iter().enumerate() {
        assert_eq!([l0, l1, r0], [0; 3]);
        let columns = [
            0x10001, 0xaaaa, 0x4444, 0x2828, 0x1010, 0x0aa0, 0x0440, 0x0280, 0x0100,
        ];
        assert_eq!(r1, columns.get(age).copied().unwrap_or(0));
    }
}

#[test]
fn incomplete_rows_do_not_rewrite_the_past() {
    let mut m = Music::default();
    for (j, row) in m.retained.iter_mut().enumerate() {
        let i = (19 * j + j / 7) % BANDS;
        row[i] = (j % 256) as u32 | (251 << 16);
    }
    m.next = ROWS - STEP;
    let first = weave(&m);
    for i in 1..STEP {
        m.retained[ROWS - STEP + i - 1].fill(127 | (135 << 16));
        m.next += 1;
        assert_eq!(weave(&m), first);
    }
    m.next = 0;
    assert_eq!(weave(&m)[1..], first[..HEIGHT - 1]);
    let mut bits = 0xb176d8a12ae1a379;
    for _ in 0..CELLS / 2 {
        bits = evolve(bits);
    }
    assert_eq!(bits, 0);
}
