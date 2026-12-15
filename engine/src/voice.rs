//! Tracks a harmonic lead without decoding speech. All decisions are causal.
//! A singer, a bowed string and a synthesizer can have similar acoustics.
//! Keep lead strength separate from the softer estimate of vocal character.
use crate::partials::Peaks;
#[path = "melody.rs"]
mod melody;
pub use melody::Inflection;

#[derive(Default, Clone, Copy, Debug)]
pub struct Voice {
    /// Last confident fundamental. Zero after the release has finished.
    pub hz: f32,
    /// Normalized logarithmic register for continuous motion.
    pub register: f32,
    /// Level of the most coherent harmonic strand, including instruments.
    pub lead: f32,
    /// Centered, resonant, vowel-like share of that strand.
    pub presence: f32,
    /// Lower formant energy relative to the fundamental.
    pub opening: f32,
    pub brilliance: f32,
    /// Emphasis on re-attacks and fast changes of vowel colour.
    pub articulation: f32,
    pub attacks: u32,
    pub breath: f32,
    pub bend: f32,
    pub vibrato: f32,
    pub phrase: f32,
    pub pan: f32,
    pub inflection: Inflection,
}

impl Voice {
    /// Log-frequency location in the same 128-band space as the FFT.
    /// Fading while unpitched avoids drawing a ghost at the bass end.
    pub fn contour(&self) -> [f32; 4] {
        if self.hz <= 0. {
            return [0.; 4];
        }
        let x = (self.hz / 32.).ln() / (18000.0_f32 / 32.).ln();
        let u = ((128. * x - 0.5) / 127.).clamp(0., 1.);
        [u, self.presence, self.bend, self.articulation]
    }
}

fn unit(x: f32) -> f32 {
    x.clamp(0., 1.)
}
fn ramp(a: f32, b: f32, x: f32) -> f32 {
    let t = unit((x - a) / (b - a));
    t * t * (3. - 2. * t)
}
fn follow(y: &mut f32, x: f32, dt: f32, up: f32, down: f32) {
    let tau = if x > *y { up } else { down };
    *y = x + (*y - x) * (-dt / tau).exp();
}
const COUNT: usize = 169;
const PARTS: usize = 28;

#[derive(Clone, Copy, Default)]
struct Part {
    hz: f32,
    level: f32,
    weight: f32,
    center: f32,
    pan: f32,
}

#[derive(Default, Clone, Copy, Debug)]
struct Match {
    hz: f32,
    power: f32,
    vowel: f32,
    confidence: f32,
    voice: f32,
    dark: f32,
    light: f32,
    pan: f32,
}

struct Search {
    // A quarter-semitone grid. Refine the winning fundamental from its
    // actual partials. This avoids snapping to tempered notes or octaves.
    grid: [f32; COUNT],
    track: [f32; COUNT],
    parts: [Part; 144],
    support: [f32; PARTS],
}

impl Search {
    fn new() -> Self {
        Self {
            track: [0.; COUNT],
            grid: std::array::from_fn(|i| 72. * (i as f32 / 48.).exp2()),
            parts: [Part::default(); 144],
            support: std::array::from_fn(|i| 1. / (1. + 0.032 * i as f32)),
        }
    }

