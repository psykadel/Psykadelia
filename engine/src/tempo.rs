//! Causal beat grid. Only the analysis worker writes this clock. A fitted
//! beat can guide motion or open a passage but never launches a simulated
//! drum strike. Performed accents have their own path in percussion.rs.
use super::{follow, unit, Rhythm};

#[derive(Clone, Copy, Default)]
struct Strike {
    when: f64,
    accents: [f32; 3],
    predicted: f32,
}
impl Strike {
    fn affinity(self, other: Self) -> f32 {
        let a = self.accents;
        let b = other.accents;
        // Prefer matching bass drums. Eighth-note hats remain useful on sparse tracks.
        a[0] * b[0] + 0.93 * a[1] * b[1] + 0.146 * a[2] * b[2]
    }
    fn alternation(self, other: Self) -> f32 {
        let [k, s, _] = self.accents;
        let [low, mid, _] = other.accents;
        (k * mid).max(s * low) * (1. - 0.83 * (s * mid).max(k * low))
    }
    fn expectation(phase: f32) -> f32 {
        let place = |q: f32, width: f32| unit(1. - (q / width).powi(2));
        let beat = place(phase.min(1. - phase), 0.127);
        let off = 0.68 * place(phase - 0.5, 0.107);
        let swing = 0.44 * place(phase - 0.632, 0.087);
        let division = 0.34 * place((phase - 0.5).abs() - 0.25, 0.063);
        beat.max(off).max(swing).max(division)
    }
}

