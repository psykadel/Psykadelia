//! Full-frame performances between scenes. Count actual entrances, including
//! the opening scene and each fully arrived spectroscope, on the audio clock.
use super::{spectroscope::Design, Rhythm, WORLDS};
use std::hash::{DefaultHasher, Hash, Hasher};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Special {
    Ligature,
}

impl Special {
    pub(crate) const ALL: [Self; 1] = [Self::Ligature];
}

#[derive(Clone, Copy, Debug)]
pub(crate) struct Cue {
    pub kind: Special,
    pub amount: f32,
    pub age: f32,
    pub variation: u8,
}

impl Cue {
    pub(crate) fn visible(self, motion: f32) -> bool {
        motion >= 0.5 && self.amount > 0.
    }
}

const REGULAR: usize = WORLDS + Design::ALTERNATES.len();
const FADE: f32 = 2.6;

fn ease(t: f32) -> f32 {
    let x = t.clamp(0., 1.);
    x * x * (3. - 2. * x)
}

// A fraction p = min(S/R, 1) / 5 of *all* turns means p/(1-p)
// Specials per regular turn. Carry the remainder across scene boundaries.
// A shuffled starting point gives even short sessions a fair chance.
fn due(regular: usize, specials: usize, played: usize, offset: usize) -> usize {
    let weight = specials.min(regular);
    let period = 5 * regular - weight;
    (played * weight + offset % period) / period
}

#[derive(Default)]
pub(super) struct Player {
    count: usize,
    darkness: f32,
    release: Option<(f32, f32)>,
}

impl Player {
    pub(super) fn draw(&mut self, seed: u64, played: usize) -> Option<Cue> {
        let mut hash = DefaultHasher::new();
        ("Special", seed).hash(&mut hash);
        let offset = hash.finish() as usize;
        let catalog = &Special::ALL;
        if due(REGULAR, catalog.len(), played, offset) <= self.count {
            return None;
        }
        // An independent rotation leaves both regular decks intact.
        let kind = catalog[(self.count + offset % catalog.len()) % catalog.len()];
        self.count += 1;
        self.count.hash(&mut hash);
        self.darkness = 0.;
        self.release = None;
        Some(Cue {
            kind,
            amount: 0.,
            age: 0.,
            variation: (hash.finish() % 96) as u8,
        })
    }

    pub(super) fn step(&mut self, r: &Rhythm, dt: f32, active: &mut Option<Cue>) {
        let Some(cue) = active else { return };
        cue.age += dt;
        self.darkness = if r.life < 0.035 {
            self.darkness + dt
        } else {
            0.
        };
        // Leave a whole phrase of music for the performance. Prefer a
        // downbeat to hand back the screen, even when the meter changes.
        let downbeat = r.groove.boundary && r.groove.index == 0 && r.lock > 0.39;
        if self.darkness > 0.41 || cue.age >= 25. || (cue.age >= 22. && downbeat) {
            self.release.get_or_insert((cue.age, cue.amount));
        }
        if let Some((at, level)) = self.release {
            cue.amount = level * (1. - ease((cue.age - at) / FADE));
            if cue.age - at >= FADE {
                *active = None;
            }
        } else {
            cue.amount = ease(cue.age / FADE);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn share_of_all_appearances_scales_to_one_in_five() {
        for size in [0, 1, 2, 30, 99, 132, 263, 264, 265, 530] {
            let total = 5 * 264;
            let expected = size.min(264);
            for offset in [0, 1, 374, 1318, 25191] {
                assert_eq!(due(264, size, total - expected, offset), expected);
            }
        }
        // Reaching parity stays relative to both growing catalogs.
        assert_eq!(due(400, 200, 900, 0), 100);
        assert_eq!(due(400, 405, 800, 0), 200);
    }

    #[test]
    fn short_runs_are_seeded_and_long_runs_keep_the_fraction() {
        let mut early = 0;
        let size = Special::ALL.len();
        for seed in 0..256 {
            let mut deck = Player::default();
            let mut turns = 0;
            let mut seen = vec![];
            // Some scenes have a mesh throughout. Others have a solo.
            for i in 0..(5 * REGULAR) {
                turns += if i % 5 == 0 { 1 } else { 2 };
                if let Some(cue) = deck.draw(seed, turns) {
                    early += usize::from(i < 30);
                    if seen.len() == size {
                        seen.clear();
                    }
                    assert!(!seen.contains(&cue.kind));
                    seen.push(cue.kind);
                    assert!(deck.draw(seed, turns).is_none());
                }
            }
            let expected =
                (turns + deck.count) as f32 * size.min(REGULAR) as f32 / (5 * REGULAR) as f32;
            assert!((deck.count as f32 - expected).abs() < 1.);
        }
        assert!(early > 0);
    }

    #[test]
    fn an_exit_waits_for_the_bar_but_does_not_need_a_beat() {
        for meter in [false, true] {
            let mut deck = Player::default();
            let mut cue = deck.draw(0, 5 * REGULAR);
            let mut r = Rhythm {
                life: 1.,
                lock: if meter { 1. } else { 0. },
                ..Default::default()
            };
            // Speed up from 80 to 120 bpm at second 21. The first
            // eligible bar after the tempo change starts at second 23.
            for tick in 1..=224 {
                let period = if tick < 21 * 8 { 6 } else { 4 };
                r.bpm = 480. / period as f32;
                r.groove.boundary = tick % period == 0;
                r.groove.index = if tick < 21 * 8 {
                    tick / 6 % 4
                } else {
                    (tick / 4 + 2) % 4
                };
                deck.step(&r, 0.125, &mut cue);
                let release = if meter { 23 } else { 25 };
                if (24..=8 * release).contains(&tick) {
                    assert_eq!(cue.unwrap().amount, 1.);
                } else if tick == 8 * release + 10 {
                    assert!((0.45..0.55).contains(&cue.unwrap().amount));
                }
            }
            assert!(cue.is_none());
        }
    }

    #[test]
    fn a_pause_during_the_entrance_releases_from_the_current_level() {
        let mut deck = Player::default();
        let mut cue = deck.draw(0, 5 * REGULAR);
        for _ in 0..10 {
            deck.step(
                &Rhythm {
                    life: 1.,
                    ..Default::default()
                },
                0.1,
                &mut cue,
            );
        }
        assert!((0.1..0.5).contains(&cue.unwrap().amount));
        for _ in 0..5 {
            deck.step(&Rhythm::default(), 0.1, &mut cue);
        }
        let level = cue.unwrap().amount;
        for _ in 0..30 {
            deck.step(&Rhythm::default(), 0.1, &mut cue);
            assert!(cue.is_none_or(|c| c.amount <= level));
        }
        assert!(cue.is_none());
    }
}
