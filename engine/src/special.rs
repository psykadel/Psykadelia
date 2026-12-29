//! Full-frame performances between scenes. Count actual entrances, including
//! the opening scene and each fully arrived spectroscope, on the audio clock.
use super::{spectroscope::Design, Rhythm, WORLDS};
use std::hash::{DefaultHasher, Hash, Hasher};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Special {
    Ligature,
    Ziggurat,
    Syzygy,
    Cinnabar,
    Overdrive,
    Lamella,
    Perpetuum,
    Cradle,
    Splice,
    Echo,
    Intaglio,
    Nightline,
    Remanence,
    Kiln,
    Dendrite,
    Regolith,
    Feedback,
    Pascal,
    Simulcast,
    Klecks,
    Ricochet,
    Pursuit,
    Silicon,
    Pavo,
    Glycerin,
    Funambule,
    Ochre,
    Enfilade,
    Formant,
    Collider,
    Whorl,
    Sounding,
    Tether,
    Khipu,
    Dubplate,
    Augury,
    Coronet,
    Lupine,
    Terminus,
    Equilibrium,
    Radiograph,
    Vitreous,
    Sisyphus,
    Conduit,
    Mortise,
    Spindrift,
    Serpentine,
    Scalata,
    Cyclide,
    Nightfall,
    Maat,
    Brewster,
    Repartee,
    Oculus,
    Shigure,
    Chladni,
    Chronos,
    Plecotus,
    Dodecaplex,
    Knossos,
    Meridian,
    Lale,
    Longwu,
    Isobar,
    Frustule,
    Schlieren,
    Caracole,
    Marquetry,
    Tangram,
    Arcology,
    Confocal,
    Glissade,
    Klein,
    Matryoshka,
    Leonis,
    Arachne,
    Miura,
    Kineograph,
    Faro,
    Anura,
}

impl Special {
    pub(crate) const ALL: [Self; 80] = [
        Self::Ligature,
        Self::Ziggurat,
        Self::Syzygy,
        Self::Cinnabar,
        Self::Overdrive,
        Self::Lamella,
        Self::Perpetuum,
        Self::Cradle,
        Self::Splice,
        Self::Echo,
        Self::Intaglio,
        Self::Nightline,
        Self::Remanence,
        Self::Kiln,
        Self::Dendrite,
        Self::Regolith,
        Self::Feedback,
        Self::Pascal,
        Self::Simulcast,
        Self::Klecks,
        Self::Ricochet,
        Self::Pursuit,
        Self::Silicon,
        Self::Pavo,
        Self::Glycerin,
        Self::Funambule,
        Self::Ochre,
        Self::Enfilade,
        Self::Formant,
        Self::Collider,
        Self::Whorl,
        Self::Sounding,
        Self::Tether,
        Self::Khipu,
        Self::Dubplate,
        Self::Augury,
        Self::Coronet,
        Self::Lupine,
        Self::Terminus,
        Self::Equilibrium,
        Self::Radiograph,
        Self::Vitreous,
        Self::Sisyphus,
        Self::Conduit,
        Self::Mortise,
        Self::Spindrift,
        Self::Serpentine,
        Self::Scalata,
        Self::Cyclide,
        Self::Nightfall,
        Self::Maat,
        Self::Brewster,
        Self::Repartee,
        Self::Oculus,
        Self::Shigure,
        Self::Chladni,
        Self::Chronos,
        Self::Plecotus,
        Self::Dodecaplex,
        Self::Knossos,
        Self::Meridian,
        Self::Lale,
        Self::Longwu,
        Self::Isobar,
        Self::Frustule,
        Self::Schlieren,
        Self::Caracole,
        Self::Marquetry,
        Self::Tangram,
        Self::Arcology,
        Self::Confocal,
        Self::Glissade,
        Self::Klein,
        Self::Matryoshka,
        Self::Leonis,
        Self::Arachne,
        Self::Miura,
        Self::Kineograph,
        Self::Faro,
        Self::Anura,
    ];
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
    order: Option<[Special; Special::ALL.len()]>,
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
        // Shuffle only on a new round. Reusing the timing offset to choose
        // a starting piece ties short sessions to a single cyclic order.
        // Keep this draw independent of both regular decks and allocation-free.
        let position = self.count % catalog.len();
        if position == 0 {
            let mut order = *catalog;
            let mut shuffle = DefaultHasher::new();
            ("Specials", seed, self.count).hash(&mut shuffle);
            for i in (1..order.len()).rev() {
                i.hash(&mut shuffle);
                order.swap(i, shuffle.finish() as usize % (i + 1));
            }
            if order.len() > 1 && self.order.is_some_and(|old| old.last() == order.first()) {
                0usize.hash(&mut shuffle);
                let next = 1 + shuffle.finish() as usize % (order.len() - 1);
                order.swap(0, next);
            }
            self.order = Some(order);
        }
        let kind = self.order.as_ref().unwrap()[position];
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

// Find reproducible visits without forcing the timing, piece or edition
// in the analyzer. The opening scene and its solo count as two turns.
#[cfg(test)]
pub(crate) fn openings() -> impl Iterator<Item = (u64, Cue)> {
    let mut seen = Vec::new();
    (0..100_000)
        .filter_map(move |seed| {
            let cue = Player::default().draw(seed, 2)?;
            if seen.contains(&cue.kind) {
                return None;
            }
            seen.push(cue.kind);
            Some((seed, cue))
        })
        .take(Special::ALL.len())
}

// Sample the same cues a listener sees, including the release without a
// downbeat. Only keep the part of each fade that draws both render passes.
#[cfg(test)]
pub(crate) fn fades(cue: Cue, dt: f32) -> [Vec<Cue>; 2] {
    let r = Rhythm {
        life: 1.,
        ..Rhythm::default()
    };
    let mut player = Player::default();
    let mut active = Some(Cue {
        amount: 0.,
        age: 0.,
        ..cue
    });
    let mut enter = Vec::new();
    let mut leave = Vec::new();
    while let Some(current) = active {
        if current.amount > 0. && current.amount < 1. {
            if player.release.is_some() {
                leave.push(current);
            } else {
                enter.push(current);
            }
        }
        player.step(&r, dt, &mut active);
    }
    [enter, leave]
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
                        if size > 1 {
                            assert_ne!(seen.last(), Some(&cue.kind));
                        }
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
    fn shuffled_openings_are_replayable_and_reach_every_piece() {
        let mut count = 0;
        for (seed, cue) in openings() {
            let repeat = Player::default().draw(seed, 2).unwrap();
            assert_eq!((cue.kind, cue.variation), (repeat.kind, repeat.variation));
            println!(
                "Early {:?} with SHUFFLE_SEED={seed} edition={}",
                cue.kind, cue.variation
            );
            count += 1;
        }
        assert_eq!(count, Special::ALL.len());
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
