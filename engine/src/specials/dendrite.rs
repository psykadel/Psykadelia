//! A Lichtenberg figure. Grow competing discharge paths from the notes
//! on a shared edge. Each channel follows the least-resistance path
//! through a jittered sheet. A trunk carries the sum of its tips.
use std::cmp::Reverse;
use std::collections::BinaryHeap;

const W: usize = 89;
const H: usize = 139;
const N: usize = W * H;

// From, to, source frequency, path length, charge, speaker.
type Trace = [f32; 8];

struct Dust(u32);

impl Dust {
    fn grain(&mut self) -> u32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 17;
        self.0 ^= self.0 << 5;
        self.0
    }

    fn jitter(&mut self) -> f32 {
        ((self.grain() & 65535) as f32 / 65535. - 0.5) * 0.91
    }
}

fn surface(speaker: f32, seed: u32, branches: &mut Vec<Trace>) {
    let mut dust = Dust(seed);
    let points: Vec<_> = (0..N)
        .map(|i| {
            let col = i % W;
            let row = i / W;
            let x = if col == 0 {
                0.
            } else {
                col as f32 + dust.jitter()
            };
            let y = row as f32 + dust.jitter();
            (x, y, 5 + dust.grain() % 431)
        })
        .collect();
    let mut cost = vec![u32::MAX; N];
    let mut parent = vec![0; N];
    let mut length = vec![0.; N];
    let mut band = vec![0.; N];
    let mut next = BinaryHeap::new();
    // Plant the live edge with 16 separate contacts.
    for key in 0..16 {
        let i = W * (9 + key * 8);
        cost[i] = 0;
        band[i] = (key as f32 + 0.5) / 16.;
        next.push(Reverse((0, i)));
    }
    let mut reached = Vec::with_capacity(N);
    while let Some(Reverse((time, i))) = next.pop() {
        if time != cost[i] {
            continue;
        }
        reached.push(i);
        let (x, y, _) = points[i];
        let (u, v) = (i % W, i / W);
        for q in v.saturating_sub(1)..=(v + 1).min(H - 1) {
            for p in u.saturating_sub(1)..=(u + 1).min(W - 1) {
                let j = q * W + p;
                if cost[j] <= time {
                    continue;
                }
                let (a, b, r) = points[j];
                let distance = ((x - a) * (x - a) + (y - b) * (y - b)).sqrt();
                // A short return path to the closest contact biases growth
                // without a hard border between adjacent notes.
                let dy = b - (5. + 128. * band[i]);
                let at = time + 1 + ((0.311 + distance) * r as f32 + 6.31 * dy * dy) as u32;
                if at < cost[j] {
                    cost[j] = at;
                    parent[j] = i;
                    length[j] = length[i] + distance;
                    band[j] = band[i];
                    next.push(Reverse((at, j)));
                }
            }
        }
    }

    let position = |i: usize| {
        let (x, y, _) = points[i];
        [x / (W - 1) as f32, (y - 69.) / 64.]
    };
    // Run the current back to its contact. Retain only the connected
    // branches that served at least one tip, in leaf-to-root order.
    let mut load = vec![0u32; N];
    for &i in reached.iter().rev() {
        if cost[i] == 0 {
            continue;
        }
        if dust.grain() % 10 == 0 || (i % W == W - 1 && i / W % 4 == 0) {
            load[i] += 1;
        }
        if load[i] == 0 {
            continue;
        }
        let j = parent[i];
        load[j] += load[i];
        let [x, y] = position(j);
        let [a, b] = position(i);
        branches.push([
            x,
            y,
            a,
            b,
            band[i],
            length[i],
            (load[i] as f32).sqrt(),
            speaker,
        ]);
    }
}

pub(super) fn plate() -> Vec<Trace> {
    let mut branches = Vec::new();
    surface(-1., 0x1703_ab97, &mut branches);
    surface(1., 0x7b30_31ef, &mut branches);
    branches
}

#[test]
fn every_tip_drains_to_one_of_the_live_contacts() {
    let traces = plate();
    let point = |x: f32, y: f32, side: f32| (x.to_bits(), y.to_bits(), side.to_bits());
    let mut terminals = std::collections::HashMap::new();
    for [_, _, x, y, band, age, current, side] in &traces {
        assert!(terminals
            .insert(point(*x, *y, *side), (*band, *age, *current))
            .is_none());
    }
    let mut roots = [[false; 16]; 2];
    for [x, y, _, _, band, age, current, side] in traces {
        assert!(age > 0. && age < 220. && current >= 1.);
        if let Some(&(root, earlier, charge)) = terminals.get(&point(x, y, side)) {
            assert!(earlier < age && current <= charge);
            assert_eq!(root, band);
        } else {
            assert_eq!(x, 0.);
            roots[usize::from(side > 0.)][(band * 16.) as usize] = true;
        }
    }
    assert_eq!(roots, [[true; 16]; 2]);
}
