//! Accent patterns in musical time. A repeated unit is a useful cue for
//! movement. Its length is an estimate, and it is deliberately allowed to
//! remain uncertain when every beat sounds alike.
use super::{follow, unit, Rhythm};

#[derive(Default, Debug, Clone, Copy)]
pub struct Groove {
    /// Length and current position of the most likely repeating accent group.
    pub beats: u32,
    pub index: u32,
    pub certainty: f32,
    pub swing: f32,
    pub syncopation: f32,
    pub fill: f32,
    pub boundary: bool,
}
#[derive(Default, Clone, Copy)]
struct Beat {
    // Maxima in the three percussion lanes, on and between beats.
    profile: [f32; 6],
    chord: [f32; 12],
    mass: f32,
    renewal: f32,
    delay: f32,
    evidence: f32,
}
impl Beat {
    fn add(&mut self, r: &Rhythm, recent: [f32; 3]) {
        self.place(r.phase, r.strikes, r.percussion, recent);
    }
    fn place(&mut self, place: f32, strikes: [f32; 3], velocity: [f32; 3], recent: [f32; 3]) {
        let focus = unit((0.19 - place.min(1. - place)) * 9.1);
        for (i, &strength) in strikes.iter().enumerate() {
            if recent[i] <= 0. {
                continue;
            }
            let v = (0.62 * strength).max(velocity[i]);
            let scaled = v * [1., 0.91, 0.39][i];
            self.profile[i] = self.profile[i].max(scaled * focus);
            self.profile[3 + i] = self.profile[3 + i].max(scaled * (1. - focus));
            if strength > 0. && (0.387..0.721).contains(&place) {
                self.evidence += v;
                self.delay += v * (place - 0.505);
            }
        }
    }
    fn salience(&self) -> f32 {
        let [kick, snare, air, low, mid, _] = self.profile;
        kick + 2.07 * self.renewal + 0.14 * air - 0.52 * snare + 0.13 * low - 0.076 * mid
    }
}

const WINDOW: usize = 24;
#[derive(Default)]
pub(super) struct Phrasing {
    steps: [Beat; WINDOW],
    current: Beat,
    incoming: Beat,
    count: usize,
    elapsed: u32,
    phase: f32,
    missing: f32,
    previous_bpm: f32,
    pulse: f32,
    recent: [f32; 3],
    density: f32,
    swing: f32,
    syncopation: f32,
    group: f32,
    active: bool,
}

impl Phrasing {
    pub(super) fn update(
        &mut self,
        r: &mut Rhythm,
        dt: f32,
        clock: &super::Pulse,
        h: &crate::harmony::Harmony,
    ) {
        // Keep the original timing for swing. Give a low note enough
        // samples to reach its crest before comparing adjacent accents.
        for (lifetime, trigger) in self.recent.iter_mut().zip(r.strikes) {
            *lifetime = if trigger > 0. {
                0.024
            } else {
                (*lifetime - dt).max(0.)
            };
        }
        let cymbal = r.strikes[2];
        let attack = r.strikes[0].max(r.strikes[1]).max(0.64 * cymbal);
        // Compare the local arrival rate to its own previous several seconds.
        // Repeated hats on their own settle back down after the entrance.
        self.pulse = self.pulse * (-dt / 0.341).exp() + attack;
        follow(&mut self.density, self.pulse, dt, 2.92, 3.43);
        let busy = unit((self.pulse - 1.58 * self.density - 0.89) / (0.91 + self.density));
        follow(&mut r.groove.fill, busy, dt, 0.068, 0.327);
        r.groove.boundary = false;
        let changed =
            self.previous_bpm > 0. && (self.previous_bpm - r.bpm).abs() > 0.18 * self.previous_bpm;
        self.previous_bpm = r.bpm;
        let wrap = r.phase + 0.5 < self.phase;
        self.phase = r.phase;
        if r.lock < 0.28 || changed {
            self.missing += dt;
            if self.active && (self.missing > 0.82 || changed) {
                self.active = false;
                self.current = Beat::default();
                self.incoming = Beat::default();
                self.count = 0;
                self.group = 0.;
                self.swing = 0.;
                self.syncopation = 0.;
                r.groove.index = 0;
                r.groove.beats = 0;
            }
        } else {
            self.missing = 0.;
            if wrap {
                if self.active {
                    self.close(&mut r.groove);
                } else {
                    self.active = true;
                    self.elapsed = clock.pickup(r);
                    r.groove.beats = 4;
                    r.groove.index = self.elapsed % 4;
                    let mut steps = [Beat::default(); 12];
                    let mut total = 0;
                    for (i, phase, accents) in clock.recent(r) {
                        steps[i - 1].place(phase, accents, accents, accents);
                        total = total.max(i);
                    }
                    if total > 0 {
                        self.current = steps[0];
                        self.steps[..total - 1].copy_from_slice(&steps[1..total]);
                        self.count = total - 1;
                        self.elapsed = self.elapsed.wrapping_sub(1);
                        r.groove.index = self.elapsed % 4;
                        self.close(&mut r.groove);
                    }
                }
                self.current = std::mem::take(&mut self.incoming);
                r.groove.boundary = true;
            }
            if r.phase > 0.81 {
                self.incoming.add(r, self.recent);
            } else if self.active {
                self.current.add(r, self.recent);
                // Listen behind the transient. Harmony updates less often
                // than percussion and the previous note needs time to decay.
                if (0.24..0.81).contains(&r.phase) {
                    for (a, x) in self.current.chord.iter_mut().zip(h.chroma) {
                        *a += x * dt;
                    }
                    self.current.mass += h.tonal * dt;
                }
            }
        }
        follow(&mut r.groove.certainty, self.group * r.lock, dt, 0.43, 0.76);
        follow(&mut r.groove.swing, self.swing * r.lock, dt, 0.847, 0.724);
        follow(
            &mut r.groove.syncopation,
            self.syncopation * r.lock,
            dt,
            0.628,
            0.862,
        );
    }

