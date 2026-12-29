//! Sand on a resonating square plate. Superpose two orthogonal
//! standing waves with the same eigenfrequency, then blend between
//! neighbouring modes. Work from the same dusting of sand every time
//! so a dropped picture or a seek doesn't change the experiment.
use crate::analysis::{Music, ROWS};
use std::f32::consts::PI;

pub(super) const GRAINS: usize = 8192;
const N: usize = 256;
const MODES: [(u8, u8); 7] = [(1, 3), (2, 5), (3, 7), (2, 9), (4, 7), (5, 9), (1, 6)];

struct Mode {
    basis: [[f32; 4]; N + 1],
    weight: f32,
    ratio: f32,
    stiffness: f32,
}

impl Mode {
    fn new(order: (u8, u8), weight: f32, ratio: f32) -> Self {
        let a = PI * f32::from(order.0);
        let b = PI * f32::from(order.1);
        let basis = std::array::from_fn(|i| {
            let t = i as f32 / N as f32;
            let (s, c) = (a * t).sin_cos();
            let (v, u) = (b * t).sin_cos();
            [c, u, -a * s, -b * v]
        });
        Self {
            basis,
            weight,
            ratio,
            stiffness: weight * (a * a + b * b),
        }
    }

    #[inline]
    fn sample(&self, x: f32) -> [f32; 4] {
        let q = x * N as f32;
        let i = (q as usize).min(N - 1);
        let f = q - i as f32;
        let a = self.basis[i];
        let b = self.basis[i + 1];
        std::array::from_fn(|k| a[k] + (b[k] - a[k]) * f)
    }

    #[inline]
    fn field(&self, x: f32, y: f32) -> [f32; 3] {
        let [p, q, u, v] = self.sample(x);
        let [s, t, m, n] = self.sample(y);
        let r = self.ratio;
        [p * t + r * q * s, u * t + r * v * s, p * n + r * q * m].map(|v| v * self.weight)
    }
}

// A held overlap of bass and upper partials changes the balance of
// the crossing waves. Use a raised-cosine window with two quiet ends
// to move the nodes slowly. Impulses launch grains in the vertex stage.
fn overlap(m: &Music) -> f32 {
    const W: usize = 84;
    let mut sum = 0.;
    for i in 0..W {
        let row = &m.history[(m.next + ROWS - W + i) % ROWS];
        let low = row[..46].iter().sum::<f32>() / 46.;
        let high = row[73..].iter().sum::<f32>() / 55.;
        let phase = PI * (i as f32 + 1. - m.fraction) / W as f32;
        sum += phase.sin().powi(2) * (low * high).sqrt();
    }
    (10. * sum / W as f32).tanh()
}

struct Plate(Mode, Mode);

impl Plate {
    fn drive(age: f32, variation: u8, force: f32) -> Self {
        let beat = age * 0.213 + 0.173 * force;
        let i = beat.floor() as usize + variation as usize;
        let f = ((beat.fract() - 0.269) / 0.633).clamp(0., 1.);
        let fade = f * f * (3. - 2. * f);
        let make = |j: usize, w: f32| {
            let sign = if j % 2 == 0 { -1. } else { 1. };
            let mix = 0.779 + 0.23 * force + 0.127 * (age * 0.79 + j as f32).cos();
            Mode::new(MODES[j % MODES.len()], w, sign * mix)
        };
        Self(make(i, 1. - fade), make(i + 1, fade))
    }

