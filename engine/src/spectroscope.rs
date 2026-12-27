//! The spectrum plays its own phrases inside the longer scene. The
//! analyzer decides when a new instrument enters. A slow display or an
//! offline seek cannot change the choice by skipping frames.
use crate::choreography::Journey;
use crate::harmony::Harmony;
use crate::rhythm::Rhythm;
use crate::voice::Voice;
use std::hash::{DefaultHasher, Hash, Hasher};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
#[repr(u8)]
pub(crate) enum Design {
    #[default]
    Tide,
    Quicksilver,
    Oscillon,
    Nacre,
    Pinion,
    Carillon,
    Vectorscope,
    Guilloche,
    Waterfall,
    Hyperspace,
    Aeolian,
    Mobius,
    Overtone,
    Lodestone,
    Fountain,
    Cymatics,
    Pinwheel,
    Starlings,
    Gimbal,
    Quartz,
    Volta,
    Cursive,
    Compression,
    Tesseract,
    Skyline,
    Ruff,
    Kresling,
    Moire,
    Aurelia,
    Cylinder,
    Eversion,
}

#[derive(Clone, Copy, PartialEq)]
enum Outline {
    Sheet,
    Spine,
    Loop,
    Wings,
    Vortex,
    Orb,
    Spray,
    Flock,
}

#[derive(Clone, Copy, PartialEq)]
enum Medium {
    Mesh,
    Metal,
    Light,
    Dust,
}

impl Design {
    pub(crate) const ALTERNATES: [Self; 30] = [
        Self::Quicksilver,
        Self::Oscillon,
        Self::Nacre,
        Self::Pinion,
        Self::Carillon,
        Self::Vectorscope,
        Self::Guilloche,
        Self::Waterfall,
        Self::Hyperspace,
        Self::Aeolian,
        Self::Mobius,
        Self::Overtone,
        Self::Lodestone,
        Self::Fountain,
        Self::Cymatics,
        Self::Pinwheel,
        Self::Starlings,
        Self::Gimbal,
        Self::Quartz,
        Self::Volta,
        Self::Cursive,
        Self::Compression,
        Self::Tesseract,
        Self::Skyline,
        Self::Ruff,
        Self::Kresling,
        Self::Moire,
        Self::Aurelia,
        Self::Cylinder,
        Self::Eversion,
    ];

    fn appearance(self) -> (Outline, Medium) {
        use Medium::*;
        use Outline::*;
        match self {
            Self::Tide => (Sheet, Mesh),
            Self::Quicksilver | Self::Nacre => (Spine, Metal),
            Self::Oscillon | Self::Guilloche => (Loop, Light),
            Self::Pinion => (Wings, Metal),
            Self::Carillon => (Vortex, Metal),
            Self::Vectorscope => (Spine, Light),
            Self::Waterfall | Self::Aeolian => (Sheet, Light),
            Self::Hyperspace => (Vortex, Light),
            Self::Mobius => (Loop, Metal),
            Self::Overtone => (Orb, Metal),
            Self::Lodestone => (Spine, Metal),
            Self::Fountain => (Spray, Dust),
            Self::Cymatics => (Sheet, Dust),
            Self::Pinwheel => (Vortex, Dust),
            Self::Starlings => (Flock, Dust),
            Self::Gimbal => (Orb, Metal),
            Self::Quartz => (Spine, Metal),
            Self::Volta => (Spine, Light),
            Self::Cursive => (Loop, Light),
            Self::Compression => (Spine, Metal),
            Self::Tesseract => (Orb, Light),
            Self::Skyline => (Sheet, Metal),
            Self::Ruff => (Orb, Metal),
            Self::Kresling => (Spine, Metal),
            Self::Moire => (Sheet, Dust),
            Self::Aurelia => (Spray, Light),
            Self::Cylinder => (Spine, Metal),
            Self::Eversion => (Orb, Dust),
        }
    }

    fn repetition(self, previous: Self) -> f32 {
        if previous == Self::Tide {
            return 0.;
        }
        let (outline, medium) = self.appearance();
        let (last_outline, last_medium) = previous.appearance();
        let shape = if outline == last_outline { 0.37 } else { 0. };
        shape + if medium == last_medium { 0.19 } else { 0. }
    }