    fn agreement(&self, n: usize) -> f32 {
        if self.count < n * 2 - 1 {
            return 0.;
        }
        let mut product = 0.;
        let mut energy = 0.;
        for i in n..self.count {
            let w = (-0.176 * (i - n) as f32).exp();
            // The same drum hit can play on every beat. A recurring
            // change of chord can distinguish starts of bars in that case.
            let (x, y) = (self.steps[i - n], self.steps[i]);
            if x.mass > 0.027 && y.mass > 0.027 {
                let k = 1.31 * w;
                product += k * x.renewal * y.renewal;
                energy += k * (x.renewal * x.renewal + y.renewal * y.renewal);
            }
            for (a, b) in self.steps[i - n].profile.iter().zip(self.steps[i].profile) {
                product += w * a * b;
                energy += w * (a * a + b * b);
            }
        }
        unit(2. * product / (energy + 0.0001))
    }
    fn close(&mut self, out: &mut Groove) {
        self.elapsed = self.elapsed.wrapping_add(1);
        let last = self.steps[0];
        if self.count > 0 && last.mass > 0.027 && self.current.mass > 0.027 {
            let mut diff = 0.;
            let mut norm = 0.;
            for (old, new) in last.chord.into_iter().zip(self.current.chord) {
                let a = old / last.mass;
                let b = new / self.current.mass;
                diff += (a - b).powi(2);
                norm += a * a + b * b;
            }
            self.current.renewal = unit(1.07 * diff / (norm + 0.14));
        }
        self.steps.rotate_right(1);
        self.steps[0] = self.current;
        self.count = (self.count + 1).min(WINDOW);
        let mut emphasis = 0.;
        let mut on = 0.;
        let mut evidence = 0.;
        let mut late = 0.;
        for (i, x) in self.steps[..self.count.min(10)].iter().enumerate() {
            let w = 1. / (1. + i as f32 * 0.21);
            let [a, b, c, u, v, z] = x.profile;
            on += w * (a + b + 0.34 * c);
            emphasis += w * (u + v + 0.22 * z);
            evidence += w * x.evidence;
            late += w * x.delay;
        }
        self.swing = unit(late / (0.146 * evidence + 0.067)) * unit(evidence * 0.71);
        self.syncopation = unit(2.67 * emphasis / (on + emphasis + 0.27));
        let mut best = 0.;
        let mut second = 0.;
        let mut selected = 4;
        for n in [4, 3, 5, 7] {
            let mut score = self.agreement(n);
            if n == 4 {
                score += 0.056;
            }
            if out.beats == n as u32 {
                score += 0.047;
            }
            if score > best {
                second = best;
                selected = n;
                best = score;
            } else {
                second = second.max(score);
            }
        }
        // Flat pulses and repeated two-beat patterns do not provide a
        // uniquely identifiable downbeat. Preserve the prior orientation.
        self.group = unit((best - 0.47) * 2.27) * unit((best - second - 0.066) * 3.64);
        let anchor = self.elapsed as usize % selected;
        let previous = if out.beats as usize == selected {
            ((out.index + 1) as usize) % selected
        } else {
            anchor
        };
        let mut position = previous;
        if self.group > 0.14 && self.count >= 2 * selected + 1 {
            let mut orientation = [0.; 7];
            let mut weights = [0.; 7];
            for (i, x) in self.steps[..self.count].iter().enumerate() {
                let k = (i + 1) % selected;
                let w = 1. / (1. + i as f32 * 0.088);
                orientation[k] += w * x.salience();
                weights[k] += w;
            }
            let mut strongest = f32::NEG_INFINITY;
            for k in 0..selected {
                let score = orientation[k] / weights[k].max(0.1)
                    + if k == previous { 0.162 } else { 0. }
                    + if k == anchor { 0.074 } else { 0. };
                if score > strongest {
                    position = k;
                    strongest = score;
                }
            }
        }
        out.beats = selected as u32;
        out.index = position as u32;
    }
}
