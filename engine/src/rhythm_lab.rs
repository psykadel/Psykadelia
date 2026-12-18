//! PCM-only rhythm trials. Each score has separate timestamps for the
//! reference grid, the actual performances and the observations. No annotation
//! reaches the analyzer. All mixes and drums are generated from scratch.
use super::*;
use crate::analysis::{Analyzer, HOP};
use std::f32::consts::TAU;

const RATE: usize = 48000;
fn noise(n: usize) -> f32 {
    let mut h = (n as u32).wrapping_mul(0x9e3779b9);
    h ^= h >> 16;
    h = h.wrapping_mul(0x85ebca6b);
    ((h ^ (h >> 13)) >> 8) as f32 / 8388608. - 1.
}

#[derive(Clone, Copy)]
struct Score {
    name: &'static str,
    bpm: f32,
    kick: &'static str,
    snare: &'static str,
    hat: &'static str,
    // Subdivision time, jitter, sustained bass, dynamics and final tempo
    swing: f32,
    drift: f32,
    sub: f32,
    drive: f32,
    dest: f32,
}

const FLOOR: Score = Score {
    name: "floor",
    bpm: 124.,
    kick: "X...x...x...x...",
    snare: "....x.......x...",
    hat: "x.X.x.X.x.X.x.X.",
    swing: 0.5,
    drift: 0.,
    sub: 0.09,
    drive: 1.,
    dest: 0.,
};

const BACKBEAT: Score = Score {
    name: "backbeat",
    bpm: 141.,
    kick: "X.......x.x.....",
    snare: "....X.......X...",
    hat: "X.x.X.x.X.x.X.x.",
    drift: 0.007,
    ..FLOOR
};

const TAKES: &[Score] = &[
    FLOOR,
    BACKBEAT,
    Score {
        name: "skank",
        bpm: 79.,
        kick: "........X.......",
        snare: "....x.......X...",
        hat: "g.X.g.X.g.X.g.X.",
        ..BACKBEAT
    },
    Score {
        name: "half",
        bpm: 148.,
        kick: "X......x..x....g",
        snare: "........X.......",
        hat: "X.x.X.xxX.x.Xxxx",
        ..FLOOR
    },
    Score {
        name: "swing",
        bpm: 96.,
        kick: "X.....x.x.......",
        snare: "....X......gX...",
        hat: "X.x.x.x.X.x.x.x.",
        swing: 0.636,
        ..BACKBEAT
    },
    Score {
        name: "break",
        bpm: 173.,
        kick: "X.........x.....X.....g...x.....",
        snare: "....X..g....X.......X..g....X.g.",
        hat: "X.x.X.x.X.x.X.x.X.x.X.x.X.x.X.xx",
        sub: 0.163,
        drive: 1.54,
        ..FLOOR
    },
    Score {
        name: "trap",
        bpm: 73.,
        kick: "X..x......x..g..X.....x..x......",
        snare: "....X.......X.......X.......X...",
        hat: "XxxxXxXxXxXxXxxx",
        swing: 0.537,
        sub: 0.157,
        drive: 1.66,
        ..BACKBEAT
    },
    Score {
        name: "clave",
        bpm: 111.,
        kick: "X..x..x...x.x...",
        snare: "....X.......X.g.",
        hat: "g.X.g.X.g.X.g.X.",
        sub: 0.17,
        drive: 1.4,
        ..BACKBEAT
    },
    Score {
        name: "3/4",
        bpm: 86.,
        kick: "X...........",
        snare: "....X...x...",
        hat: "X.x.X.x.X.x.",
        ..BACKBEAT
    },
    Score {
        name: "shuffle",
        bpm: 134.,
        kick: "X...x...x...x...",
        snare: "....X.......X...",
        hat: "X...x.x.X...x.x.",
        swing: 0.665,
        drift: 0.012,
        drive: 2.32,
        ..FLOOR
    },
    Score {
        name: "accelerate",
        bpm: 91.,
        dest: 125.,
        drift: 0.005,
        ..BACKBEAT
    },
    Score {
        name: "ease",
        bpm: 154.,
        dest: 107.,
        drift: 0.009,
        ..FLOOR
    },
    Score {
        name: "limit",
        bpm: 118.,
        sub: 0.31,
        drive: 2.79,
        drift: 0.004,
        ..BACKBEAT
    },
    Score {
        name: "indie",
        bpm: 161.,
        kick: "X.......x.......",
        snare: "....X.......X...",
        hat: "X.x.X.x.X.x.X.x.",
        drift: 0.011,
        drive: 1.7,
        ..BACKBEAT
    },
    Score {
        name: "soft",
        bpm: 113.,
        drift: 0.004,
        drive: 0.019,
        sub: 0.037,
        ..FLOOR
    },
];