    fn affinity(self, r: &Rhythm, v: &Voice, h: &Harmony, j: &Journey) -> f32 {
        let [_, drive, novelty, _] = j.climate;
        match self {
            Self::Tide => 0.,
            Self::Quicksilver => 0.53 * r.sub + 0.23 * r.air + 0.37 * drive + 0.31 * r.pattern,
            Self::Oscillon => 0.49 * v.lead + 0.41 * r.width + 0.39 * novelty + 0.25 * h.tension,
            Self::Nacre => {
                0.41 * v.presence + 0.58 * r.width + 0.31 * h.release + 0.29 * (1. - drive)
            }
            Self::Pinion => 0.46 * r.body + 0.34 * r.pattern + 0.47 * r.groove.swing + 0.37 * r.air,
            Self::Carillon => 0.57 * h.tonal + 0.39 * r.glitter + 0.39 * drive + 0.25 * h.change,
            Self::Vectorscope => {
                0.71 * r.width + 0.43 * r.turn + 0.37 * v.articulation + 0.21 * r.body
            }
            Self::Guilloche => {
                0.52 * h.tonal + 0.47 * h.tension + 0.29 * v.lead + 0.33 * (1. - drive)
            }
            Self::Waterfall => 0.51 * r.turn + 0.39 * r.pattern + 0.47 * h.change + 0.31 * r.sub,
            Self::Hyperspace => 0.47 * r.sub + 0.31 * r.lock + 0.59 * drive + 0.27 * novelty,
            Self::Aeolian => 0.61 * r.air + 0.41 * v.breath + 0.31 * v.presence + 0.37 * h.release,
            Self::Mobius => 0.49 * h.tension + 0.33 * r.width + 0.47 * v.lead + 0.39 * novelty,
            Self::Overtone => 0.51 * h.tonal + 0.31 * r.body + 0.27 * v.presence + 0.41 * h.change,
            Self::Lodestone => 0.51 * r.sub + 0.53 * drive + 0.37 * r.glitter + 0.21 * r.turn,
            Self::Fountain => 0.53 * r.pattern + 0.39 * r.width + 0.43 * r.turn + 0.37 * drive,
            Self::Cymatics => 0.53 * h.tonal + 0.47 * h.tension + 0.43 * r.body + 0.27 * novelty,
            Self::Pinwheel => 0.43 * r.sub + 0.57 * r.air + 0.29 * r.width + 0.37 * h.release,
            Self::Starlings => {
                0.51 * v.lead + 0.33 * v.breath + 0.31 * r.turn + 0.41 * (1. - drive)
            }
            Self::Gimbal => 0.51 * h.tonal + 0.47 * r.lock + 0.29 * r.pattern + 0.39 * r.body,
            Self::Quartz => 0.49 * r.width + 0.47 * h.tension + 0.41 * v.lead + 0.37 * r.air,
            Self::Volta => 0.57 * r.turn + 0.51 * r.glitter + 0.39 * novelty + 0.41 * drive,
            Self::Cursive => 0.57 * v.presence + 0.47 * r.width + 0.29 * h.release + 0.31 * r.body,
            Self::Compression => 0.53 * r.sub + 0.43 * r.lock + 0.39 * drive + 0.31 * r.turn,
            Self::Tesseract => 0.51 * r.width + 0.37 * h.tonal + 0.43 * novelty + 0.33 * h.change,
            Self::Skyline => 0.51 * r.pattern + 0.39 * r.air + 0.47 * drive + 0.29 * v.lead,
            Self::Ruff => 0.53 * r.air + 0.43 * r.width + 0.51 * h.release + 0.31 * v.breath,
            Self::Kresling => 0.57 * r.pattern + 0.47 * r.lock + 0.37 * r.body + 0.41 * h.change,
            Self::Moire => 0.54 * h.tension + 0.41 * v.lead + 0.31 * r.turn + 0.39 * r.width,
            Self::Aurelia => 0.47 * r.sub + 0.51 * r.width + 0.39 * v.breath + 0.4 * r.turn,
            Self::Cylinder => {
                0.57 * h.tonal + 0.43 * r.pattern + 0.39 * r.glitter + 0.33 * h.change
            }
            Self::Eversion => 0.43 * v.lead + 0.53 * h.tension + 0.37 * novelty + 0.31 * h.release,
        }
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) struct Cue {
    pub design: Design,
    pub amount: f32,
    pub variation: u8,
    pub progress: f32,
}

fn ease(x: f32) -> f32 {
    let t = x.clamp(0., 1.);
    t * t * (3. - 2. * t)
}

impl Cue {
    // A scene handoff uses its own 3D bridge. Leave the striking edge
    // free to follow it, including when the two scenes share a backdrop.
    pub fn visible(self, motion: f32, blend: f32) -> Self {
        let distance = blend.min(1. - blend);
        // A live exit is already eased on the audio clock. Multiplying
        // two ramps made the last notes disappear halfway through it.
        // Limit a held pose only if it would cover the centre of the
        // bridge. Its fastest crossing takes six seconds.
        let ceiling = 1. - ease((distance - 0.01) / 0.35);
        let weight = self.amount.min(ceiling);
        if motion < 0.5 || weight <= 0. || self.design == Design::Tide {
            return Self::default();
        }
        Self {
            amount: weight,
            ..self
        }
    }

