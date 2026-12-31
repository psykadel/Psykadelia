//! Opening installations and reusable spatial profiles. The desktop journey continues on the analyser.
//! Indices also select the atmosphere, architecture in garden.wgsl.
use super::tour::{Act, Tour};
use crate::choreography::special::Special;
#[derive(Clone, Copy)]
pub(super) struct World {
    pub id: u32,
    pub scale: f32,
    pub height: f32,
    pub palette: Palette,
}

// The geometry and lighting use the same profile. New worlds supply data
// here without adding branches to either tunnel or actor shaders.
#[derive(Clone, Copy)]
pub(super) struct Palette {
    // Width, height, number of lobes, depth of a lobe in metres.
    pub section: [f32; 4],
    pub low: [f32; 4],
    pub high: [f32; 4],
}

pub(super) const WORLDS: [World; 5] = [
    World {
        id: 230,
        scale: 1.63,
        height: 0.22,
        palette: Palette {
            section: [3.62, 3.13, 5., 0.23],
            low: [0.03, 0.83, 1., 0.],
            high: [0.81, 0.16, 0.54, 0.],
        },
    }, // Sepia
    World {
        id: 137,
        scale: 1.55,
        height: 0.23,
        palette: Palette {
            section: [3.55, 3.55, 8., 0.12],
            low: [1., 0.48, 0.08, 0.],
            high: [0.46, 0.31, 1., 0.],
        },
    }, // Ophanim
    World {
        id: 135,
        scale: 1.82,
        height: 0.16,
        palette: Palette {
            section: [4.1, 3.22, 3., 0.27],
            low: [1., 0.57, 0.21, 0.],
            high: [0.91, 0.18, 0.44, 0.],
        },
    }, // Aerostat
    World {
        id: 85,
        scale: 1.67,
        height: 0.19,
        palette: Palette {
            section: [3.46, 3.55, 12., 0.19],
            low: [1., 0.61, 0.14, 0.],
            high: [0.02, 0.92, 0.81, 0.],
        },
    }, // Khepri
    World {
        id: 232,
        scale: 1.65,
        height: 0.19,
        palette: Palette {
            section: [4., 3.06, 4., 0.32],
            low: [0.12, 0.81, 1., 0.],
            high: [1., 0.04, 0.49, 0.],
        },
    }, // Velodrome
];

// Spectroscopes are independent of the actor. Each pass through the opening
// pairs every actor with a different design, changing only at full fade.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)] // Depth profiles in depth.wgsl
pub(super) enum Design {
    Ocean,
    Orrery,
    Aurora,
    Vault,
    Tunnel,
    Chladni,
    Solo,
}
const ROTATION: [Design; 5] = [
    Design::Ocean,
    Design::Orrery,
    Design::Aurora,
    Design::Vault,
    Design::Tunnel,
];
pub(super) const CHAPTERS: usize = WORLDS.len() + 1;
pub(super) const SAND: Palette = Palette {
    section: [0.; 4],
    low: [1., 0.59, 0.11, 0.],
    high: [0.07, 0.74, 1., 0.],
};

#[derive(Default)]
pub(super) struct Sequence {
    pub index: usize,
    pub arrival: f32,
    pub age: f32,
    offset: usize,
    pub tour: Option<Tour>,
    pub crossed: bool,
    #[cfg(test)]
    pub excerpt: bool,
    repeat_opening: bool,
}

impl Sequence {
    pub fn act(&self) -> Option<Act> {
        self.tour.as_ref()?.act
    }
    pub fn variation(&self) -> u8 {
        self.tour.as_ref().map_or(0, |tour| tour.variation)
    }

    pub fn start_catalogue(&mut self, seed: u64) {
        let seen = WORLDS.map(|w| w.id);
        self.tour = Some(Tour::new(seed, &seen[..(self.index + 1).min(seen.len())]));
    }

    pub fn special(&self) -> Option<Special> {
        match self.act() {
            Some(Act::Special(kind)) => Some(kind),
            Some(Act::Scene(..)) => None,
            None => (self.index == WORLDS.len()).then_some(Special::Chladni),
        }
    }

    pub fn world(&self) -> Option<World> {
        let mut w = *WORLDS.get(self.index)?;
        if let Some(Act::Scene(id, _)) = self.act() {
            w.id = id;
            if !WORLDS.iter().any(|w| w.id == id) {
                w.scale = match id {
                    94 | 103 | 121 => 1.04,
                    55 | 71 | 128 | 220 | 223 | 226 => 1.25,
                    _ => 1.63,
                };
                w.height = 0.15;
            }
        }
        Some(w)
    }

    pub fn design(&self) -> Design {
        if let Some(act) = self.act() {
            return act.space();
        }
        if self.index == WORLDS.len() {
            Design::Chladni
        } else {
            ROTATION[(self.index + self.offset) % ROTATION.len()]
        }
    }
    // Metres along the recentered -Z axis. Both eyes use the same
    // chapter clock, independent of head orientation and musical tempo.
    pub fn distance(&self) -> f32 {
        self.age * 0.4
    }

    pub fn duration(&self) -> f32 {
        #[cfg(test)]
        if self.excerpt {
            return 4.8;
        }
        if self.special().is_some() {
            22.
        } else {
            32.
        }
    }

    pub fn tick(&mut self, dt: f32, ready: bool, animate: bool) {
        let dt = dt.clamp(0., 0.1);
        if animate {
            self.age += dt;
        }
        // Move through the ocean during shader compilation. If more than
        // half the opening would be missing, give Sepia another full pass.
        self.repeat_opening |= !ready && self.age >= 16.;
        let duration = self.duration();
        if self.age >= duration {
            if !animate {
                return;
            }
            self.arrival = (self.arrival - dt / 1.2).max(0.);
            if self.arrival == 0. {
                self.crossed = true;
                if self.repeat_opening {
                    self.repeat_opening = false;
                } else if let Some(tour) = &mut self.tour {
                    self.index = match tour.advance() {
                        Act::Special(_) => WORLDS.len(),
                        Act::Scene(id, _) => profile(id),
                    };
                } else {
                    self.index = (self.index + 1) % CHAPTERS;
                    if self.index == 0 {
                        self.offset = (self.offset + 2) % ROTATION.len();
                    }
                }
                self.age = 0.;
            }
        } else {
            self.arrival = (self.arrival + dt / 1.5).min(1.);
        }
    }
}

pub(super) fn profile(id: u32) -> usize {
    match id {
        17 | 28 | 29 | 35 | 90 | 94 | 97 | 100 | 108 | 114 | 117 | 135 | 220 | 226 => 2,
        50 | 67 | 76 | 102 | 103 | 120 | 128 | 133 | 230 => 0,
        73 | 77 | 80 | 85 | 93 | 111 | 112 | 130 | 132 | 218 | 224 => 3,
        55 | 60 | 71 | 87 | 106 | 118 | 121 | 123 | 126 | 229 | 232 | 233 => 4,
        53 | 64 | 68 | 101 | 122 | 125 | 127 | 137 | 223 => 1,
        _ => id as usize % WORLDS.len(),
    }
}

pub(super) fn featured(id: u32) -> bool {
    (id as usize) < crate::choreography::WORLDS
}