struct Take {
    samples: Vec<[f32; 2]>,
    grid: Vec<f32>,
    performed: [Vec<f32>; 3],
}

fn generate(score: Score, count: usize, rate: usize, seed: usize) -> Take {
    let mut grid = vec![0.281];
    for n in 0..count {
        let x = n as f32 / count as f32;
        let dest = if score.dest > 0. {
            score.dest
        } else {
            score.bpm
        };
        let bpm = score.bpm + (dest - score.bpm) * x;
        grid.push(grid[n] + 60. / bpm);
    }
    let length = (grid[count] * rate as f32) as usize;
    let mut samples = vec![[0.; 2]; length];
    let mut performed: [Vec<f32>; 3] = Default::default();
    // Legato bass with vibrato plus an off-centre sustained pad. There
    // are places the kick opposes the bass acoustically on both channels.
    for (n, x) in samples.iter_mut().enumerate() {
        let t = n as f32 / rate as f32;
        let r = TAU * t;
        let a = score.sub * (40.75 * r + 0.29 * (4.8 * r).sin()).sin();
        let b = (145. * r).sin() * 0.035 + (220. * r).cos() * 0.059;
        let c = (325.1 * r + 0.17 * (1.8 * r).cos()).sin() * 0.046;
        let bed = unit(t * 8.);
        *x = [(a + b + 0.66 * c) * bed, (a + 0.61 * b + c) * bed];
    }
    for n in 0..count {
        let period = grid[n + 1] - grid[n];
        let mut play = |index: usize, id: usize, velocity: f32| {
            let step = [0., 0.5 * score.swing, score.swing, 0.5 + 0.5 * score.swing][index];
            let jitter = noise(seed + 61 * n + 137 * index + 187 * id) * score.drift;
            let start = grid[n] + period * step + jitter;
            let i0 = (start * rate as f32).round() as usize;
            if velocity >= 0.6 {
                performed[id].push(i0 as f32 / rate as f32);
            }
            let level = velocity * (0.95 + 0.14 * noise(i0 + 187)) * [0.68, 0.46, 0.18][id];
            let frames = ([0.41, 0.28, 0.13][id] * rate as f32) as usize;
            for (i, x) in samples[i0..].iter_mut().take(frames).enumerate() {
                let t = i as f32 / rate as f32;
                let w = noise(seed + i0 + i);
                let value = match id {
                    0 => {
                        let tone = 42.6 + 7. * noise(i0);
                        let cycle = TAU * (tone * t + 1.74 * (1. - (-56. * t).exp()));
                        (cycle.sin() + 0.097 * (2.024 * cycle).sin()) * (-13.6 * t).exp()
                            + 0.107 * w * (-211. * t).exp()
                    }
                    1 => {
                        let knock = (TAU * (188. * t + 0.81 * (1. - (-94. * t).exp()))).sin();
                        0.56 * knock * (-26. * t).exp() + 0.87 * w * (-19. * t).exp()
                    }
                    _ => {
                        let h = w - 0.79 * noise(seed + i0 + i - 1);
                        (0.7 * h + 0.29 * (TAU * 8621. * t).sin()) * (-63. * t).exp()
                    }
                } * level;
                x[0] += value;
                x[1] += value * [1., 0.91, 0.49][id];
            }
        };
        for (id, line) in [score.kick, score.snare, score.hat].into_iter().enumerate() {
            assert_eq!(line.len() % 4, 0);
            for step in 0..4 {
                let gain = match line.as_bytes()[(n * 4 + step) % line.len()] {
                    b'X' => 1.,
                    b'x' => 0.752,
                    b'g' => 0.31,
                    _ => continue,
                };
                play(step, id, gain);
            }
        }
    }
    for frame in &mut samples {
        for y in frame {
            *y = (*y * score.drive).tanh() * 0.88;
        }
    }
    Take {
        samples,
        grid,
        performed,
    }
}

