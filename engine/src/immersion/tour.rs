//! Independent, non-repeating decks. The opening installation stays live
//! while the remaining GPU programs are compiled on another thread.
use super::catalogue::Design;
use crate::choreography::{
    special::{Player, Special},
    spectroscope::Design as Instrument,
    WORLDS,
};
use std::hash::{DefaultHasher, Hash, Hasher};

#[derive(Clone, Copy, Debug)]
pub(super) enum Act {
    Scene(u32, Instrument),
    Special(Special),
}

impl Act {
    pub fn space(self) -> Design {
        use Instrument::*;
        match self {
            Self::Scene(_, instrument) => match instrument {
                Tide | Waterfall | Cymatics | Fountain | Moire | Quicksilver => Design::Ocean,
                Oscillon | Guilloche | Gimbal | Tesseract | Mobius | Cursive | Overtone => {
                    Design::Orrery
                }
                Pinion | Starlings | Aeolian | Volta | Vectorscope | Aurelia => Design::Aurora,
                Skyline | Quartz | Cylinder | Kresling | Compression | Nacre => Design::Vault,
                Hyperspace | Eversion | Ruff | Pinwheel | Carillon | Lodestone => Design::Tunnel,
            },
            Self::Special(Special::Chladni) => Design::Chladni,
            Self::Special(_) => Design::Solo,
        }
    }

    // Which part of the painting becomes the near relief. Keep faces,
    // lettering and figures readable. Let abstract works close around us.
    pub fn relief(self) -> f32 {
        use Special::*;
        match self {
            Self::Scene(..) => 0.,
            Self::Special(kind) => match kind {
                Ziggurat | Silicon | Whorl | Regolith | Intaglio | Tangram | Arcology | Mortise
                | Anura => 1.,
                Confocal | Brewster | Dodecaplex | Syzygy | Cyclide | Dubplate | Isobar
                | Oculus | Pavo | Meridian | Klein | Chronos | Coronet => 2.,
                Cinnabar | Sounding | Nightfall | Spindrift | Plecotus | Shigure | Overdrive
                | Pursuit | Glissade | Ochre | Tether | Knossos | Augury => 3.,
                Remanence | Chladni | Collider | Lamella | Glycerin | Ricochet | Klecks | Lale
                | Dendrite | Marquetry | Schlieren => 4.,
                Enfilade | Perpetuum | Nightline | Khipu | Conduit | Vitreous | Equilibrium
                | Terminus | Miura | Caracole | Faro | Kineograph => 5.,
                Ligature | Cradle | Splice | Echo | Kiln | Feedback | Pascal | Simulcast
                | Funambule | Formant | Lupine | Radiograph | Sisyphus | Serpentine | Scalata
                | Maat | Repartee | Longwu | Frustule | Matryoshka | Leonis | Arachne => 6.,
            },
        }
    }
}

struct Deck<T> {
    items: Vec<T>,
    pos: usize,
}
impl<T: Copy + Eq> Deck<T> {
    fn draw(&mut self, seed: u64, turn: usize) -> T {
        if self.pos == self.items.len() {
            let last = self.items.last().copied();
            let mut hash = DefaultHasher::new();
            (seed, turn, self.items.len()).hash(&mut hash);
            for i in (1..self.items.len()).rev() {
                i.hash(&mut hash);
                self.items.swap(i, hash.finish() as usize % (i + 1));
            }
            if self.items.first().copied() == last {
                self.items.swap(0, 1);
            }
            self.pos = 0;
        }
        let item = self.items[self.pos];
        self.pos += 1;
        item
    }
}

pub(super) struct Tour {
    scenes: Deck<u32>,
    scores: Deck<Instrument>,
    specials: Player,
    seed: u64,
    played: usize,
    pub act: Option<Act>,
    pub variation: u8,
}
impl Tour {
    pub fn new(seed: u64, seen: &[u32]) -> Self {
        let mut scenes = Deck {
            items: (0..WORLDS as u32).collect(),
            pos: WORLDS,
        };
        scenes.draw(seed, 0);
        // Count the opening sculptures towards the first complete deck.
        for (i, id) in seen.iter().enumerate() {
            let at = scenes.items.iter().position(|n| n == id).unwrap();
            scenes.items.swap(i, at);
        }
        scenes.pos = seen.len();
        let mut items = Instrument::ALTERNATES.to_vec();
        items.push(Instrument::Tide);
        Self {
            scenes,
            scores: Deck {
                pos: items.len(),
                items,
            },
            specials: Player::default(),
            seed,
            played: seen.len(),
            act: None,
            variation: 0,
        }
    }

    pub fn advance(&mut self) -> Act {
        // Count the scene and the paired spectroscope as two entrances,
        // as in the desktop player. No special can consume a regular card.
        let act = if let Some(cue) = self.specials.draw(self.seed, 2 * self.played) {
            self.variation = cue.variation;
            Act::Special(cue.kind)
        } else {
            let id = self.scenes.draw(self.seed, self.played);
            let design = self.scores.draw(self.seed, self.played);
            self.variation = ((self.seed % 96 + 37 * self.played as u64) % 96) as u8;
            self.played += 1;
            Act::Scene(id, design)
        };
        self.act = Some(act);
        act
    }
}