    fn strongest(&mut self, p: &Peaks, last: f32, retain: f32) -> Match {
        if p.center < 0.00012 || p.loudest < 0.00004 {
            self.track.fill(0.);
            return Match::default();
        }
        let mut count = 0;
        let mut all = 0.;
        let ceiling = p.loudest.max(0.00021);
        for tone in p.tones() {
            if tone.hz < 67. || tone.hz > 4370. {
                continue;
            }
            let center = tone.center.clamp(0., 1.);
            let level = tone.level * center.sqrt();
            let presence = 1. + 1.16 * ramp(406., 1620., tone.hz);
            let bright = (level * presence / ceiling).min(1.);
            let mut weight = (bright * 2.25).sqrt().min(1.) * ramp(0.009, 0.056, bright);
            weight *= ramp(0.24, 0.87, tone.clarity) * (0.17 + 0.83 * center * center);
            // Retain a low fundamental but prevent a single kick from winning.
            weight *= 0.28 + 0.72 * ramp(72., 232., tone.hz);
            if weight < 0.018 {
                continue;
            }
            self.parts[count] = Part {
                hz: tone.hz,
                level,
                weight,
                center,
                pan: tone.pan,
            };
            count += 1;
            all += weight;
        }
        if count < 2 {
            self.track.fill(0.);
            return Match::default();
        }
        let mut best = 0.;
        let mut winner = 0.;
        let path = self.track;
        for (i, &root) in self.grid.iter().enumerate() {
            let inv = 1. / root;
            let mut score = 0.;
            let mut even = 0.;
            let mut odd = 0.;
            let mut low = 0.;
            let mut slots = 0u32;
            let mut upper = 0.;
            let mut power = 0.;
            let mut melody = 0.;
            let mut octaves = 0.;
            let mut thirds = 0.;
            for q in &self.parts[..count] {
                let n = (q.hz * inv + 0.5) as usize;
                if n == 0 {
                    continue;
                }
                if n > PARTS {
                    break;
                }
                let delta = (q.hz - n as f32 * root).abs();
                let width = 3.46 + 0.0091 * q.hz;
                if delta > 1.93 * width {
                    continue;
                }
                let w = q.weight * self.support[n - 1] / (1. + (delta / width).powi(2));
                score += w;
                // Penalize an apparent low note whose strongest centered
                // overtones belong almost entirely to a higher voice. The
                // weaker bass and a doubled backing harmony can coexist.
                let priority = ramp(313., 579., q.hz) * q.level * w / (1. + q.pan * q.pan * 6.8);
                melody += ramp(320., 724., q.hz) * w / (1. + q.pan * q.pan * 6.1);
                power += priority;
                if n % 2 == 0 {
                    octaves += priority;
                }
                if n % 3 == 0 {
                    thirds += priority;
                }
                if q.hz > 914. {
                    upper += w;
                }
                if n % 2 == 0 {
                    even += w;
                } else {
                    odd += w;
                }
                if n <= 3 {
                    low += w;
                }
                if w > 0.1 && delta < width * 1.2 {
                    slots |= 1 << n;
                }
            }
            // A subharmonic can fit every other partial perfectly. Reward
            // adjacent members and genuinely occupied odd + even families.
            let adjacent = (slots & (slots >> 1)).count_ones().min(4) as f32;
            let family =
                0.54 + 0.33 * unit(2.62 * odd.min(even) / (score + 0.01)) + 0.071 * adjacent;
            let trend = if last > 0. {
                1. + 0.43 * retain * ramp(0.075, 0., (root / last - 1.).abs())
            } else {
                1.
            };
            // A low divisor may explain every fourth or sixth partial.
            // It should not outvote a continuous family in the middle
            // and upper registers just because it also explains the bass.
            let treble_slots = slots >> ((744. / root).ceil() as u32);
            let pairs = (treble_slots & (treble_slots >> 1)).count_ones().min(4) as f32;
            let reach = 0.72 + 0.16 * ramp(0.19, 1.17, upper) + 0.128 * pairs;
            let divisor = octaves.max(thirds) / (power + 1e-8);
            let support = ramp(0.238, 0.844, power / ceiling) * ramp(0.5, 1.71, melody);
            let fundamental = 1. - 0.581 * ramp(0.718, 0.95, divisor) * support;
            let strength = score
                * family
                * (0.62 + 0.38 * unit(low * 1.3))
                * reach
                * fundamental
                * (1. + 0.24 * ramp(1.37, 3.76, melody));
            // A short, causal trajectory of supported notes survives
            // interference from a pluck or a kick. Allow one grid step
            // per frame for glides and vibrato without fixing the key.
            let neighbor = path[i.saturating_sub(1)].max(path[(i + 1).min(COUNT - 1)]);
            let track = 0.29 * strength + 0.71 * path[i].max(neighbor * 0.952);
            self.track[i] = track;
            let merit = (0.406 * strength + 0.594 * track) * trend;
            if merit > best {
                best = merit;
                winner = root;
            }
        }
        if best < 0.28 {
            return Match::default();
        }
        // Keep only the best supported peak for each partial. A noisy band
        // should not count as several independent harmonics.
        let mut partials = [Part::default(); PARTS];
        for &q in &self.parts[..count] {
            let harmonic = (q.hz / winner + 0.5) as usize;
            if !(1..=PARTS).contains(&harmonic) {
                continue;
            }
            let error = (q.hz - harmonic as f32 * winner).abs();
            let width = 3.66 + 0.0103 * q.hz;
            if error > 1.53 * width {
                continue;
            }
            let weight = q.weight / (1. + 0.53 * (error / width).powi(2));
            if weight > partials[harmonic - 1].weight {
                partials[harmonic - 1] = Part { weight, ..q };
            }
        }
        Self::measure(&partials, all, p)
    }
    fn measure(parts: &[Part; PARTS], all: f32, p: &Peaks) -> Match {
        let (mut amp, mut support, mut mass, mut focus, mut pan) = (0., 0., 0., 0., 0.);
        let (mut tone, mut norm, mut odd, mut even) = (0., 0., 0., 0.);
        let (mut bottom, mut middle, mut upper, mut ring) = (0., 0., 0., 0.);
        let mut emphasis = 0.;
        let mut resonance_power = 0.;
        let mut spread = 0.;
        let mut prev = 0.;
        for (i, q) in parts.iter().enumerate() {
            if q.weight <= 0. {
                prev = 0.;
                continue;
            }
            let n = i + 1;
            let w = q.weight;
            let precision = w * (n as f32).min(6.);
            tone += precision * (q.hz / n as f32);
            norm += precision;
            if n % 2 == 0 {
                even += w;
            } else {
                odd += w;
            }
            mass += w;
            let a = q.level;
            let energy = a * a;
            focus += q.center * w;
            pan += q.pan * w;
            spread += q.pan * q.pan * w;
            amp += energy;
            if n > 1 {
                let ring = ramp(317., 912., q.hz);
                resonance_power += energy * (0.084 + 0.916 * ring) * q.center;
            }
            support += unit(w * 4.7);
            let bass = 1. - ramp(335., 560., q.hz);
            let treble = ramp(1060., 1590., q.hz);
            bottom += a * bass;
            middle += a * (1. - bass - treble);
            upper += a * treble;
            if n >= 3 {
                ring += w * treble;
            }
            if n > 1 && prev > 0. {
                emphasis += (a - 1.15 * prev).max(0.);
            }
            prev = a;
        }
        if mass < 0.16 || norm < 0.1 {
            return Match::default();
        }
        let hz = tone / norm;
        let power = amp.sqrt();
        let strength = unit(power / (p.level + 0.00032));
        let purity = unit(mass / (all + 0.0001));
        let balance = unit(2. * odd.min(even) / mass);
        let anchor = (bottom + middle) / (bottom + middle + upper + 1e-6);
        let low_order = parts[..4].iter().map(|q| q.weight).sum::<f32>();
        // Broadband noise can have incidental peaks close to all 28
        // harmonic slots. Very little of its energy is in any one line.
        let tonality = ramp(0.198, 0.321, p.loudest / (p.level + 0.000043));
        let confidence = tonality
            * ramp(0.47, 1.89, mass)
            * ramp(0.04, 0.25, low_order)
            * ramp(0.038, 0.24, anchor)
            * ramp(1., 2.36, support)
            * (0.23 + 0.77 * ramp(0.02, 0.49, balance))
            * (0.19 + 0.45 * ramp(0.096, 0.54, purity) + 0.36 * ramp(0.136, 0.64, strength));
        let total = bottom + middle + upper + 0.000001;
        let dark = unit((middle + 0.17 * bottom) / (bottom + middle + 0.00001));
        let light = unit(upper / total * 1.95);
        let formants = ramp(0.008, 0.117, emphasis / total);
        let resonance = ramp(0.051, 0.64, ring);
        let focus = ramp(0.44, 0.96, focus / mass);
        let range = ramp(71., 110., hz) * (1. - ramp(544., 815., hz));
        // Different pitched instruments in a chord can accidentally
        // line up as overtones. A shared position across partials and
        // significant upper resonance are stronger evidence for a vowel.
        let variance = (spread / mass - (pan / mass).powi(2)).max(0.);
        let coherent = 1. - 0.76 * ramp(0.067, 0.41, variance);
        let body = 0.27 + 0.73 * ramp(0.031, 0.24, light);
        let voice = ramp(2.31, 5.07, support)
            * coherent
            * body
            * range
            * focus
            * (0.023 + 0.076 * resonance + 0.88 * formants + 0.021 * ramp(0.071, 0.51, light));
        Match {
            hz,
            power,
            vowel: resonance_power.sqrt(),
            confidence,
            voice,
            dark,
            light,
            pan: pan / mass,
        }
    }
}