fn path(take: &Take, rate: usize) -> Vec<Rhythm> {
    let mut analyzer = Analyzer::new(rate as f32);
    take.samples
        .chunks_exact(HOP)
        .enumerate()
        .map(|(i, b)| {
            analyzer.push(b, ((i + 1) * HOP) as f64 / rate as f64);
            analyzer.music.rhythm
        })
        .collect()
}

#[derive(Default, Clone, Copy)]
struct Sync {
    bpm: f32,
    relative: f32,
    phase: f32,
    trust: f32,
    pattern: f32,
    times: f32,
}
impl Sync {
    fn score(&mut self, r: Rhythm, target: f32, phase: f32) {
        let near = |s: f32| (r.bpm - target * s).abs() <= 0.032 * target * s;
        let locked = r.lock > 0.42;
        self.bpm += f32::from(near(1.) && locked);
        self.relative += f32::from((near(1.) || near(0.5) || near(2.)) && locked);
        self.phase += f32::from(
            near(1.) && locked && ((r.phase - phase + 0.5).rem_euclid(1.) - 0.5).abs() < 0.101,
        );
        self.trust += r.lock;
        self.pattern += r.pattern;
        self.times += 1.;
    }
    fn summary(&self) -> String {
        format!(
            "exact={:5.1} family={:5.1} phase={:5.1} conf={:.2} repeat={:.2}",
            self.bpm * 100. / self.times,
            self.relative * 100. / self.times,
            self.phase * 100. / self.times,
            self.trust / self.times,
            self.pattern / self.times
        )
    }
}

fn accuracy(track: &Take, rs: &[Rhythm], rate: usize) -> Sync {
    let mut sync = Sync::default();
    let mut beat = 0;
    for (index, &r) in rs.iter().enumerate() {
        let time = ((index + 1) * HOP) as f32 / rate as f32;
        while beat + 1 < track.grid.len() && time >= track.grid[beat + 1] {
            beat += 1;
        }
        if beat < 8 || beat + 1 >= track.grid.len() {
            continue;
        }
        let dt = track.grid[beat + 1] - track.grid[beat];
        sync.score(r, 60. / dt, (time - track.grid[beat]) / dt);
    }
    sync
}

#[derive(Default)]
struct Attacks {
    hit: usize,
    extra: usize,
    expected: usize,
    timing: Vec<f32>,
}
impl Attacks {
    fn compare(&mut self, expected: &[f32], observed: &[f32]) {
        self.expected += expected.len();
        let mut found = vec![false; expected.len()];
        for &t in observed {
            let idx = expected
                .iter()
                .enumerate()
                .position(|(i, &on)| !found[i] && t >= on && t < on + 0.061);
            if let Some(i) = idx {
                self.hit += 1;
                self.timing.push((t - expected[i]) * 1e3);
                found[i] = true;
            } else {
                self.extra += 1;
            }
        }
    }
    fn summary(&mut self) -> String {
        self.timing.sort_by(f32::total_cmp);
        let picked = self.hit + self.extra;
        let p = self.hit as f32 / picked.max(1) as f32;
        let r = self.hit as f32 / self.expected.max(1) as f32;
        let at = |frac: f32| {
            self.timing
                .get((self.timing.len() as f32 * frac) as usize)
                .copied()
                .unwrap_or(0.)
        };
        format!(
            "hits={}/{} extra={} P={:.3} R={:.3} median={:.1}ms p95={:.1}ms",
            self.hit,
            self.expected,
            self.extra,
            p,
            r,
            at(0.5),
            at(0.95)
        )
    }
}

// The raw detector edges used for visual accents, before choreography.
fn edges(rs: &[Rhythm], rate: usize) -> [Vec<f32>; 3] {
    let mut peaks: [Vec<f32>; 3] = Default::default();
    for (i, r) in rs.iter().enumerate() {
        let time = ((i + 1) * HOP) as f32 / rate as f32;
        for (strength, list) in r.strikes.iter().zip(&mut peaks) {
            if *strength > 0. {
                list.push(time);
            }
        }
    }
    peaks
}