#[derive(Default)]
pub(super) struct Pulse {
    time: f64,
    events: Vec<Strike>,
    target: f32,
    slope: f32,
    pattern: f32,
    offset: f32,
    strength: f32,
    dirty: bool,
    last_fit: f64,
}
impl Pulse {
    /// On acquisition, resolve otherwise interchangeable strong beats by
    /// looking back to the earliest strike on this grid. Later evidence
    /// from the accent pattern is free to overturn that initial estimate.
    pub(super) fn pickup(&self, r: &Rhythm) -> u32 {
        for e in &self.events {
            let age = (self.time - e.when) as f32;
            let q = age * (r.bpm - 0.5 * age * self.slope) / 60. - r.phase;
            if (q - q.round()).abs() < 0.12 && e.affinity(*e) > 0.125 {
                return q.round() as u32;
            }
        }
        0
    }
    // Reinterpret the last few seconds of accent times against a newly found
    // pulse. This supplies context for a short bar without waiting for the next
    // two repetitions. Positive indices name beats before the current one.
    pub(super) fn recent<'a>(
        &'a self,
        r: &'a Rhythm,
    ) -> impl Iterator<Item = (usize, f32, [f32; 3])> + 'a {
        self.events.iter().rev().filter_map(move |e| {
            let age = (self.time - e.when) as f32;
            if age > 4.12 {
                return None;
            }
            let q = age * (r.bpm - 0.5 * age * self.slope) / 60. - r.phase;
            let i = (q - 0.19).ceil();
            (i > 0. && i <= 12.).then_some((i as usize, (i - q).rem_euclid(1.), e.accents))
        })
    }
    pub(super) fn new() -> Self {
        Self {
            events: Vec::with_capacity(160),
            ..Default::default()
        }
    }
    pub(super) fn process(&mut self, dt: f32, accents: [f32; 3], out: &mut Rhythm) {
        self.time += dt as f64;
        let now = self.time;
        if accents.iter().any(|&a| a > 0.) {
            if let Some(prev) = self.events.last_mut().filter(|e| now - e.when < 0.051) {
                for (a, b) in prev.accents.iter_mut().zip(accents) {
                    *a = a.max(b);
                }
            } else {
                if self.events.len() == self.events.capacity() {
                    self.events.remove(0);
                }
                // This score must be recorded before the event is allowed
                // to change the estimate. A lucky fit to random transients
                // will not continue to predict subsequent arrivals.
                let predicted = if self.target > 0. && now - self.last_fit < 1.31 {
                    Strike::expectation(out.phase)
                } else {
                    -1.
                };
                self.events.push(Strike {
                    when: now,
                    accents,
                    predicted,
                });
            }
            self.dirty = true;
        }
        if self.dirty && now - self.last_fit > 0.091 {
            self.dirty = false;
            self.last_fit = now;
            self.events.retain(|e| now - e.when < 7.9);
            self.fit(out);
        }
        let since = self.events.last().map_or(10., |e| (now - e.when) as f32);
        let active = unit((1.35 - since) * 2.);
        follow(&mut out.lock, self.strength * active, dt, 0.29, 0.36);
        follow(&mut out.pattern, self.pattern * active, dt, 0.4, 0.57);
        if self.target > 0. {
            if out.bpm == 0. || (out.bpm - self.target).abs() > 10. {
                out.bpm = self.target;
            } else {
                let predicted =
                    self.target + self.slope * ((now - self.last_fit) as f32 + 0.15).min(0.48);
                follow(&mut out.bpm, predicted, dt, 0.19, 0.19);
            }
        }
        let nudge = (self.offset * (1. - (-dt / 0.11).exp())).max(-dt * out.bpm / 85.);
        self.offset -= nudge;
        out.phase = (out.phase + dt * out.bpm / 60. + nudge).rem_euclid(1.);
    }

    // Estimate the *current* tempo, rather than the mean over the last few
    // bars. A steady accelerando is approximately linear in seconds. Each
    // beat interval measures that line at its midpoint. Fit compatible
    // intervals, then reject outliers with a second, tighter fit.
    fn trajectory(&self, initial: f32) -> (f32, f32) {
        let mut tempo = initial;
        let mut slope = 0.;
        for width in [0.149, 0.088] {
            let mut sum = 0.;
            let mut time = 0.;
            let mut tempo_sum = 0.;
            let mut square = 0.;
            let mut product = 0.;
            for (i, &b) in self.events.iter().enumerate().rev() {
                let age = (self.time - b.when) as f32;
                if age > 4.7 {
                    break;
                }
                let newer = (-0.68 * age).exp();
                for &a in self.events[..i].iter().rev() {
                    let gap = (b.when - a.when) as f32;
                    if gap > 2.75 || age + gap > 5.46 {
                        break;
                    }
                    let x = -(age + 0.5 * gap);
                    let q = (tempo + slope * x) * gap / 60.;
                    let whole = q.round();
                    if whole < 1. || whole > 6. {
                        continue;
                    }
                    let d = (q - whole).abs() / (width + 0.014 * whole);
                    if d >= 1. {
                        continue;
                    }
                    let strength = a.affinity(b) + a.alternation(b);
                    let w = newer * strength * whole * (1. - d * d).powi(2);
                    let y = 60. * whole / gap - initial;
                    sum += w;
                    time += x * w;
                    tempo_sum += y * w;
                    square += x * x * w;
                    product += x * y * w;
                }
            }
            if sum < 0.2 {
                return (initial, 0.);
            }
            let mx = time / sum;
            let my = tempo_sum / sum;
            let variance = (square / sum - mx * mx).max(0.);
            let cov = product / sum - mx * my;
            slope = (cov / (variance + 0.071 + 0.31 / sum)).clamp(-6., 6.);
            let delta = my - slope * mx;
            tempo = initial + delta.clamp(-initial * 0.081, initial * 0.081);
        }
        (tempo, slope)
    }

    // Weighted interval histogram, scored over multiples to bridge syncopation
    // and missing beats. Never search on the real-time capture thread.
    fn fit(&mut self, out: &mut Rhythm) {
        if self.events.len() < 4 {
            self.strength = 0.;
            self.pattern = 0.;
            return;
        }
        const LO: usize = 68;
        const HI: usize = 184;
        let mut scores = [0.0f32; HI + 1];
        let mut total = 0.;
        let mut snare = 0.;
        for (i, &b) in self.events.iter().enumerate() {
            let recency = (-0.54 * (self.time - b.when) as f32).exp();
            total += b.affinity(b) * recency;
            snare += b.accents[1] * recency;

            for &a in self.events[..i].iter().rev() {
                let gap = (b.when - a.when) as f32;
                if gap > 3.4 {
                    break;
                }
                let direct = a.affinity(b) + 0.91 * a.accents[0] * b.accents[0];
                let shared = a.accents[1] * b.accents[1];
                let alternation = a.alternation(b);
                // Bright subdivisions add a wide vote for a half beat.
                // A swung pair can be asymmetric even on a steady grid.
                if (0.127..0.49).contains(&gap) {
                    let weight = (0.14 * (direct + 0.79 * alternation)
                        + 0.29 * a.accents[2] * b.accents[2])
                        * recency;
                    let center = 30. / gap;
                    let width = center * (0.126 + 0.021 / gap);
                    for n in LO.max((center - width) as usize)..=HI.min((center + width) as usize) {
                        let d = (n as f32 - center) / width;
                        scores[n] += weight * (1. - d * d).max(0.).powi(2);
                    }
                }
                if gap < 0.29 || direct + alternation < 0.006 {
                    continue;
                }
                let unit_bpm = 60. / gap;
                for (k, scale) in [1., 0.74, 0.55, 0.38, 0.18, 0.14].into_iter().enumerate() {
                    // A kick followed by a snare is often a *single* beat.
                    // Treating attacks of different timbres as unrelated
                    // routinely counts a fast backbeat at half speed.
                    let exchange = [1.13, 0.15, 0.54, 0.09, 0.18, 0.062][k];
                    let backbeat = [-0.29, 0.69, -0.08, 0.22, -0.04, 0.081][k];
                    let secondary =
                        [0.52, 0.117, 0.046, 0.024, 0.009, 0.007][k] * a.accents[2] * b.accents[2];

                    let factor =
                        (direct * scale + secondary + exchange * alternation + backbeat * shared)
                            * recency;
                    let bpm = (k + 1) as f32 * unit_bpm;
                    let width = bpm * (0.046 / gap + 0.013);
                    if bpm - width > HI as f32 {
                        break;
                    }
                    let low = LO.max((bpm - width) as usize);
                    let high = HI.min((bpm + width) as usize);
                    for n in low..=high {
                        let d = (n as f32 - bpm) / width;
                        scores[n] += factor * (1. - d * d).max(0.).powi(2);
                    }
                }
            }
        }
        let mut best = 0.;
        let mut bpm = 0;
        // Without a backbeat, even loud subdivisions can be a poor
        // guide to the main pulse. Let the bass drum decide those ties.
        let backbeat = unit(1.12 * snare);
        for n in LO..=HI {
            // Resist short-lived octave flips. Loosen that preference
            // towards the slow end where a sparse kick pattern can
            // temporarily hide the faster metre of the whole ensemble.
            let keep = if (self.target - n as f32).abs() < 3. {
                0.053 + (0.061 + 0.249 * backbeat * unit((n as f32 - 81.) / 15.)) * out.lock
            } else {
                0.
            };
            let w = 1. + keep
                - 0.168 * ((n as f32 - 118.) / 62.).powi(2)
                - 0.137 * backbeat * unit((93. - n as f32) / 18.);
            if scores[n] * w > best {
                best = scores[n] * w;
                bpm = n;
            }
        }
        if best == 0. {
            self.strength = 0.;
            self.pattern = 0.;
            return;
        }
        let (tempo, slope) = self.trajectory(bpm as f32);
        self.target = tempo;
        self.slope = slope;
        let played = |age: f32| age * (tempo - 0.5 * slope * age) / 60.;
        // A random series of clicks can always suggest some tempo. Check
        // how far its vote stands above other, unrelated hypotheses.
        let rival = scores
            .iter()
            .enumerate()
            .filter_map(|(n, &value)| {
                let ratio = n as f32 / bpm as f32;
                let close = [0.5, 1., 2.]
                    .iter()
                    .any(|&factor| (ratio - factor).abs() < factor * 0.061);
                (!close).then_some(value)
            })
            .fold(0.0f32, f32::max);
        let contrast = unit(1. - rival / scores[bpm].max(0.00001));
        // All the recent accents vote for a common phase. A loud syncopated
        // kick should not flip the reference grid by an eighth note.
        let mut phase_bins = [0.0f32; 32];
        let mut phase_total = 0.;
        let mut repeat = 0.;
        let mut possible = 0.;
        let mut explained = 0.;
        let mut recent = 0.;
        for (i, &b) in self.events.iter().enumerate() {
            let age = (self.time - b.when) as f32;
            if age > 5.5 {
                continue;
            }
            let q = played(age);
            if b.predicted >= 0. {
                let evidence = (0.18 + b.affinity(b)) / (1. + age * 0.52);
                explained += evidence * b.predicted;
                recent += evidence;
            }
            let weight = (-0.64 * age).exp() * b.affinity(b) * (1. + 0.21 * b.accents[0]);
            let center = (q.fract() * 32.).round() as i32;
            phase_total += weight;
            for k in -4i32..=4 {
                let phase = (center + k) as f32 / 32.;
                let dist = (phase - q.fract()) / 0.137;
                phase_bins[(center + k).rem_euclid(32) as usize] +=
                    weight * (1. - dist * dist).max(0.).powi(2);
            }
            let mut matched = [0.0f32; 3];

            for &a in self.events[..i].iter().rev() {
                let gap = played((self.time - a.when) as f32) - q;
                if gap > 4.19 {
                    break;
                }
                let d = (gap - gap.round()).abs();
                if d > 0.131 {
                    continue;
                }
                let k = match gap.round() as u32 {
                    2 => 0,
                    3 => 1,
                    4 => 2,
                    _ => continue,
                };
                let tolerance = 0.059 + 0.00032 * tempo;
                let precise = unit(1. - (d / tolerance).powi(2));
                matched[k] = matched[k].max(b.affinity(a) * precise);
            }
            if b.when - self.events[0].when >= (1.94 * 60. / tempo) as f64 {
                let score = matched[0].max(matched[1]).max(matched[2]);
                let mass = b.affinity(b) / (1. + age * 0.213);
                possible += mass;
                repeat += mass * unit(score / b.affinity(b).max(0.01));
            }
        }
        let mut phase = 0.;
        let mut mass = 0.;
        let mut rank = 0.;
        for (i, &y) in phase_bins.iter().enumerate() {
            let position = i as f32 / 32.;
            let d = (position - out.phase + 0.5).rem_euclid(1.) - 0.5;
            // Several subdivisions can be equally strong. Keep the same
            // reference through swing and off-beats unless a different
            // position consistently carries more evidence.
            let hold = unit(1. - (tempo - out.bpm).abs() / (0.063 * tempo));
            let support = y * (1. + 0.48 * hold * unit(1. - (d / 0.26).powi(2)));
            if support > rank {
                rank = support;
                mass = y;
                phase = position;
            }
        }
        let agreement = mass / phase_total.max(0.001);
        let stable = unit((scores[bpm] / total.max(0.01) - 0.32) * 1.13);
        let grid = unit((agreement - 0.13) * 2.91);
        let likeness = unit(repeat / possible.max(0.01));
        let regularity = unit((0.83 * likeness + 0.27 * contrast + 0.18 * agreement - 0.393) * 3.5);
        let repeated = unit((likeness - 0.75) * 3.61);
        let prediction = unit((explained / recent.max(0.32) + 0.104 * repeated - 0.367) * 4.63);
        self.strength = stable * grid * regularity * prediction;
        self.pattern = likeness * self.strength;
        let err = (phase - out.phase + 0.5).rem_euclid(1.) - 0.5;
        if out.lock < 0.15 || (tempo - out.bpm).abs() > 0.13 * tempo {
            out.phase = phase;
            self.offset = 0.;
        } else {
            self.offset = err.clamp(-0.12, 0.12) * self.strength;
        }
    }
}