    // A face or an animal competes with a centred instrument. Move the
    // subject and the performer apart on the same eased entrance. A long
    // row runs under the subject, a compact instrument plays beside it.
    // Nothing follows frame brightness, so a loud note cannot move a face.
    pub fn frame(self, j: &Journey, aspect: f32, camera: &mut [f32; 4]) -> [f32; 4] {
        use Design::*;
        let stage = if j.mix < 0.5 { j.current } else { j.next };
        let ratio = aspect.max(1. / aspect);
        let amount = self.amount * (2. - self.amount);
        if !super::casting::has_subject(stage as usize) {
            // As a window approaches square the long axis turns through
            // the diagonal. Allow for the arc swept by the nearer end.
            // Let the silver stack and tunnel keep reaching the edges.
            let margin = match self.design {
                Nacre | Cursive => 0.167,
                Compression | Moire | Cymatics | Volta => 0.107,
                _ => 0.,
            };
            let square = 1. - ease((ratio - 1.) / 0.41);
            return [0., 0., 1. - amount * square * margin, 0.];
        }
        // Keep the older grid rows translucent over the subject. Release
        // that space before the two sides exchange places in a crossing.
        let clear = 1. - ease((j.mix.min(1. - j.mix) - 0.07) / 0.31);
        if self.amount <= 0. {
            return [0., 0., 1., clear];
        }

        let room = ease((ratio - 1.) / 0.71);
        let tall = 1. - ease((aspect - 0.63) / (1.171 - 0.63));
        let wide = ease((aspect - 0.71) / 0.67);
        let (angle, offset, pull, scale, scene) = match self.design {
            // The stack follows the long axis. Reserve room for the
            // near end as it turns diagonally through a square window.
            Quicksilver => (
                tall,
                0.451 + 0.037 * room,
                0.267 - 0.037 * room,
                0.697 + 0.107 * room,
                0.759 + 0.03 * room,
            ),
            // Leave the larger excursions of the stereo traces intact.
            Vectorscope | Volta => (tall, 0.409, 0.311, 0.651, 0.723),
            Lodestone | Compression => (tall, 0.451, 0.267, 0.707, 0.743),
            Nacre | Aeolian | Cylinder => (tall, 0.389, 0.333, 0.563, 0.701),
            Pinion | Waterfall | Quartz => (tall, 0.441, 0.281, 0.607, 0.721),
            // Towers and fountains stay upright whatever the aspect.
            Skyline => (0., 0.453, 0.271, 0.597, 0.711),
            Fountain | Moire => (
                wide,
                0.31 + 0.059 * wide,
                0.411 + 0.031 * room,
                0.501 + 0.083 * room,
                0.61 + 0.141 * room,
            ),
            // Wide circular sweeps need space past the brightest loop.
            // Keep the tunnel reaching all the way out to the edges.
            Carillon | Pinwheel | Cursive | Oscillon => (
                wide,
                0.383,
                0.37 + 0.051 * room,
                0.53 + 0.141 * room,
                0.601 + 0.113 * room,
            ),
            Starlings | Kresling | Aurelia => (
                wide,
                0.393 + 0.041 * wide,
                0.37 + 0.051 * room,
                0.511 + 0.113 * room,
                0.61 + 0.141 * room,
            ),
            _ => (
                wide,
                0.429 + 0.047 * room,
                0.37 + 0.051 * room,
                0.53 + 0.217 * room,
                0.601 + 0.113 * room,
            ),
        };

        let (x, y) = (angle * std::f32::consts::FRAC_PI_2).sin_cos();
        // The view scales camera.x by min(1, height / width). Convert
        // the position to that convention. The foreground shares 61%
        // of the natural sway, but none of the deliberate subject shift.
        camera[0] -= x * amount * pull * aspect.max(1.);
        camera[1] += y * amount * pull;
        camera[2] -= (1. + camera[2]) * amount * (1. - scene);
        let shift = amount * (offset + 0.61 * pull);
        [x * shift, -y * shift, 1. - amount * (1. - scale), clear]
    }