#[test]
#[ignore = "Continuous rotations against independently annotated PCM beats"]
fn wheel_timing() {
    let mut errors = vec![];
    let mut full = 0;
    let mut correct = 0;
    let mut extra = 0;
    for score in TAKES {
        let take = generate(*score, 36, RATE, 712);
        let mut a = Analyzer::new(RATE as f32);
        let step = HOP as f32 / RATE as f32;
        let mut passes = vec![];
        let mut old = 0.;
        let start = take.grid[8] - 0.15;
        let end = take.grid[take.grid.len() - 2] + 0.15;
        for (i, b) in take.samples.chunks_exact(HOP).enumerate() {
            let time = (i + 1) as f32 * step;
            a.push(b, time as f64);
            let [wheel, _, _, trust] = a.music.journey.movement.wheel;
            assert!(
                wheel >= old && wheel - old < 0.045,
                "case={} old={old} wheel={wheel}",
                score.name
            );
            if wheel.floor() > old.floor() && trust > 0.5 {
                // Interpolate an exact rotation between the two audio hops.
                // There is no display or GPU in this test.
                let when = time - step * wheel.fract() / (wheel - old);
                if when > start && when < end {
                    passes.push((when, a.music.rhythm.bpm, false));
                }
            }
            old = wheel;
        }
        let mut timing = Vec::new();
        let count = take.grid.len() - 9;
        for beat in 8..take.grid.len() - 1 {
            let time = take.grid[beat];
            let period = take.grid[beat + 1] - time;
            let nearest = passes
                .iter_mut()
                .filter(|(_, _, used)| !*used)
                .min_by(|a, b| (a.0 - time).abs().total_cmp(&(b.0 - time).abs()));
            if let Some((when, bpm, used)) = nearest {
                let miss = (*when - time).abs() * 1000.;
                if miss < 35. && (*bpm * period / 60. - 1.).abs() < 0.032 {
                    *used = true;
                    correct += 1;
                    timing.push(miss);
                    errors.push(miss);
                }
            }
            full += 1;
        }
        let more = passes.iter().filter(|(_, _, used)| !*used).count();
        extra += more;
        timing.sort_unstable_by(f32::total_cmp);
        println!(
            "case={:14} target={:5.1} hits={}/{} other={more} median={:.2} p95={:.2}",
            score.name,
            score.bpm,
            timing.len(),
            count,
            timing[timing.len() / 2],
            timing[timing.len() * 95 / 100]
        );
    }
    errors.sort_unstable_by(f32::total_cmp);
    println!(
        "combined beats={full} aligned={correct} extra={extra} median={:.2} p95={:.2} p99={:.2}",
        errors[correct / 2],
        errors[correct * 95 / 100],
        errors[correct * 99 / 100]
    );
    assert!(correct * 100 > full * 88 && (correct + extra) * 89 < correct * 100);
}

#[test]
#[ignore = "Diverse rhythmic patterns with separate performance annotations"]
fn groove_atlas() {
    let mut full = Sync::default();
    let mut totals: [Attacks; 3] = Default::default();
    for score in TAKES {
        let take = generate(*score, 36, RATE, 712);
        let rs = path(&take, RATE);
        let sync = accuracy(&take, &rs, RATE);
        let peaks = edges(&rs, RATE);
        let mut counts: [Attacks; 3] = Default::default();
        for (k, c) in counts.iter_mut().enumerate() {
            c.compare(&take.performed[k], &peaks[k]);
            totals[k].compare(&take.performed[k], &peaks[k]);
        }
        full.bpm += sync.bpm / sync.times;
        full.relative += sync.relative / sync.times;
        full.phase += sync.phase / sync.times;
        full.trust += sync.trust / sync.times;
        full.pattern += sync.pattern / sync.times;
        full.times += 1.;
        println!(
            "case={:11} {} last={:5.1} low={} mid={} high={}",
            score.name,
            sync.summary(),
            rs.last().unwrap().bpm,
            counts[0].summary(),
            counts[1].summary(),
            counts[2].summary()
        );
    }
    println!(
        "all {}\nlow  {}\nmid  {}\nhigh {}",
        full.summary(),
        totals[0].summary(),
        totals[1].summary(),
        totals[2].summary()
    );
    // Half time is ambiguous in an intentionally sparse pattern. Require
    // both a high exact-tempo score and stronger half/double agreement.
    assert!(full.bpm / full.times > 0.87);
    assert!(full.relative / full.times > 0.94);
    assert!(full.phase / full.times > 0.84);
    for (i, lane) in totals.iter().enumerate() {
        let recall = lane.hit as f32 / lane.expected as f32;
        let precision = lane.hit as f32 / (lane.hit + lane.extra) as f32;
        assert!(recall > [0.955, 0.88, 0.84][i]);
        assert!(precision > [0.89, 0.76, 0.76][i]);
        assert!(lane.timing[lane.hit * 95 / 100] < 18.);
    }
}

