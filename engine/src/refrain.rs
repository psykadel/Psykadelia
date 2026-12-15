//! Recognise a returning passage by comparing coarse musical features over
//! time. The clock, words, song identity and raw samples never enter this
//! comparison. All state belongs to a single analysis worker.
use super::{unit, Journey, Rhythm, Voice};
use crate::harmony::Harmony;
const RATE: usize = 8;
const STEP: f32 = 1. / RATE as f32;
const WINDOW: usize = 3 * RATE;
const MIN: usize = 16 * RATE;
const MAX: usize = 160 * RATE;
const SIZE: usize = MAX + 2 * WINDOW + 1;

#[derive(Default, Copy, Clone)]
struct Moment {
    timbre: [u8; 32],
    scene: u32,
}
impl Moment {
    #[inline]
    fn distance(&self, other: &Self) -> u32 {
        self.timbre
            .iter()
            .zip(&other.timbre)
            .map(|(&a, &b)| a.abs_diff(b) as u32)
            .sum()
    }
}

#[derive(Default)]
struct Sample {
    duration: f32,
    sum: [f32; 32],
}
impl Sample {
    fn add(&mut self, r: &Rhythm, v: &Voice, h: &Harmony, bands: &[f32; 128], dt: f32) {
        let a = &mut self.sum;
        self.duration += dt;
        for (x, k) in a[..12].iter_mut().zip(h.chroma) {
            *x += k * dt;
        }
        for (x, group) in a[12..20].iter_mut().zip(bands.chunks_exact(16)) {
            *x += group.iter().sum::<f32>() * (dt / 7.);
        }
        let sound = [
            r.sub,
            r.body,
            r.air,
            r.width,
            v.presence,
            v.lead,
            v.lead * v.register,
            r.dynamics.level,
            h.tonal,
        ];
        for (x, k) in a[20..29].iter_mut().zip(sound) {
            *x += k * dt;
        }
        for (x, k) in a[29..].iter_mut().zip(r.percussion) {
            *x = x.max(k);
        }
    }
    fn finish(&mut self, j: &Journey) -> Moment {
        let mut out = Moment {
            scene: if j.mix > 0.25 { j.next } else { j.current },
            ..Moment::default()
        };
        let scale = 1. / self.duration.max(0.001);
        for (i, (x, v)) in out.timbre.iter_mut().zip(self.sum).enumerate() {
            *x = (unit(if i < 29 { v * scale } else { v }) * 255. + 0.5) as u8;
        }
        *self = Self::default();
        out
    }
}

#[derive(Default, Copy, Clone)]
struct Difference {
    now: u32,
    before: u32,
}
pub(super) struct Memory {
    ring: Box<[Moment]>,
    shifts: Box<[Difference]>,
    sample: Sample,
    elapsed: f32,
    count: usize,
    candidate: usize,
    streak: u8,
    retry: f32,
    absence: f32,
    pub(super) turn: f32,
    pub(super) echo: f32,
}

impl Default for Memory {
    fn default() -> Self {
        Self {
            ring: vec![Moment::default(); SIZE].into_boxed_slice(),
            shifts: vec![Difference::default(); MAX + 1].into_boxed_slice(),
            sample: Sample::default(),
            elapsed: 0.,
            count: 0,
            candidate: 0,
            streak: 0,
            retry: 0.,
            absence: 0.,
            turn: 0.,
            echo: 0.,
        }
    }
}

#[derive(Default, Copy, Clone, Debug)]
pub(super) struct Recognition {
    pub scene: u32,
    pub lag: f32,
}

impl Memory {
    fn reset(&mut self) {
        self.count = 0;
        self.elapsed = 0.;
        self.sample = Sample::default();
        self.retry = 0.;
        self.candidate = 0;
        self.streak = 0;
        self.echo = 0.;
        self.turn = 0.;
        self.ring.fill(Moment::default());
        self.shifts.fill(Difference::default());
    }