pub struct VocalTracker {
    search: Search,
    line: melody::Line,
    peak: f32,
    last: f32,
    baseline: f32,
    vibrato: f32,
    direction: f32,
    turn: f32,
    follow: f32,
    gap: f32,
    discontinuity: f32,
    last_match: Match,
    stable: f32,
    sustain: f32,
    envelope: f32,
    crest: f32,
    vowel_peak: f32,
    body_peak: f32,
    valley: f32,
    armed: bool,
    brilliance: f32,
    opening: f32,
    since: f32,
}

impl Default for VocalTracker {
    fn default() -> Self {
        Self {
            search: Search::new(),
            line: Default::default(),
            peak: 0.001,
            last: 0.,
            baseline: 0.,
            vibrato: 0.,
            direction: 0.,
            turn: 0.,
            follow: 0.,
            gap: 1.,
            discontinuity: 0.,
            last_match: Match::default(),
            stable: 0.,
            sustain: 0.,
            envelope: 0.,
            crest: 0.,
            vowel_peak: 0.,
            body_peak: 0.,
            valley: 0.,
            armed: true,
            brilliance: 0.,
            opening: 0.,
            since: 1.,
        }
    }
}

impl VocalTracker {
    pub fn step(&mut self, p: &Peaks, high: f32, dt: f32, v: &mut Voice) {
        let mut m = self.search.strongest(p, self.last, v.presence);
        // A kick or backing harmony can briefly win at an octave below
        // the singer. Confirm abrupt register changes for up to 30 ms.
        // The uncoupled spectrum keeps every attack during this check.
        let break_in_line = self.last > 0.
            && self.gap < 0.035
            && m.confidence > 0.16
            && v.presence > 0.27
            && (m.hz / self.last - 1.).abs() > 0.34;
        if break_in_line {
            self.discontinuity += dt;
            if self.discontinuity < 0.036 {
                m = self.last_match;
            }
        } else {
            self.discontinuity = 0.;
        }
        let peak = m.power.max(p.center * 0.55).max(0.00078);
        follow(
            &mut self.peak,
            peak,
            dt,
            0.043,
            if self.gap > 0.68 { 0.45 } else { 2.4 },
        );
        let relative = unit(m.power / self.peak);
        let volume = ramp(0.000092, 0.00069, m.power) * (0.59 * relative.sqrt() + 0.41 * relative);
        let strength = volume * m.confidence;
        if strength > 0.14 && m.voice > 0.11 {
            if self.last == 0. || (m.hz / self.last - 1.).abs() > 0.085 {
                self.stable = 0.;
            }
            self.stable = (self.stable + dt).min(0.098);
        } else {
            self.stable = (self.stable - 1.72 * dt).max(0.);
        }
        // A short burst of noise can coincide with several overtones.
        // Confirm it with a continuing trajectory before opening the voice.
        let singing = 0.104 + 0.896 * ramp(0.009, 0.074, self.stable);
        let vocal = strength * m.voice * singing;
        let valid = strength > 0.127;
        self.turn += dt;
        self.since += dt;
        self.vibrato *= (-dt / 0.239).exp();
        let mut gesture = 0.;
        if valid {
            let note = 12. * (m.hz / 110.).log2();
            let jump = self.gap > 0.134 || (self.follow - note).abs() > 1.4;
            if jump {
                self.baseline = note;
                self.follow = note;
                self.direction = 0.;
                self.turn = 0.;
                self.vibrato *= 0.35;
            } else {
                follow(&mut self.baseline, note, dt, 0.115, 0.115);
                follow(&mut self.follow, note, dt, 0.021, 0.021);
                gesture = (self.follow - self.baseline).clamp(-1., 1.);
                let excursion = gesture.abs();
                if excursion > 0.076 && gesture * self.direction <= 0. {
                    if self.direction != 0. && (0.045..0.163).contains(&self.turn) {
                        self.vibrato = (self.vibrato + 0.23 + 0.29 * excursion).min(1.);
                    }
                    self.turn = 0.;
                    self.direction = gesture.signum();
                }
            }
            v.hz = m.hz;
            self.last = m.hz;
            self.last_match = m;
            self.gap = 0.;
            let reg = unit((note + 5.) / 38.);
            follow(&mut v.register, reg, dt, 0.089, 0.089);
            follow(&mut v.opening, m.dark, dt, 0.055, 0.055);
            follow(&mut v.brilliance, m.light, dt, 0.064, 0.105);
            follow(&mut v.pan, m.pan.clamp(-1., 1.), dt, 0.082, 0.082);
        } else {
            self.gap += dt;
            if self.gap > 0.183 {
                self.last = 0.;
                v.hz = 0.;
            }
        }
        let shift = (v.brilliance - self.brilliance).abs() + (v.opening - self.opening).abs();
        // Use a local peak and a re-arming valley rather than firing on
        // every increase in harmonic confidence during a held vowel.
        // The envelope of resonant partials is independent of pitch stability.
        // A register jump may interrupt an estimate of pitch or confidence
        // for a few hops even though the singer never stopped singing.
        let mut body = 0.;
        for q in p.tones() {
            let intensity = q.level * q.center * q.center * q.clarity;
            body +=
                intensity * intensity * ramp(316., 640., q.hz) * (1. - ramp(2771., 4038., q.hz));
        }
        let tone = body.sqrt();
        follow(
            &mut self.body_peak,
            tone.max(0.081 * self.peak),
            dt,
            0.018,
            3.38,
        );
        follow(
            &mut self.vowel_peak,
            m.vowel.max(0.128 * self.peak),
            dt,
            0.018,
            2.85,
        );
        let relative_vowel = unit(m.vowel / self.vowel_peak.max(0.00017));
        let body_level = unit(tone / self.body_peak.max(0.00017));
        let scale = ramp(0.051, 0.344, m.vowel / (m.power + 0.000018));
        let energy = 0.62 * body_level + 0.21 * relative_vowel + 0.17 * relative;
        follow(&mut self.envelope, energy, dt, 0.0084, 0.039);
        self.crest = self.envelope.max(self.crest * (-dt / 2.68).exp());
        self.valley = self.envelope.min(self.valley);
        if self.since > 0.057 && self.envelope < (0.528 * self.crest).max(0.211) {
            self.armed = true;
        }
        let rise = (self.envelope - self.valley).max(0.);
        let voiced = m.confidence * m.voice * scale * ramp(0., 0.022, self.stable);
        let confidence = 0.53 * voiced + 0.47 * (0.51 * vocal + 0.49 * v.presence);
        let gate = 0.526 - 0.307 * ramp(0.103, 0.35, v.presence);
        let clean = v.presence > 0.21
            || (m.voice * scale > 0.719 && m.light > 0.44)
            || (relative_vowel > 0.613 && body_level > 0.49);
        let fresh = clean
            && self.armed
            && rise > 0.128
            && confidence > gate
            && self.envelope > 0.241
            && m.vowel > 0.066 * self.peak;

        v.articulation *= (-dt / 0.064).exp();
        if fresh && self.since > 0.122 {
            v.attacks = v.attacks.wrapping_add(1);
            v.articulation = unit(self.envelope * 0.65 + 0.78 * rise + 0.31 * shift);
            self.since = 0.;
            self.armed = false;
            self.crest = self.envelope;
            self.valley = self.envelope;
        } else if self.since < 0.052 {
            v.articulation = v.articulation.max(self.envelope);
            self.valley = self.envelope;
        }
        follow(&mut self.brilliance, v.brilliance, dt, 0.137, 0.137);
        follow(&mut self.opening, v.opening, dt, 0.137, 0.137);
        follow(&mut v.lead, strength, dt, 0.027, 0.127);
        follow(&mut v.presence, vocal, dt, 0.043, 0.165);
        follow(&mut v.bend, gesture, dt, 0.032, 0.032);
        follow(&mut v.vibrato, self.vibrato * v.lead, dt, 0.057, 0.137);
        let air = high * ramp(0.07, 0.52, v.presence) * (1. - 0.89 * strength);
        follow(&mut v.breath, air, dt, 0.023, 0.101);
        if vocal > 0.17 {
            self.sustain = (self.sustain + dt).min(3.);
        } else if v.presence < 0.13 {
            self.sustain = 0.;
        }
        follow(
            &mut v.phrase,
            1. - (-1.33 * self.sustain).exp(),
            dt,
            0.127,
            0.146,
        );
        let supported = vocal > 0.119 && self.stable > 0.024;
        self.line.step(v, energy, m.power, supported, dt);
    }
}