// New tempi and combinations of instruments, evaluated at three rates.
#[test]
#[ignore = "Unquantized tempi, incomplete kits and asymmetric accents"]
fn groove_variants() {
    let changes = [
        Score {
            name: "stomp",
            bpm: 163.6,
            kick: "X.......x.......",
            snare: "....x.......X...",
            hat: "................",
            ..BACKBEAT
        },
        Score {
            name: "nohat",
            bpm: 105.19,
            kick: "X.....x.x..x....",
            snare: "....X.......X...",
            hat: "................",
            ..BACKBEAT
        },
        Score {
            name: "bells",
            bpm: 84.2,
            kick: "X...x...x...x...",
            snare: "................",
            hat: "..x...x...x...x.",
            sub: 0.12,
            ..FLOOR
        },
        Score {
            name: "hand-drum",
            bpm: 138.51,
            kick: "................",
            snare: "X...x...x...x...",
            hat: "................",
            ..FLOOR
        },
        Score {
            name: "five",
            bpm: 105.7,
            kick: "X.......x...x.......",
            snare: "....X...........X...",
            hat: "x.X.x.X.x.X.x.X.x.X.",
            ..BACKBEAT
        },
        Score {
            name: "soft-rock",
            bpm: 139.5,
            drive: 0.035,
            sub: 0.16,
            drift: 0.015,
            ..BACKBEAT
        },
        Score {
            name: "dancehall",
            bpm: 95.43,
            kick: "X.......x.......",
            snare: "......X.....X...",
            hat: "x.X.x.X.x.X.x.X.",
            drift: 0.013,
            ..FLOOR
        },
        Score {
            name: "sparse",
            bpm: 76.7,
            kick: "X.......x.......",
            snare: "....x.......X...",
            hat: "................",
            ..FLOOR
        },
        Score {
            name: "post",
            bpm: 176.7,
            dest: 151.1,
            kick: "X.........X.....",
            snare: "....X.......X...",
            hat: "..X...X...X...X.",
            ..BACKBEAT
        },
        Score {
            name: "chop",
            bpm: 89.19,
            kick: "X.........x.....",
            snare: "....X.......X...",
            hat: "g.X.X.x.x.x.X.x.",
            drift: 0.014,
            sub: 0.23,
            drive: 2.1,
            ..FLOOR
        },
        Score {
            name: "shuffle",
            bpm: 109.5,
            dest: 145.1,
            kick: "X.......x......g",
            snare: "....x.......X...",
            hat: "X.x.X.X.X.x.X.x.",
            swing: 0.643,
            ..BACKBEAT
        },
        Score {
            name: "solo-hat",
            bpm: 116.7,
            kick: "................",
            snare: "................",
            hat: "X...x...x...x...",
            sub: 0.017,
            ..BACKBEAT
        },
    ];
    for rate in [44100, 48000, 96000] {
        let mut current = 0.;
        let mut family = 0.;
        let mut aligned = 0.;
        for (i, score) in changes.iter().enumerate() {
            let track = generate(*score, 35, rate, 10991 + 409 * i);
            let rs = path(&track, rate);
            let s = accuracy(&track, &rs, rate);
            current += s.bpm / s.times;
            family += s.relative / s.times;
            aligned += s.phase / s.times;
            let p = edges(&rs, rate);
            let mut hits: [Attacks; 3] = Default::default();
            for (j, v) in hits.iter_mut().enumerate() {
                v.compare(&track.performed[j], &p[j]);
            }
            let brief = hits.map(|v| format!("{}/{}+{}", v.hit, v.expected, v.extra));
            println!(
                "variant={rate} {:11} {} last={:5.1} {} {} {}",
                score.name,
                s.summary(),
                rs.last().unwrap().bpm,
                brief[0],
                brief[1],
                brief[2]
            );
        }
        let avg = 100. / changes.len() as f32;
        println!(
            "varied={rate} n={} exact={:.2}% family={:.2}% phase={:.2}%",
            changes.len(),
            current * avg,
            family * avg,
            aligned * avg
        );
        assert!(current * avg > 91. && aligned * avg > 89.);
    }
}

