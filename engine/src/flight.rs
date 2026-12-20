//! A flight follows the conductor's clock. It never writes to the selector,
//! tempo, or raw mix. The renderer gets one immutable route per handoff.
use super::{smooth, unit, Journey, Rhythm};
use crate::{harmony::Harmony, voice::Voice};

#[derive(Clone, Copy, Debug, Default, PartialEq)]
enum Path {
    #[default]
    Spectrum,
    Ring,
    Spiral,
    Arch,
}

#[derive(Clone, Copy, Debug, Default)]
pub struct Flight {
    path: Path,
    reverse: bool,
    signature: bool,
    strength: f32,
    lift: f32,
    surge: f32,
    advance: f32,
}

impl Flight {
    fn route(a: u32, b: u32) -> Self {
        // Scenes are ordered along each path, from its source to its
        // destination. The outer pair earns the full signature framing.
        for (path, scenes) in [
            (Path::Ring, [5, 18, 59, 72]),   // Oracle, Orrery, Cassini, Redshift
            (Path::Spiral, [4, 76, 34, 23]), // Lotus, Chambers, Labyrinth, Andromeda
            (Path::Arch, [55, 33, 38, 12]),  // Arcade, Mirage, Citadel, Passage
        ] {
            let index = |id| scenes.iter().position(|&scene| scene == id);
            if let (Some(from), Some(to)) = (index(a), index(b)) {
                return Self {
                    path,
                    reverse: from > to,
                    signature: from.abs_diff(to) == scenes.len() - 1,
                    ..Self::default()
                };
            }
        }
        Self::default()
    }

    // Changes in voicing or harmony can steer as strongly as a drop.
    // A steady kick train is left to the independent pressure waves.
    fn cue(r: &Rhythm, v: &Voice, h: &Harmony, novelty: f32) -> (f32, f32) {
        let drop = unit(2.6 * r.dynamics.drop);
        let voice = v.presence * v.opening.max(v.inflection.release);
        let rise = unit(voice + 0.73 * h.release + 0.54 * r.dynamics.swell);
        let change = novelty.max(r.turn).max(h.change).max(rise);
        (
            drop.max(unit((change - 0.43) * 2.6)),
            (rise + 0.38 * h.change - 1.42 * drop).clamp(-1., 1.),
        )
    }

    pub(super) fn launch(j: &Journey, r: &Rhythm, v: &Voice, h: &Harmony, major: bool) -> Self {
        let (cue, lift) = Self::cue(r, v, h, j.climate[2]);
        Self {
            strength: if major {
                0.89 + 0.11 * cue
            } else {
                0.29 + 0.67 * cue
            },
            lift,
            ..Self::route(j.current, j.next)
        }
    }

    pub(super) fn can_descend(&self, waiting: usize) -> bool {
        self.path == Path::Spectrum && (self.strength >= 0.69 || waiting >= 2)
    }

    pub(super) fn steer(&mut self, r: &Rhythm, v: &Voice, h: &Harmony, novelty: f32, dt: f32) {
        if r.life < 0.035 {
            return;
        }
        let (cue, lift) = Self::cue(r, v, h, novelty);
        smooth(&mut self.lift, lift, dt * cue, 0.31);
        let tau = if cue > self.surge { 0.24 } else { 1.05 };
        smooth(&mut self.surge, cue, dt, tau);
    }

    pub(super) fn move_forward(&mut self, from: f32, to: f32) {
        // Spend some remaining distance early, then pay it back over the
        // remaining time. Even an abrupt release cannot reverse the camera.
        let remaining = 1. - to;
        let carry = self.advance / (1. - from).max(f32::EPSILON);
        self.advance = remaining * (carry + (to - from) * self.surge * 0.36).min(0.55);
    }

    pub(crate) fn view(&self, mix: f32, bank: f32) -> ([f32; 4], [f32; 4]) {
        let p = unit(mix + self.advance);
        let phase = if self.reverse { 1. - p } else { p };
        let arch = self.path == Path::Arch;
        let envelope = (4. * p * (1. - p)).powi(2);
        let power = self.strength + (1. - self.strength) * self.surge;
        let weight = power * envelope;
        let zoom = if self.signature { 1.13 } else { 0.67 };
        let skim = if arch { 0.22 * (1. - phase) } else { 0. };
        let roll = if arch { 0.08 } else { 0.32 };
        let camera = [
            weight * bank * (0.28 - 0.56 * p),
            weight * (skim - 0.29 * self.lift),
            weight * (zoom + 0.29 * self.surge),
            weight * roll * (bank + 0.45 * self.lift),
        ];
        ([self.path as u8 as f32, phase, weight, self.surge], camera)
    }

    #[cfg(test)]
    pub(crate) fn directed(a: u32, b: u32) -> Self {
        if a == b {
            return Self::default();
        }
        Self {
            strength: 1.,
            ..Self::route(a, b)
        }
    }
}

// The dive outlives the short exchange of backdrops. Its clock is in
// audio seconds, so missed display frames cannot change the speed of travel.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct Descent {
    age: f32,
    distance: f32,
    bank: f32,
}

impl Descent {
    const DURATION: f32 = 7.6;

    pub(super) fn begin(bank: f32) -> Self {
        Self {
            bank,
            ..Self::default()
        }
    }

    #[cfg(test)]
    pub(crate) fn midpoint(seconds: f32) -> Self {
        Self {
            age: 3. + seconds,
            distance: 2. + 0.67 * seconds,
            bank: -0.61,
        }
    }

    pub(crate) fn exiting(&self) -> bool {
        self.age > Self::DURATION * 0.5
    }

    pub(super) fn active(&self) -> bool {
        self.bank != 0.
    }