    // Compare the instrumentation of the last second with the preceding
    // several seconds. Suppress common oscillations by measuring their
    // normal range on this recording. Retain changes in vocal presence
    // and the entrance or departure of a bass part.
    fn contrast(&self) -> f32 {
        const SHORT: usize = RATE;
        const LONG: usize = RATE * 4;
        if self.count < SHORT + LONG {
            return 0.;
        }
        let mut a = [0f32; 20];
        let mut b = [0f32; 20];
        let mut square = [0f32; 20];
        for k in 0..SHORT + LONG {
            let x = &self.ring[(self.count - 1 - k) % SIZE].timbre[12..];
            for (i, &value) in x.iter().enumerate() {
                let v = value as f32 * (1. / 255.);
                if k < SHORT {
                    a[i] += v;
                } else {
                    b[i] += v;
                    square[i] += v * v;
                }
            }
        }
        let mut delta = 0.;
        let mut strong = 0.0f32;
        for i in 0..a.len() {
            let mean = b[i] / LONG as f32;
            let dev = (square[i] / LONG as f32 - mean * mean).max(0.).sqrt();
            let diff = ((a[i] / SHORT as f32 - mean).abs() - 0.66 * dev).max(0.);
            let w = match i {
                8 | 12 | 15 => 1.37,
                13 | 14 => 0.44,
                17.. => 0.69,
                _ => 1.,
            };
            strong = strong.max(w * diff);
            delta += w * diff;
        }
        unit((0.43 * delta + 0.81 * strong - 0.35) * 0.98)
    }