#[test]
#[ignore = "Intentional negative examples to detect periodicity hallucinations"]
fn unmetered() {
    for mode in 0..6 {
        let l = RATE * 24;
        let mut track = Take {
            samples: vec![[0.; 2]; l],
            grid: vec![],
            performed: Default::default(),
        };
        let mut t0 = RATE / 4;
        for n in 0..150 {
            let speed = 0.5 + 0.5 * noise(351 + 17 * n);
            let fade = match mode {
                0 => 0.16,
                1 => 0.096,
                2 => 0.34,
                3 => 0.26,
                4 => 0.21,
                _ => 0.03,
            };
            let hz = 214. * (1.53 * noise(n + 211)).exp2();
            for (i, p) in track.samples[t0..].iter_mut().take(RATE).enumerate() {
                let t = i as f32 / RATE as f32;
                let v = noise(i + t0);
                let a = (-t / fade).exp();
                let tone = (TAU * hz * t).sin();
                let sample = a * match mode {
                    0 => v * 0.11,
                    1 => 0.23 * tone,
                    2 => 0.15 * tone * unit(12. * t),
                    3 => 0.34 * (TAU * 44. * t).sin() * unit(51. * t),
                    4 => 0.241 * (0.73 * tone + 0.5 * v),
                    _ => 0.097 * (v - noise(i + t0 + 1)),
                };
                p[0] += sample;
                p[1] += sample * speed;
            }
            let spacing = if mode == 5 {
                0.044 + speed * 0.33
            } else {
                0.131 + speed * 0.581
            };
            t0 += (RATE as f32 * spacing) as usize;
            if t0 >= l {
                break;
            }
        }
        let rs = path(&track, RATE);
        let tail = &rs[rs.len() / 6..];
        let trust = tail.iter().map(|r| r.lock).sum::<f32>() / tail.len() as f32;
        let ghost = tail.iter().filter(|r| r.lock > 0.52).count() as f32 / tail.len() as f32;
        let onsets = edges(&rs, RATE).map(|v| v.len());
        println!("unmetered={mode} mean={trust:.3} trusted={ghost:.3} events={onsets:?}");
        assert!(trust < 0.17 && ghost < 0.07);
    }
}

#[test]
#[ignore = "Single attacks and mixtures with no impulsive bass"]
fn separation() {
    for rate in [44100, 48000, 88200, 96000, 192000] {
        for mode in 0..9 {
            let mut samples = vec![[0.; 2]; rate * 10];
            let mut targets = vec![];
            for (i, x) in samples.iter_mut().enumerate() {
                let t = i as f32 / rate as f32;
                let a = t - 0.27;
                let p = a.rem_euclid(0.481);
                let n = t * TAU;
                let gate = unit(t * 9.);
                let amp = if a >= 0. { (-22. * p).exp() } else { 0. };
                let w = noise(i);
                let phase = TAU * (38. * p + 1.71 * (1. - (-39. * p).exp()));
                let pulse = (phase.sin() + 0.067 * w) * amp;
                let snare = (0.37 * (TAU * 208. * p).sin() + 0.66 * w) * amp;
                let hat = (w - noise(i + 1)) * amp * amp;
                let sub = (n * 35.).sin() * gate;
                let y = match mode {
                    0 => 0.31 * pulse,
                    1 => 0.31 * snare,
                    2 => 0.14 * hat,
                    3 => 0.18 * sub + 0.31 * pulse,
                    4 => 0.29 * sub + 0.21 * pulse + 0.048 * hat,
                    5 => 0.18 * sub + 0.21 * snare,
                    6 => 0.17 * gate * ((n * 43.12).sin() + 0.9 * (n * 45.38).sin()),
                    7 => 0.19 * gate * (n * 41.11 + 2.8 * (n * 1.91).cos()).sin(),
                    _ => {
                        0.19 * gate
                            * ((n * 36.7).sin()
                                + 0.78 * (n * 108.1).sin()
                                + 0.48 * (n * 196.8).sin())
                    }
                };
                *x = [y, -0.62 * y];
            }
            if matches!(mode, 0 | 3 | 4) {
                for k in 0..21 {
                    targets.push(0.27 + 0.481 * k as f32);
                }
            }
            let track = Take {
                samples,
                grid: vec![],
                performed: Default::default(),
            };
            let rs = path(&track, rate);
            let pulses = edges(&rs, rate);
            let counts = pulses.each_ref().map(|v| v.len());
            let mut check = Attacks::default();
            check.compare(&targets, &pulses[0]);
            let mean = |f: fn(&Rhythm) -> f32| rs.iter().map(f).sum::<f32>() / rs.len() as f32;
            println!(
                "sep={rate}:{mode} counts={counts:?} kick={} lock={:.2} sub={:.2} attack={:.2}",
                check.summary(),
                mean(|r| r.lock),
                mean(|r| r.sub),
                mean(|r| r.kick)
            );
            match mode {
                0 | 3 => assert!(counts[1] <= 2 && counts[2] <= 3),
                2 => assert!(counts[1] <= 2),
                4 => assert!(counts[1] <= 3 && counts[2] >= 20),
                _ => (),
            }
            match mode {
                0 | 3 | 4 => assert!(check.hit >= 20 && check.extra <= 3),
                1 | 5 => assert!(counts[1] >= 20 && counts[0] <= 2),
                2 => assert!(counts[2] >= 20 && counts[0] == 0),
                _ => assert!(mean(|r| r.lock) < 0.08 && counts[0] <= 2),
            }
        }
    }
}