    pub fn uniform(self, trace_step: f32) -> [f32; 4] {
        [
            self.amount,
            self.design as u8 as f32,
            self.variation as f32,
            // The scope pens age on display time. Other instruments
            // receive the fraction of their musical phrase.
            if self.design == Design::Vectorscope {
                trace_step
            } else {
                self.progress
            },
        ]
    }
}

pub(super) struct Timing {
    pub dt: f32,
    pub remaining: f32,
}

const FADE_IN: f32 = 2.;
const FADE_OUT: f32 = 2.03;

#[derive(Default)]
pub(crate) struct Player {
    last: Design,
    used: u32,
    count: usize,
    elapsed: f32,
    duration: f32,
    phrase: f32,
    rest: f32,
    darkness: f32,
    release: Option<(f32, f32)>,
}

// Take one draw on the audio clock. Give every design a turn even on
// an unchanging input, and never repeat across the end of a round.
impl Player {
    pub(super) fn appearances(&self) -> usize {
        self.count
    }

    fn enter(&mut self, seed: u64, r: &Rhythm, v: &Voice, h: &Harmony, j: &mut Journey) {
        let mut draw = DefaultHasher::new();
        // Sample the sound once, at the entrance. Two arrangements with
        // the same seed can open differently. Coarse bins keep small
        // fluctuations in individual samples from dominating the choice.
        let phrase = [
            r.sub, r.body, r.air, r.width, v.lead, h.tonal, h.tension, r.lock,
        ]
        .map(|level| (level.clamp(0., 1.) * 4.).round() as u8);
        (seed, self.count, j.current, phrase).hash(&mut draw);
        let roll = draw.finish();
        let mut choice = Design::Tide;
        let mut best = f64::NEG_INFINITY;
        if self.used.count_ones() as usize == Design::ALTERNATES.len() {
            self.used = 0;
        }
        for design in Design::ALTERNATES {
            let bit = 1 << design as u8;
            if self.used & bit != 0 || design == self.last {
                continue;
            }
            (roll, design as u8).hash(&mut draw);
            // Draw from musical weights with Gumbel-max. Adding a bounded
            // random offset to the affinity could all but exclude quiet
            // instruments from openings as the ensemble grew. The midpoint
            // of each bin keeps both logarithms finite.
            let u = ((draw.finish() >> 40) as f64 + 0.5) / 16_777_216.;
            let weight = 1.91 * design.affinity(r, v, h, j) - 5.71 * design.repetition(self.last);
            let score = f64::from(weight) - (-u.ln()).ln();
            if score > best {
                best = score;
                choice = design;
            }
        }
        debug_assert_ne!(choice, Design::Tide);
        let variation = (roll % 96) as u8;
        let pace = ((r.bpm / 120. - 1.) * r.lock).clamp(-0.41, 0.61);
        self.duration = 21.91 + 0.71 * (variation % 9) as f32 - 1.61 * pace;
        self.elapsed = 0.;
        self.release = None;
        j.instrument = Cue {
            design: choice,
            variation,
            ..Cue::default()
        };
    }

