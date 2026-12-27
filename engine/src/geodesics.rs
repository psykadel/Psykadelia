//! Null rays in a Schwarzschild field, in units of the horizon radius.
//! The disc may turn freely. Spherical symmetry lets all pixels reuse this
//! family of planar orbits. Only built once per renderer, never per frame.
use std::f64::consts::PI;

pub(super) const WIDTH: u32 = 512;
pub(super) const HEIGHT: u32 = 129;
const STEPS: usize = HEIGHT as usize - 1;
const STEP: f64 = PI / STEPS as f64;
const CRITICAL: f64 = 2.598_076_211_353_316; // 3√3/2

// Parameterize by angle swept from the distant observer. u = 1/r,
// v = du/dφ. Initially u = 0 and v is the reciprocal impact parameter.
// Fourth-order Runge–Kutta keeps the unstable critical orbit in place.
fn advance(u: f64, v: f64) -> (f64, f64) {
    let acc = |u: f64| u * (1.5 * u - 1.);
    let a = acc(u);
    let vb = v + 0.5 * STEP * a;
    let b = acc(u + 0.5 * STEP * v);
    let vc = v + 0.5 * STEP * b;
    let c = acc(u + 0.5 * STEP * vb);
    let vd = v + STEP * c;
    let d = acc(u + STEP * vc);
    (
        u + STEP / 6. * (v + 2. * (vb + vc) + vd),
        v + STEP / 6. * (a + 2. * (b + c) + d),
    )
}

pub(super) fn paths() -> Vec<[f32; 4]> {
    let mut result = vec![[0.; 4]; (WIDTH * HEIGHT) as usize];
    for x in 0..WIDTH {
        // Sample densely on both sides of the photon ring.
        let offset = (x as f64 - 137.) / 85.;
        let impact = (CRITICAL + offset * offset.abs()).max(0.01);
        let (mut u, mut v) = (0., 1. / impact);
        let mut orbit = [0.; 2 * STEPS + 1];
        let mut sky = (0., 0.);
        // Very close to the ring, light can execute several turns
        // before escaping. A captured ray sees no background stars.
        for k in 1..=6 * STEPS {
            let (next, slope) = advance(u, v);
            if next <= 0. {
                let escape = (k as f64 - 1. + u / (u - next)) * STEP;
                sky = escape.sin_cos();
                break;
            }
            if next >= 1. {
                if k < orbit.len() {
                    orbit[k..].fill(1.);
                }
                break;
            }
            if k < orbit.len() {
                orbit[k] = next as f32;
            }
            (u, v) = (next, slope);
        }
        for y in 0..=STEPS {
            // Near and far crossings of the same tilted plane differ
            // by half a turn. The two radii share a single lookup.
            result[y * WIDTH as usize + x as usize] =
                [orbit[y], orbit[y + STEPS], sky.0 as f32, sky.1 as f32];
        }
    }
    result
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn critical_ray_spirals_to_the_photon_sphere() {
        let rays = paths();
        let at = |x: usize, y: usize| rays[y * WIDTH as usize + x];
        let phi0 = (1. / 3_f64.sqrt()).atanh();
        for row in 0..=STEPS {
            for side in 0..2 {
                let phi = (row + side * STEPS) as f64 * STEP;
                let expected = 2. / 3. - 1. / (0.5 * phi + phi0).cosh().powi(2);
                assert!((f64::from(at(137, row)[side]) - expected).abs() < 1e-6);
            }
        }
        for x in 0..WIDTH as usize {
            let [u, next, sin, cos] = at(x, 0);
            assert_eq!(u, 0.);
            assert_eq!(next, at(x, STEPS)[0]);
            let escaped = sin * sin + cos * cos;
            if x < 137 {
                assert_eq!(escaped, 0.);
            } else if x > 137 {
                assert!((escaped - 1.).abs() < 1e-6);
            }
        }
        assert_eq!(at(104, STEPS)[1], 1.);
        assert_eq!(at(228, STEPS)[1], 0.);
    }
}