#[test]
#[ignore = "Repeating accent groups and displacement of the off-beat"]
fn groove_profile() {
    for score in [
        FLOOR,
        BACKBEAT,
        TAKES[4],
        TAKES[7],
        TAKES[8],
        Score {
            name: "five",
            bpm: 111.,
            kick: "X.......x...x.......",
            snare: "....X...........X...",
            hat: "X.x.X.x.X.x.X.x.X.x.",
            ..BACKBEAT
        },
        Score {
            name: "seven",
            bpm: 122.,
            kick: "X.......x...x.......x.......",
            snare: "....X...........X.......X...",
            hat: "X.x.X.x.X.x.X.x.X.x.X.x.X.x.",
            ..BACKBEAT
        },
        Score {
            name: "triplet",
            bpm: 116.,
            swing: 0.666,
            ..BACKBEAT
        },
    ] {
        let take = generate(score, 56, RATE, 108);
        let rs = path(&take, RATE);
        let beats = score.kick.len() / 4;
        let mut positions = String::new();
        let mut right = 0;
        let mut downbeat = 0;
        let mut confidence = 0.;
        let mut swing = 0.;
        let mut sync = 0.;
        let mut n = 0;
        for (i, &at) in take.grid.iter().enumerate().take(56).skip(24) {
            let j = ((at + 0.11) * RATE as f32 / HOP as f32) as usize;
            let g = rs[j].groove;
            positions.push(char::from(b'0' + g.index as u8));
            n += 1;
            right += usize::from(g.beats as usize == beats);
            downbeat += usize::from(g.index as usize == i % beats);
            confidence += g.certainty;
            swing += g.swing;
            sync += g.syncopation;
        }
        println!("groove={} n={beats} pattern={positions}, length={right}/{n} orientation={downbeat}/{n} cert={:.2} swing={:.2} off={:.2}",score.name,confidence/n as f32,swing/n as f32,sync/n as f32);
        assert!(right >= n - 2 && downbeat >= n - 4, "{}", score.name);
        assert!(confidence > 0.65 * n as f32);
        if score.swing > 0.6 {
            assert!(swing > 0.65 * n as f32);
        } else {
            assert!(swing < 0.29 * n as f32);
        }
        if matches!(score.name, "floor" | "3/4" | "five" | "seven") {
            assert!(sync < 0.24 * n as f32);
        } else if score.name == "clave" {
            assert!(sync > 0.8 * n as f32);
        }
        let transitions: Vec<_> = rs
            .iter()
            .enumerate()
            .filter(|(_, r)| r.groove.boundary)
            .map(|(i, _)| i as f32 * HOP as f32 / RATE as f32)
            .filter(|&t| t >= take.grid[23] + 0.11 && t < take.grid[55] + 0.11)
            .collect();
        assert_eq!(transitions.len(), n, "{}", score.name);
        assert!(transitions
            .windows(2)
            .all(|w| ((w[1] - w[0]) * score.bpm / 60. - 1.).abs() < 0.14));
    }
}