    pub(super) fn listen(
        &mut self,
        r: &Rhythm,
        v: &Voice,
        h: &Harmony,
        bands: &[f32; 128],
        dt: f32,
        j: &Journey,
    ) -> Option<Recognition> {
        self.retry = (self.retry - dt).max(0.);
        self.echo *= (-dt / 4.17).exp();
        if r.life < 0.035 {
            self.absence += dt;
            if self.absence > 3. && (self.count > 0 || self.elapsed > 0.) {
                self.reset();
            }
            return None;
        }
        self.absence = 0.;
        self.elapsed += dt;
        self.sample.add(r, v, h, bands, dt);
        if self.elapsed < STEP {
            return None;
        }
        self.elapsed -= STEP;
        let now = self.count;
        self.ring[now % SIZE] = self.sample.finish(j);
        self.count += 1;
        self.turn = self.contrast();
        let mut best = u32::MAX;
        let mut lag = 0;
        let mut sum = 0.;
        let mut n = 0;

        for shift in RATE..=MAX.min(now) {
            // Maintain two adjacent windows. Work per shift stays the same
            // even for long songs and there is no lookahead.
            let distance = |back: usize| {
                if now >= back + shift {
                    self.ring[(now - back) % SIZE].distance(&self.ring[(now - back - shift) % SIZE])
                } else {
                    0
                }
            };
            let delta = distance(WINDOW);
            let entry = &mut self.shifts[shift];
            entry.now += distance(0);
            entry.now -= delta;
            entry.before += delta;
            entry.before -= distance(2 * WINDOW);
            if shift < MIN || now + 1 < shift + WINDOW {
                continue;
            }
            sum += entry.now as f32;
            n += 1;
            if entry.now < best {
                best = entry.now;
                lag = shift;
            }
        }
        if n < 2 {
            return None;
        }
        let scale = 1. / (WINDOW * 32 * 255) as f32;
        let distance = best as f32 * scale;
        // A real repeat often falls between sampling instants. Adjacent
        // shifts describe the same candidate, not competing passages.
        let runner = self.shifts[MIN..MIN + n]
            .iter()
            .enumerate()
            .filter_map(|(i, p)| ((i + MIN).abs_diff(lag) > 1).then_some(p.now))
            .min()
            .unwrap_or(u32::MAX);
        let second = runner as f32 * scale;
        let prior = self.shifts[lag].before as f32 * scale;
        let base = sum * scale / n as f32;
        // Strong repetition alone is not a return. Require the passage
        // preceding the match to be distinctly different as well. A
        // repeating one-bar loop must not keep summoning the same scene.
        let changed = prior > 0.069 && prior > distance * 1.32 + 0.016;
        // A returning intro has no earlier lead-in to compare. Require
        // the match to be unique even against local loops in this case.
        let opening = now + 1 - lag < 2 * WINDOW
            && second > distance + 0.024
            && self.shifts[RATE..MIN]
                .iter()
                .all(|x| x.now as f32 * scale > distance + 0.029);
        let separated = changed || opening;
        let distinct = distance < 0.071 && distance < 0.445 * base && base > 0.092;
        let certain = distance < 0.032 || second > distance + 0.007;
        let valid = separated && distinct && certain;
        if valid {
            self.streak = if lag.abs_diff(self.candidate) <= 1 {
                self.streak.saturating_add(1)
            } else {
                1
            };
            self.candidate = lag;
        } else {
            self.streak = self.streak.saturating_sub(1);
        }
        if valid && self.streak == 3 && self.retry <= 0. {
            self.echo = 1.;
            self.retry = 10.25;
            // Choose the scene into which the earlier phrase unfolded.
            // Both ends of this comparison are in the past.
            let scene = self.ring[(now - lag + RATE) % SIZE].scene;
            return Some(Recognition {
                scene,
                lag: lag as f32 * STEP,
            });
        }
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn feed(m: &mut Memory, id: usize, scene: u32) -> Option<Recognition> {
        let value = |i: usize| {
            let mut k = ((id * 1559 + i) as u32).wrapping_mul(0xa24baed5);
            k = (k ^ (k >> 16)).wrapping_mul(0x9fb21c65);
            (k >> 16) as f32 / 65535.
        };
        let r = Rhythm {
            life: 1.,
            sub: value(0),
            body: value(1),
            air: value(2),
            width: value(3),
            percussion: std::array::from_fn(|i| value(i + 4)),
            ..Default::default()
        };
        let v = Voice {
            lead: value(11),
            presence: value(12),
            ..Default::default()
        };
        let h = Harmony {
            chroma: std::array::from_fn(|i| value(i + 19)),
            tonal: 0.95,
            ..Default::default()
        };
        let j = Journey {
            current: scene,
            ..Default::default()
        };
        m.listen(&r, &v, &h, &[0.; 128], STEP, &j)
    }

    #[test]
    fn only_recall_a_passage_after_a_departure() {
        let mut m = Memory::default();
        let mut heard = Vec::new();
        for i in 0..200 * RATE {
            let k = if i >= 186 * RATE { i - 139 * RATE } else { i };
            let label = if (47 * RATE..61 * RATE).contains(&i) {
                8
            } else {
                3
            };
            if let Some(event) = feed(&mut m, k, label) {
                heard.push((event.lag, event.scene));
            }
        }
        assert_eq!(heard, [(139., 8)]);
        let silence = Rhythm::default();
        for _ in 0..4 * RATE {
            m.listen(
                &silence,
                &Voice::default(),
                &Harmony::default(),
                &[0.; 128],
                STEP,
                &Journey::default(),
            );
        }
        assert!(m.count == 0 && m.echo == 0.);
        assert!(m.ring.iter().all(|k| k.timbre == [0; 32]));
    }

    #[test]
    fn flat_sound_and_continuous_loops_are_not_reprises() {
        for period in [1, 2, 7, 16, 32] {
            let mut m = Memory::default();
            for i in 0..96 * RATE {
                assert!(feed(&mut m, i % period, 1).is_none());
            }
        }
    }

    #[test]
    fn returns_even_if_the_theme_opened_the_performance() {
        let mut m = Memory::default();
        let mut found = Vec::new();
        for i in 0..68 * RATE {
            let k = if i >= 56 * RATE { i - 56 * RATE } else { i };
            if let Some(event) = feed(&mut m, k, if i < 8 * RATE { 4 } else { 7 }) {
                found.push((event.scene, event.lag));
            }
        }
        assert_eq!(found, [(4, 56.)]);
    }

    #[test]
    #[ignore = "Bounded cost at maximum history and rejection of random note sequences"]
    fn long_memory() {
        use std::time::Instant;
        let mut m = Memory::default();
        let mut times = Vec::new();
        for i in 0..(MAX + 420 * RATE) {
            let start = Instant::now();
            let hit = feed(&mut m, i, 1);
            let ns = start.elapsed().as_nanos();
            assert!(hit.is_none());
            if i > SIZE {
                times.push(ns);
            }
        }
        let bytes = std::mem::size_of_val(&*m.ring) + std::mem::size_of_val(&*m.shifts);
        times.sort_unstable();
        let us = |p: f32| times[(p * (times.len() - 1) as f32) as usize] as f64 * 1e-3;
        println!("refrain heap_bytes={bytes} window={}s launches=0 samples={} update_us p50={:.2} p95={:.2} p99={:.2} max={:.2}", MAX/RATE,times.len(),us(0.5),us(0.95),us(0.99),us(1.));
        assert!(bytes < 65536);
    }
}