    pub(super) fn advance(&mut self, r: &Rhythm, dt: f32) {
        if !self.active() {
            return;
        }
        self.age += dt;
        self.distance += dt * (0.54 + 0.17 * r.sub + 0.23 * r.dynamics.drop + 0.12 * r.kick);
        if self.age >= Self::DURATION {
            *self = Self::default();
        }
    }

    pub(crate) fn view(&self, motion: f32, life: f32) -> [f32; 4] {
        if !self.active() || motion < 0.5 {
            return [0.; 4];
        }
        let ease = |x| {
            let u = unit(x);
            u * u * (3. - 2. * u)
        };
        let amount =
            ease(self.age / 2.55) * ease((Self::DURATION - self.age) / 2.05) * ease(life / 0.32);
        [amount, self.distance, self.bank, self.age / Self::DURATION]
    }
}

#[cfg(test)]
mod tests {
    use super::super::{Conductor, WORLDS};
    use super::*;

    #[test]
    fn directed_routes_preserve_the_subject_in_both_directions() {
        for (a, b, path, signature) in [
            (5, 72, Path::Ring, true),
            (18, 59, Path::Ring, false),
            (4, 23, Path::Spiral, true),
            (76, 34, Path::Spiral, false),
            (55, 12, Path::Arch, true),
            (33, 38, Path::Arch, false),
            (5, 22, Path::Spectrum, false),
            (7, 12, Path::Spectrum, false),
        ] {
            let shot = Flight::directed(a, b);
            assert_eq!(shot.path, path);
            assert_eq!(shot.signature, signature);
            assert!(!shot.reverse);
            assert_eq!(Flight::directed(b, a).reverse, path != Path::Spectrum);
        }
        for a in 0..WORLDS as u32 {
            for b in 0..WORLDS as u32 {
                let shot = Flight::directed(a, b);
                assert_eq!(shot.path, Flight::directed(b, a).path);
                for edge in [0., 1.] {
                    assert_eq!(shot.view(edge, 0.78).1, [0.; 4]);
                }
            }
        }
    }

    #[test]
    fn quiet_lift_then_drop_bends_one_shot_and_silence_lands_it() {
        let mut c = Conductor::default();
        let mut j = Journey::opening(55);
        j.next = 12;
        let mut r = Rhythm {
            life: 0.11,
            ..Default::default()
        };
        let v = Voice {
            presence: 0.94,
            opening: 0.92,
            ..Default::default()
        };
        let h = Harmony::default();
        j.flight = Flight::launch(&j, &r, &v, &h, false);
        assert!(j.flight.strength > 0.9);
        let mut previous = 0.;
        for tick in 0..800 {
            if tick == 230 {
                r.dynamics.drop = 1.;
            }
            if tick == 320 {
                r = Rhythm::default();
            }
            let voice = if tick < 230 { v } else { Voice::default() };
            c.step(&r, &[0.; 128], &voice, &h, 0.01, &mut j);
            assert_eq!(j.next, 12);
            if j.current == 12 {
                assert_eq!(j.mix, 0.);
                assert_eq!(j.flight.view(j.mix, 0.5).1, [0.; 4]);
                continue;
            }
            let (shot, camera) = j.flight.view(j.mix, 0.5);
            assert_eq!(j.flight.path, Path::Arch);
            assert!(shot[1] > previous && shot[1] - previous < 0.003);
            previous = shot[1];
            if tick == 229 {
                assert!(camera[1] < 0.);
            }
            if tick == 319 {
                assert!(camera[1] > 0. && camera[2] > 1. && shot[1] > j.mix);
            }
        }
        assert_eq!(j.current, 12);
        assert_eq!(c.count, 1);
    }

    #[test]
    fn descent_falls_forward_and_exits_even_when_the_music_stops() {
        let mut dive = Descent::begin(-0.61);
        let mut r = Rhythm {
            life: 1.,
            ..Default::default()
        };
        let mut last = 0.;
        assert_eq!(dive.view(1., 1.)[0], 0.);
        for i in 0..750 {
            r.kick = if i % 50 < 8 { 1. } else { 0. };
            dive.advance(&r, 0.01);
            let [amount, distance, bank, _] = dive.view(1., 1.);
            assert!(distance > last && (0. ..=1.).contains(&amount));
            assert_eq!(bank, -0.61);
            assert_eq!(dive.view(0., 1.), [0.; 4]);
            assert_eq!(dive.view(1., 0.)[0], 0.);
            if i == 400 {
                assert_eq!(amount, 1.);
            }
            last = distance;
        }
        dive.advance(&Rhythm::default(), 0.2);
        assert_eq!(dive.view(1., 1.), [0.; 4]);
    }

    #[test]
    fn signature_pairs_are_protected_even_after_a_long_wait() {
        for (a, b) in [(5, 72), (4, 23), (55, 12)] {
            assert!(!Flight::directed(a, b).can_descend(8));
            assert!(!Flight::directed(b, a).can_descend(8));
        }
        assert!(Flight::directed(5, 22).can_descend(0));
    }

    #[test]
    fn ordinary_kicks_leave_the_camera_gentle() {
        let r = Rhythm {
            life: 1.,
            kick: 1.,
            sub: 0.72,
            ..Default::default()
        };
        let mut j = Journey::opening(5);
        j.next = 22;
        let v = Voice::default();
        let h = Harmony::default();
        let mut shot = Flight::launch(&j, &r, &v, &h, false);
        for _ in 0..120 {
            shot.steer(&r, &v, &h, 0., 0.01);
        }
        assert!(shot.view(0.5, 0.7).1[2] < 0.2);
        let reprise = Flight::launch(&j, &r, &v, &h, true);
        assert!(reprise.view(0.5, 0.7).1[2] > 0.5);
    }
}