#[test]
fn soft_roll_keeps_its_side_under_a_louder_mallet() {
    for rate in [44100, 48000, 96000, 192000] {
        let span = (rate as f32 * 0.119) as usize;
        let mut analyzer = Analyzer::new(rate as f32);
        let mut caught = [false; 16];
        for k in 0..17 * span / HOP {
            let samples: [_; HOP] = std::array::from_fn(|i| {
                let n = k * HOP + i;
                let beat = n / span;
                if beat == 0 {
                    return [0.; 2];
                }
                let t = (n % span) as f32 / rate as f32;
                let mallet = 0.39 * (TAU * 1079. * t).sin() * (-14. * t).exp();
                let wire = noise(n) + 0.38 * noise(n + 1);
                let accent = if beat % 2 == 0 { 0.4 } else { 1. };
                let hit = 0.32 * accent * wire * (-23. * t).exp();
                [mallet + 0.36 * hit, hit]
            });
            let end = (k + 1) * HOP;
            analyzer.push(&samples, end as f64 / rate as f64);
            let beat = end / span;
            let age = (end % span) as f32 / rate as f32;
            if analyzer.music.rhythm.strikes[1] > 0. {
                assert!(age < 0.022 && (1..=16).contains(&beat), "{rate} {end}");
                assert!(!caught[beat - 1], "duplicate at {end}");
                caught[beat - 1] = true;
            }
            if (1..=16).contains(&beat) && (0.034..0.042).contains(&age) && caught[beat - 1] {
                let pan = analyzer.music.journey.movement.side[1][0];
                assert!(pan > 0.5, "{rate} {beat} {pan}");
            }
        }
        assert!(
            caught.iter().filter(|&&v| v).count() >= 15,
            "{rate} {caught:?}"
        );
    }
}

#[test]
#[ignore = "Isolated wideband cracks and treble strikes in a common bass bed"]
fn rate_sweep() {
    for rate in [44100, 48000, 88200, 96000, 176400, 192000] {
        let mut tally = [[0u32; 3]; 4];
        let mut latency = [vec![], vec![], vec![], vec![]];
        for (which, counts) in tally.iter_mut().enumerate() {
            let mut detail = super::transients::Detail::new(rate as f32);
            let mut r = Rhythm::default();
            let steps = 100;
            let gap = (0.18637 * rate as f32) as usize;
            let main_lane = if which == 0 { 2 } else { 1 };
            for n in 0..(steps + 1) * gap / HOP {
                let input: [_; HOP] = std::array::from_fn(|k| {
                    let sample = n * HOP + k;
                    let t = sample as f32 / rate as f32;
                    let hit = sample / gap;
                    let age = (sample % gap) as f32 / rate as f32;
                    let base = 0.197 * (TAU * 37.67 * t).sin();
                    let w = noise(sample);
                    let bright = 0.137 * (w - noise(sample + 1)) * (-59. * age).exp();
                    let crack = 0.159 * w * (-27. * age).exp();
                    let level = if hit > 0 {
                        0.99 + 0.57 * noise(hit + 513)
                    } else {
                        0.
                    };
                    let x = level
                        * match which {
                            0 => bright,
                            1 => crack,
                            2 => crack + 0.437 * bright,
                            _ => (w + noise(sample + 1)) * 0.065 * (-61. * age).exp(),
                        };
                    Stereo::new(base + x, base - x)
                });
                let rms =
                    (input.iter().map(|p| p.norm_sqr()).sum::<f32>() / (2 * HOP) as f32).sqrt();
                detail.step(&input, HOP as f32 / rate as f32, rms, &mut r);
                let sample = (n + 1) * HOP;
                let hit = sample / gap;
                let age = (sample % gap) as f32 / rate as f32;
                if hit == 0 {
                    continue;
                }
                for (lane, strength) in r.strikes.iter().enumerate().skip(1) {
                    if *strength > 0. {
                        if age < 0.03 {
                            counts[lane] += 1;
                        } else {
                            counts[0] += 1;
                        }
                        if lane == main_lane {
                            latency[which].push(age * 1000.);
                        }
                    }
                }
            }
        }
        let p95 = latency.each_mut().map(|times| {
            times.sort_unstable_by(f32::total_cmp);
            assert!(times.len() >= 75);
            times[(times.len() - 1) * 95 / 100]
        });
        println!(
            "percussion_at={rate} hats={:?} backbeat={:?} layered={:?} soft={:?} p95_ms={p95:.2?}",
            tally[0], tally[1], tally[2], tally[3]
        );
        assert!(p95.iter().all(|&t| t < 17.));
        assert!(tally.iter().all(|counts| counts[0] <= 2));
        assert!(tally[0][1] <= 2 && tally[0][2] >= 98);
        assert!(tally[1][1] >= 85 && tally[2][1] >= 83);
    }
}
