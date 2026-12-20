//! A phase portrait for the long-exposure pens. Integrate Lorenz's convection
//! equations once when making the bind group. The shader moves along the
//! stored trajectory and samples the music without integrating on the GPU.

type State = [f64; 3];

fn rate([x, y, z]: State) -> State {
    [10.0 * (y - x), x * (28.0 - z) - y, x * y - (8.0 / 3.0) * z]
}

fn advance(p: State) -> State {
    const H: f64 = 0.01;
    let next = |d: State, dt: f64| std::array::from_fn(|i| p[i] + dt * d[i]);
    let a = rate(p);
    let b = rate(next(a, H / 2.0));
    let c = rate(next(b, H / 2.0));
    let d = rate(next(c, H));
    std::array::from_fn(|i| p[i] + H / 6.0 * (a[i] + 2.0 * (b[i] + c[i]) + d[i]))
}

pub(super) fn trajectory() -> Vec<[f32; 4]> {
    let mut p = [4.0, 7.0, 15.0];
    // Start on the attractor, after the large transients have settled.
    for _ in 0..1600 {
        p = advance(p);
    }
    (0..4096)
        .map(|_| {
            p = advance(p);
            let [x, y, z] = p;
            let speed = rate(p).iter().map(|v| v * v).sum::<f64>().sqrt();
            [x as f32, y as f32, z as f32, (speed / 320.0) as f32]
        })
        .collect()
}

#[test]
fn paths_traverse_both_lobes_and_fit_the_pen_buffer() {
    let path = trajectory();
    assert_eq!(path.len(), 4096);
    assert!(path.iter().all(|&[x, y, z, s]| {
        x.abs() < 24. && y.abs() < 32. && (0.0..52.0).contains(&z) && (0.0..2.0).contains(&s)
    }));
    for side in [-1., 1.] {
        assert!(path.iter().filter(|p| p[0] * side > 7.).count() > 300);
    }
}