    pub(super) fn step(
        &mut self,
        seed: u64,
        r: &Rhythm,
        v: &Voice,
        h: &Harmony,
        time: Timing,
        j: &mut Journey,
    ) {
        let dt = time.dt;
        let dark = r.life < 0.035;
        self.darkness = if dark { self.darkness + dt } else { 0. };
        let crossing = j.current != j.next || j.descent.active() || j.special.is_some();
        let live = (r.life * 2.76).clamp(0., 1.);
        let cue = &mut j.instrument;
        if cue.design != Design::Tide {
            self.elapsed += dt * live;
            let accent = r.groove.boundary && r.lock > 0.47;
            if crossing
                || self.darkness > 0.41
                || self.elapsed >= self.duration
                || (self.elapsed > self.duration - 0.79 && accent)
            {
                self.release.get_or_insert((0., cue.amount));
            }
            if let Some((age, level)) = &mut self.release {
                *age += dt;
                cue.amount = *level * (1. - ease(*age / FADE_OUT));
                if *age >= FADE_OUT {
                    self.rest = 9.17 + 0.413 * (cue.variation % 8) as f32;
                    self.elapsed = 0.;
                    *cue = Cue::default();
                    return;
                }
            } else {
                cue.amount = ease(self.elapsed / FADE_IN);
                // A new scene can interrupt a fade before the player
                // gets a full turn. Keep that design in the draw.
                if cue.amount == 1. && self.last != cue.design {
                    self.used |= 1 << cue.design as u8;
                    self.last = cue.design;
                    self.count += 1;
                }
            }
            cue.progress = (self.elapsed / self.phrase).min(1.);
            return;
        }
        if crossing || dark {
            if crossing || self.darkness > 1. {
                self.elapsed = 0.;
                self.rest = 1.71;
            }
            return;
        }
        self.elapsed += dt * live;
        // The opening scene is shorter. Begin on its first accent.
        // Never squeeze another design into the end of a long scene.
        // Reserve the whole entrance and a steady hold before any fold.
        let opening = self.count == 0;
        let wait = if opening { 0.37 } else { self.rest };
        let hold = if opening { 10. } else { 12. };
        if self.elapsed < wait || time.remaining < FADE_IN + hold {
            return;
        }
        let accent = r.impact > 0.
            || r.strikes[1] > 0.
            || (r.groove.boundary && r.lock > 0.39)
            || h.change > 0.37
            || v.articulation > 0.46;
        let patience = if opening { 0.61 } else { 1.09 };
        if accent || self.elapsed > wait + patience {
            self.enter(seed, r, v, h, j);
            // Finish a continuous transformation before a possible early
            // crossing, including in the shorter opening scene. This clock
            // never shortens the visible hold.
            self.phrase = self.duration.min(time.remaining);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn frame() -> Timing {
        Timing {
            dt: 1. / 60.,
            remaining: f32::INFINITY,
        }
    }

    #[test]
    fn framing_separates_the_two_subjects_and_releases_the_camera() {
        let subject = Journey {
            current: 175,
            next: 175,
            ..Journey::default()
        };
        let open = Journey {
            current: 162,
            next: 162,
            ..Journey::default()
        };
        let still = [0., 0., 1., 0.];
        for design in Design::ALTERNATES {
            let cue = Cue {
                design,
                amount: 1.,
                ..Cue::default()
            };
            for ratio in [0.31_f32, 0.57, 1., 1.6, 2.37] {
                let mut camera = [0.; 4];
                let solo = cue.frame(&open, ratio, &mut camera);
                assert_eq!([solo[0], solo[1], solo[3]], [0.; 3]);
                if ratio != 1. {
                    assert_eq!(solo, still);
                }
                for (motion, mix) in [(0., 0.), (1., 0.5)] {
                    let quiet = cue.visible(motion, mix);
                    let step = Journey { mix, ..subject };
                    let layout = quiet.frame(&step, ratio, &mut camera);
                    assert_eq!(&layout[..3], &still[..3]);
                    assert_eq!(layout[3], if mix > 0. { 0. } else { 1. });
                }
                assert_eq!(camera, [0.; 4]);
                let mut last = 0.;
                for tick in 0..=120 {
                    let mut camera = [0.; 4];
                    let cue = Cue {
                        amount: ease(tick as f32 / 120.),
                        ..cue
                    };
                    let [x, y, scale, clear] = cue.frame(&subject, ratio, &mut camera);
                    assert_eq!(clear, 1.);
                    let zoom = 1. + camera[2];
                    assert!((0.49..=1.).contains(&scale) && (0.5..=1.).contains(&zoom));
                    let dx = camera[0] / ratio.max(1.);
                    let dy = camera[1];
                    let distance = (x - 0.39 * dx).hypot(y - 0.39 * dy);
                    assert!(distance >= last - 1e-6 && distance - last < 0.024);
                    last = distance;
                }
                assert!(last > 0.71, "{design:?} at {ratio}: {last}");
            }
        }
    }

    #[test]
    fn square_windows_make_room_for_the_turn_without_moving_the_scene() {
        let j = Journey::default();
        for design in Design::ALTERNATES {
            let mut camera = [0.1, 0.2, 0.3, 0.4];
            let original = camera;
            let cue = Cue {
                design,
                amount: 1.,
                ..Cue::default()
            };
            let scale = |a: f32, c: &mut [f32; 4]| cue.frame(&j, a, c)[2];
            let mut prev = scale(1., &mut camera);
            assert!((0.83..=1.).contains(&prev));
            match design {
                Design::Nacre | Design::Cursive => assert!(prev < 0.85),
                Design::Hyperspace | Design::Quicksilver => assert_eq!(prev, 1.),
                _ => (),
            }
            for i in 1..=50 {
                let ratio = 1. + i as f32 / 100.;
                let current = scale(ratio, &mut camera);
                assert!((prev..=prev + 0.007).contains(&current));
                assert!((current - scale(1. / ratio, &mut camera)).abs() < 1e-6);
                prev = current;
            }
            assert_eq!(prev, 1.);
            assert_eq!(cue.visible(0., 0.).frame(&j, 1., &mut camera)[2], 1.);
            assert_eq!(camera, original);
        }
    }

    fn schedule(seed: u64, beat: bool) -> Vec<(usize, Design)> {
        let mut player = Player::default();
        let mut j = Journey::default();
        let mut output = Vec::new();
        let mut shown = 0;
        let mut last = Cue::default();
        let frames = 4800 * Design::ALTERNATES.len();
        for step in 0..frames {
            let mut r = Rhythm {
                life: 1.,
                bpm: if beat { 120. } else { 0. },
                lock: if beat { 1. } else { 0. },
                ..Default::default()
            };
            r.groove.boundary = beat && step % 30 == 0;
            player.step(
                seed,
                &r,
                &Voice::default(),
                &Harmony::default(),
                frame(),
                &mut j,
            );
            let cue = j.instrument;
            assert!((cue.amount - last.amount).abs() < 0.021);
            assert!((0.0..=1.).contains(&cue.progress));
            if cue.design != Design::Tide && last.design == Design::Tide {
                assert_ne!(output.last().map(|&(_, d)| d), Some(cue.design));
                if beat {
                    assert_eq!(step % 30, 0);
                }
                output.push((step, cue.design));
            }
            if cue.amount == 1. {
                shown += 1;
            }
            last = cue;
        }
        let share = shown as f32 / frames as f32;
        assert!((0.33..0.71).contains(&share), "foreground share {share}");
        let n = Design::ALTERNATES.len();
        assert!(output.len() >= 2 * n);
        for cycle in output.chunks_exact(n) {
            for d in Design::ALTERNATES {
                assert!(cycle.iter().any(|&(_, choice)| choice == d));
            }
        }
        output
    }

    #[test]
    fn alternate_designs_turn_over_on_beats_and_without_meter() {
        for beat in [false, true] {
            assert_eq!(schedule(312, beat), schedule(312, beat));
            for seed in 0..8 {
                schedule(seed, beat);
            }
        }
    }

    #[test]
    fn arrangements_influence_the_opening_and_the_next_silhouette() {
        let mut openings = 0u32;
        let mut neighbours = 0;
        let mut same_shape = 0;
        let mut same_medium = 0;
        for phrase in 0..64 {
            let level = |bit| if phrase & (1 << bit) != 0 { 0.91 } else { 0.07 };
            let r = Rhythm {
                sub: level(0),
                body: level(1),
                air: level(2),
                width: level(3),
                ..Default::default()
            };
            let v = Voice {
                lead: level(4),
                ..Default::default()
            };
            let h = Harmony {
                tonal: level(5),
                ..Default::default()
            };
            let mut player = Player::default();
            let mut j = Journey::default();
            for i in 0..Design::ALTERNATES.len() {
                player.enter(312, &r, &v, &h, &mut j);
                let design = j.instrument.design;
                if i == 0 {
                    openings |= 1 << design as u8;
                } else {
                    let (shape, medium) = design.appearance();
                    let (old_shape, old_medium) = player.last.appearance();
                    same_shape += i32::from(shape == old_shape);
                    same_medium += i32::from(medium == old_medium);
                    neighbours += 1;
                }
                player.count += 1;
                player.last = design;
                player.used |= 1 << design as u8;
            }
        }
        println!(
            "openings={} neighbours={neighbours} same_shape={same_shape} same_medium={same_medium}",
            openings.count_ones()
        );
        assert!(openings.count_ones() >= 5);
        assert!(same_shape * 5 < neighbours);
        assert!(same_medium * 2 < neighbours);
    }

    #[test]
    fn one_transformation_finishes_before_the_shortest_crossing() {
        let mut player = Player::default();
        let mut j = Journey::default();
        let r = Rhythm {
            life: 1.,
            impact: 1.,
            ..Rhythm::default()
        };
        let mut progress = 0.;
        let mut entrance = None;
        for tick in 0..=900 {
            let timing = Timing {
                remaining: (900 - tick) as f32 / 60.,
                ..frame()
            };
            player.step(
                14,
                &r,
                &Voice::default(),
                &Harmony::default(),
                timing,
                &mut j,
            );
            if j.instrument.design != Design::Tide {
                let design = entrance.get_or_insert(j.instrument.design);
                assert_eq!(*design, j.instrument.design);
                let current = j.instrument.progress;
                assert!((progress..=progress + 1. / 720.).contains(&current));
                progress = current;
            }
        }
        assert!(progress > 0.999 && j.instrument.amount == 1.);
        assert!(player.duration > 19.);
    }

    #[test]
    fn interrupted_entrances_do_not_consume_the_next_turn() {
        let mut player = Player::default();
        let mut j = Journey::default();
        let r = Rhythm {
            life: 1.,
            ..Default::default()
        };
        let step = |player: &mut Player, j: &mut Journey| {
            player.step(75, &r, &Voice::default(), &Harmony::default(), frame(), j);
        };
        for _ in 0..120 {
            step(&mut player, &mut j);
        }
        assert!((0.1..0.9).contains(&j.instrument.amount));
        j.next = 60;
        for _ in 0..240 {
            step(&mut player, &mut j);
        }
        assert_eq!(player.used, 0);
        j.current = j.next;
        for _ in 0..510 {
            step(&mut player, &mut j);
        }
        assert_eq!(player.count, 1);
        assert_eq!(player.used, 1 << j.instrument.design as u8);
        assert_eq!(j.instrument.amount, 1.);
    }

    #[test]
    fn scene_motion_preserves_the_entire_musical_release() {
        let live = Rhythm {
            life: 1.,
            ..Default::default()
        };
        for seconds in [6., 6.75, 7.5] {
            let mut player = Player::default();
            let mut step = |j: &mut Journey| {
                player.step(
                    31,
                    &live,
                    &Voice::default(),
                    &Harmony::default(),
                    frame(),
                    j,
                );
            };
            let mut j = Journey::default();
            for _ in 0..480 {
                step(&mut j);
            }
            let held = j.instrument;
            assert_eq!(held.amount, 1.);
            j.next = 71;
            for i in 1..=180 {
                step(&mut j);
                let age = i as f32 / 60.;
                j.mix = age / seconds;
                let shown = j.instrument.visible(1., j.mix);
                assert!((shown.amount - (1. - ease(age / FADE_OUT))).abs() < 0.00001);
                if j.mix >= 0.37 {
                    assert_eq!(held.visible(1., j.mix), Cue::default());
                    assert_eq!(held.visible(1., 1. - j.mix), Cue::default());
                }
            }
        }
    }

    #[test]
    fn transitions_or_silence_return_the_original_contour() {
        for crossing in [false, true] {
            let mut player = Player::default();
            let mut j = Journey::default();
            let mut last = 0.;
            for i in 0..1500 {
                let r = Rhythm {
                    life: if crossing || i < 480 { 1. } else { 0. },
                    ..Default::default()
                };
                if i == 480 && crossing {
                    j.next = 71;
                }
                player.step(
                    31,
                    &r,
                    &Voice::default(),
                    &Harmony::default(),
                    frame(),
                    &mut j,
                );
                let c = j.instrument;
                if i == 479 {
                    assert_eq!(c.amount, 1.);
                    assert_eq!(c.visible(1., 0.), c);
                    assert_eq!(c.visible(1., 1.), c);
                    assert_eq!(c.visible(1., 0.5), Cue::default());
                    assert_eq!(c.visible(0., 0.), Cue::default());
                }
                if i >= 480 {
                    assert!(c.amount <= last);
                }
                if i >= 630 {
                    assert_eq!(c, Cue::default());
                }
                last = c.amount;
            }
        }
    }
}
