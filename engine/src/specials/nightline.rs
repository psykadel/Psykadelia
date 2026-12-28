//! Nightline. Horizontal and vertical spines are indexed by their position
//! in the spectrum. Train age is measured along the track, so the
//! cars have the same speed on the 45-degree sections.
use std::collections::BTreeMap;

type Stop = (i8, i8);
type Sample = [f32; 8];

#[rustfmt::skip]
const CITY: [&[Stop]; 12] = [
    &[(-26,-9), (-14,-9), (-12,-7), (-6,-7), (-4,-9), (4,-9), (7,-6), (14,-6), (16,-8), (26,-8)],
    &[(-26,-6), (-15,-6), (-13,-4), (-5,-4), (-3,-6), (3,-6), (8,-1), (17,-1), (19,1), (26,1)],
    &[(-26,-3), (-17,-3), (-15,-1), (-8,-1), (-6,1), (5,1), (10,-4), (15,-4), (20,-9), (26,-9)],
    &[(-26,3), (-19,3), (-14,-2), (-11,-2), (-10,-3), (5,-3), (11,3), (18,3), (20,5), (26,5)],
    &[(-26,5), (-16,5), (-12,1), (-9,1), (-6,4), (2,4), (4,6), (11,6), (14,9), (26,9)],
    &[(-26,8), (-17,8), (-15,6), (-9,6), (-6,9), (-2,9), (3,4), (12,4), (15,7), (26,7)],
    &[(-26,11), (-10,11), (-5,6), (-3,6), (0,9), (5,9), (9,5), (17,5), (20,2), (26,2)],
    &[(-15,-21), (-15,-8), (-10,-3), (-10,3), (-13,6), (-13,21)],
    &[(-5,-21), (-5,-11), (-8,-8), (-8,-6), (-5,-3), (-5,2), (-8,5), (-8,21)],
    &[(1,-21), (1,-5), (-2,-2), (-2,5), (1,8), (1,21)],
    &[(6,-21), (6,-11), (3,-8), (3,-2), (6,1), (6,9), (4,11), (4,21)],
    &[(11,-21), (11,-11), (14,-8), (14,2), (10,6), (10,21)],
];

fn stations(line: &[Stop]) -> Vec<Stop> {
    let mut out = vec![line[0]];
    for pair in line.windows(2) {
        let [(x, y), (u, v)] = [pair[0], pair[1]];
        let dx = u - x;
        let dy = v - y;
        let steps = dx.abs().max(dy.abs());
        for k in 1..=steps {
            out.push((x + dx.signum() * k, y + dy.signum() * k));
        }
    }
    out
}

fn delta((x, y): Stop, (u, v): Stop) -> (f32, f32) {
    (f32::from(u - x), f32::from(v - y))
}

fn distance(a: Stop, b: Stop) -> f32 {
    let (dx, dy) = delta(a, b);
    dx.hypot(dy)
}

pub(super) fn plan() -> (Vec<Sample>, Vec<Sample>) {
    let mut track = Vec::new();
    let mut junctions = BTreeMap::<Stop, Vec<(f32, f32, bool)>>::new();
    for (i, line) in CITY.into_iter().enumerate() {
        let route = [0, 2, 4, 6, 8, 10, 11, 1, 3, 5, 7, 9][i] as f32;
        let stops = stations(line);
        let start = stops
            .iter()
            .position(|&(x, y)| if i < 7 { x == 0 } else { y == 0 })
            .unwrap();
        let mut mile = -stops[..=start]
            .windows(2)
            .map(|p| distance(p[0], p[1]))
            .sum::<f32>();
        let last = stops.len() - 1;
        for (j, &point) in stops.iter().enumerate() {
            let mark = j == 0 || j == last || j == start || j.abs_diff(start) % 3 == 0;
            junctions
                .entry(point)
                .or_default()
                .push((route, mile, mark));
            let prev = stops[j.saturating_sub(1)];
            let next = stops[(j + 1).min(last)];
            let span = distance(point, next);
            let (dx, dy) = delta(point, next);
            // Miter the corners. Extra samples between stops carry
            // moving sound and let long straights bend under the lens.
            let steps = if j == last { 1 } else { 8 };
            for k in 0..steps {
                let t = k as f32 / 8.;
                let x = f32::from(point.0) + t * dx;
                let y = f32::from(point.1) + t * dy;
                let (u, v) = if k == 0 { delta(prev, next) } else { (dx, dy) };
                let n = u.hypot(v);
                for side in [-1., 1.] {
                    let sample = [
                        x,
                        y,
                        u / n,
                        v / n,
                        route,
                        mile + span * t,
                        side,
                        t * (1. - t) * 4.,
                    ];
                    if (j == 0 && k == 0 && side < 0.) || (j == last && side > 0.) {
                        track.push(sample);
                    }
                    track.push(sample);
                }
            }
            mile += span;
        }
    }
    let mut stops = Vec::new();
    for ((x, y), routes) in junctions {
        let (a, b, mark) = routes[0];
        let transfer = routes.len() > 1;
        if transfer || mark {
            let (c, d, _) = routes[usize::from(transfer)];
            stops.push([
                f32::from(x),
                f32::from(y),
                a,
                b,
                c,
                d,
                if transfer { 1. } else { 0. },
                0.,
            ]);
        }
    }
    (track, stops)
}

#[test]
fn map_crossings_join_distinct_routes() {
    let mut visits = BTreeMap::<Stop, usize>::new();
    for line in CITY {
        for pair in line.windows(2) {
            let (x, y) = delta(pair[0], pair[1]);
            assert!(x != 0. || y != 0.);
            assert!(x == 0. || y == 0. || x.abs() == y.abs());
        }
        for point in stations(line) {
            *visits.entry(point).or_default() += 1;
        }
    }
    assert!(visits.values().all(|&n| n <= 2));
    let (tracks, hubs) = plan();
    assert!(tracks.iter().flatten().all(|v| v.is_finite()));
    assert_eq!(
        hubs.iter().filter(|h| h[6] > 0.).count(),
        visits.values().filter(|&&n| n == 2).count()
    );
}