    // Follow the gradient of squared displacement. A regularised
    // step limits travel near extrema and at the crossing of two
    // nodal lines. The lighter dust drifts in the opposite direction.
    #[inline]
    fn settle(&self, position: &mut [[f32; 2]]) {
        let scale = self.0.stiffness + self.1.stiffness;
        for _ in 0..4 {
            for (i, p) in position.iter_mut().enumerate() {
                let [x, y] = *p;
                let dust = i % 8 == 7;
                let (drag, rate) = if dust {
                    (0.553, 0.617)
                } else {
                    (0.147, -0.841)
                };
                let [h, u, v] = self.0.field(x, y);
                let [k, a, b] = self.1.field(x, y);
                let dx = u + a;
                let dy = v + b;
                let step = rate * (h + k) / (dx * dx + dy * dy + drag * scale);
                p[0] = (x + dx * step).clamp(0., 1.);
                p[1] = (y + dy * step).clamp(0., 1.);
            }
        }
    }
}

pub(super) fn scatter(m: &Music, age: f32, variation: u8) -> Vec<u32> {
    let plate = Plate::drive(age, variation, overlap(m));
    // Two incommensurate steps from the plastic constant spread the
    // seeds without a visible grid. Keep both coordinates at 16 bits.
    let unit = |i: u32, stride: u32| i.wrapping_mul(stride) as f32 / 4294967296.;
    let mut points = Vec::with_capacity(GRAINS);
    let pack = |a: f32| (a * 65535. + 0.5) as u32;
    // Advance a batch together so one lookup can start while its
    // neighbour waits for the basis coefficients. The final grain in
    // each group of eight is fine powder, as in chScatter.
    const BATCH: usize = 128;
    const _: () = assert!(GRAINS % BATCH == 0 && BATCH % 8 == 0);
    for start in (0..GRAINS).step_by(BATCH) {
        let mut batch: [[f32; 2]; BATCH] = std::array::from_fn(|j| {
            let i = (start + j + 1) as u32;
            [unit(i, 0xc13f_a9a9), unit(i, 0x91e1_0da5)]
        });
        plate.settle(&mut batch);
        points.extend(batch.map(|[a, b]| pack(a) | (pack(b) << 16)));
    }
    points
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn coarse_sand_finds_nodes_and_fine_dust_leaves_them() {
        for &mode in &MODES {
            let plate = Plate(Mode::new(mode, 1., -0.897), Mode::new(mode, 0., 1.));
            let mut before = 0.;
            let mut heavy = 0.;
            let mut fine = 0.;
            for i in 0..4096 {
                let x = (i % 64) as f32 / 64. + 0.007;
                let y = (i / 64) as f32 / 64. + 0.009;
                let motion = |[a, b]: [f32; 2]| plate.0.field(a, b)[0].abs();
                before += motion([x, y]);
                let mut points = [[x, y]; 8];
                plate.settle(&mut points);
                heavy += motion(points[0]);
                fine += motion(points[7]);
            }
            assert!(
                heavy < 0.2 * before && fine > 1.53 * before,
                "{mode:?}: before {before}, sand {heavy}, dust {fine}"
            );
        }
    }

    #[test]
    fn a_new_row_has_no_jump_at_the_history_seam() {
        let mut m = Music::default();
        m.next = ROWS - 1;
        for (i, row) in m.history.iter_mut().enumerate() {
            row.fill((i % 13) as f32 / 13.);
        }
        m.fraction = 1.;
        let force = overlap(&m);
        m.history[ROWS - 1].fill(0.91);
        m.next = 0;
        m.fraction = 0.;
        assert!((overlap(&m) - force).abs() < 0.000001);
    }

    #[test]
    fn mixed_registers_steer_the_plate_without_a_render_clock() {
        let mut m = Music::default();
        let first = scatter(&m, 10., 7);
        for row in &mut m.history {
            row[..39].fill(0.7);
        }
        assert_eq!(scatter(&m, 10., 7), first);
        for row in &mut m.history {
            row[81..96].fill(0.47);
        }
        let chord = scatter(&m, 10., 7);
        assert!(first.iter().zip(&chord).filter(|(a, b)| a != b).count() > GRAINS / 2);
        let _ = scatter(&m, 17., 53);
        assert_eq!(scatter(&m, 10., 7), chord);
    }
}
