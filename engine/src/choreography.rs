//! Phrase-scale decisions, independent of frame rate. A beat can open the next
//! passage, but a track with no reliable pulse still has a complete journey.
use crate::rhythm::Rhythm;
use crate::voice::Voice;
#[path = "casting.rs"]
mod casting;
#[path = "dance.rs"]
mod dance;
#[path = "flight.rs"]
mod flight;
pub(crate) use flight::{Descent, Flight};
#[path = "refrain.rs"]
mod refrain;
#[path = "special.rs"]
pub(crate) mod special;
#[path = "spectroscope.rs"]
pub(crate) mod spectroscope;
use crate::harmony::Harmony;
pub const WORLDS: usize = 234;
pub const CROSSINGS: usize = 14;
// Measure from the start of one crossing to the next. Even at maximum
// drive, allow at least 24.77 s between cues after the opening, including
// the 6–7.5 s fold. The wait for a musical accent doesn't scale with it.
// Beat tracking, accent windows and in-scene movement use real audio time.
const SCENE_TIME_SCALE: f32 = 4.4;

fn minimum_length(intro: bool, drive: f32) -> f32 {
    if intro {
        3.39 - 0.411 * drive
    } else {
        6.78 - 1.15 * drive
    }
}

#[derive(Default, Clone, Copy, Debug)]
pub struct Journey {
    pub current: u32,
    pub next: u32,
    pub mix: f32,
    pub appearance: [u32; 2],
    /// The musical character of each scene's first entrance. Colors stay
    /// independent, while the geometry evolves from this shape on reprises.
    pub first_shape: [u8; 2],
    pub depth: f32,
    pub pitch: f32,
    pub warmth: f32,
    /// Converge on a single centre for a sustained instrumental build.
    /// This value controls large spatial changes only. Individual strokes
    /// continue to use the exact time of each strike.
    pub unison: f32,
    pub arousal: f32,
    pub bow: f32,
    /// Pitch bend, elevation, opening and stereo placement of a vocal phrase.
    /// Only large-scale pose uses these gently damped controls. Light and the
    /// actual notes keep their original timing on the fast path.
    pub poise: [f32; 4],
    /// Seconds since a real kick or a high-frequency attack. No predicted notes.
    pub ripples: [f32; 4],
    pub weights: [f32; 4],
    pub movement: dance::Movement,
    pub(crate) instrument: spectroscope::Cue,
    pub(crate) special: Option<special::Cue>,
    /// Harmonic light, physical energy, change of instrumentation and
    /// recognition of a returning theme. Independent of the fast accents.
    pub climate: [f32; 4],
    /// Family and inclination of the passage. Fixed throughout a handoff.
    pub bridge: [f32; 2],
    pub(crate) flight: Flight,
    pub(crate) descent: Descent,
    #[cfg(test)]
    pub recalled: Option<(u32, f32)>,
}

impl Journey {
    pub fn opening(id: u32) -> Self {
        assert!((id as usize) < WORLDS);
        Self {
            current: id,
            next: id,
            ..Self::default()
        }
    }
}

// Kept inline to avoid heap traffic when a device or track restarts.
// Arrays larger than 32 elements need an explicit initial value.
struct Tour {
    used: [usize; WORLDS],
    visits: [u32; WORLDS],
    shapes: [u8; WORLDS],
}
impl Default for Tour {
    fn default() -> Self {
        Self {
            used: [0; WORLDS],
            visits: [0; WORLDS],
            shapes: [0; WORLDS],
        }
    }
}

#[derive(Default)]
pub struct Conductor {
    count: usize,
    length: f32,
    eligible: f32,
    major_pending: bool,
    next_descent: usize,
    change: f32,
    dancer: dance::Dancer,
    instruments: spectroscope::Player,
    specials: special::Player,
    memory: refrain::Memory,
    beat: u32,
    reserve: Option<u32>,
    expiry: f32,
    lead: f32,
    attacks: f32,
    darkness: f32,
    tour: Tour,
    last_crossing: [usize; CROSSINGS],
    last: u32,
    pub(crate) shuffle_seed: u64,
    ready: bool,
    mean: [f32; 6],
    singing: f32,
}

fn smooth(y: &mut f32, x: f32, dt: f32, tau: f32) {
    *y = x + (*y - x) * (-dt / tau).exp();
}
fn unit(x: f32) -> f32 {
    x.clamp(0., 1.)
}

impl Conductor {
    fn choose(&self, r: &Rhythm, j: &Journey) -> u32 {
        // The same intensity can come from very different music. Give
        // voices, the drum kit and sustained harmonies separate votes.
        let [low, high, pulse, width, body, flux] = self.mean;
        let [light, drive, surprise, echo] = j.climate;
        let tension = unit(0.37 * body + 0.33 * low + 0.47 * high + 0.26 * pulse);
        let sing = unit((self.singing - 0.24) * 1.86);
        let sustain = self.lead * (1. - 0.67 * drive);
        let sky = 0.5 + 0.5 * light;
        let dusk = 1. - sky;
        let metal = unit(2.5 * high + 0.32 * self.attacks);
        let space = unit(1.83 * width);
        let throb = unit(0.79 * low + 0.47 * pulse + 0.19 * r.dynamics.drop);
        let swing = r.groove.swing;
        let lift = unit(surprise + 0.51 * echo + 0.84 * r.dynamics.drop);
        let affinities: [f32; WORLDS] = [
            0.14 + 0.39 * flux + 0.26 * space + 0.34 * body + 0.23 * light,
            0.02 + 0.68 * metal + 0.33 * tension + 0.34 * pulse + 0.27 * lift,
            0.06 + 0.72 * low + 0.39 * throb + 0.28 * pulse + 0.19 * dusk + 0.17 * lift,
            0.13 + 0.62 * (1. - tension)
                + 0.36 * space
                + 0.19 * j.pitch
                + 0.17 * dusk
                + 0.29 * swing,
            0.14 + 0.35 * body + 0.21 * sustain + 0.27 * flux + 0.29 * j.warmth + 0.35 * sky,
            0.04 + 0.34 * pulse + 0.26 * body + 0.31 * dusk + 0.58 * lift + 0.28 * swing,
            0.08 + 0.29 * space + 0.31 * flux + 0.28 * (1. - pulse) + 0.31 * drive + 0.27 * metal,
            0.13 + 0.59 * body + 0.45 * throb + 0.28 * j.warmth + 0.25 * sky + 0.14 * lift,
            0.12 + 0.41 * space + 0.37 * metal + 0.28 * flux + 0.37 * sustain + 0.13 * swing,
            0.10 + 0.57 * (1. - tension)
                + 0.33 * j.warmth
                + 0.21 * space
                + 0.38 * dusk
                + 0.16 * low,
            0.05 + 0.31 * j.pitch + 0.46 * body + 0.24 * (1. - low) + 0.4 * sky + 0.21 * sing,
            0.08 + 0.34 * flux + 0.33 * metal + 0.28 * (1. - pulse) + 0.43 * space + 0.31 * swing,
            0.08 + 0.37 * tension + 0.39 * throb + 0.26 * pulse + 0.41 * drive + 0.12 * r.kick,
            0.05 + 0.31 * j.pitch
                + 0.21 * space
                + 0.26 * self.lead
                + 0.31 * sky
                + 0.64 * sing
                + 0.25 * metal,
            0.08 + 0.24 * body
                + 0.19 * j.warmth
                + 0.28 * sustain
                + (1.06 + 0.41 * (1. - drive)) * sing,
            0.21 + 0.51 * space + 0.37 * sustain + 0.31 * body + 0.197 * lift + 0.21 * sky, // Atlas
            0.17 + 0.39 * dusk + 0.28 * space + 0.33 * sustain + 0.28 * low + 0.27 * swing, // Mycelium
            0.14 + 0.46 * dusk + 0.38 * throb + 0.27 * metal + 0.26 * drive + 0.27 * swing, // Strix
            0.083
                + 0.64 * pulse
                + 0.27 * metal
                + 0.47 * r.groove.certainty
                + 0.26 * swing
                + 0.091 * throb, // Orrery
            0.166
                + 0.34 * space
                + 0.47 * j.warmth
                + 0.39 * sustain
                + 0.27 * sing
                + 0.21 * j.pitch
                + 0.15 * swing, // Koi
            0.091 + 0.43 * space + 0.46 * sustain + 0.33 * body + 0.28 * sky + 0.16 * lift, // Vesper
            0.12 + 0.33 * flux + 0.34 * body + 0.36 * space + 0.27 * drive + 0.39 * swing, // Mercury
            0.083 + 0.34 * flux + 0.35 * lift + 0.31 * throb + 0.34 * space + 0.21 * sky, // Breaker
            0.079
                + 0.48 * space
                + 0.39 * sustain
                + 0.21 * body
                + 0.28 * dusk
                + 0.19 * lift
                + 0.24 * flux, // Andromeda
            0.131
                + 0.43 * metal
                + 0.37 * sing
                + 0.39 * sustain
                + 0.38 * space
                + 0.16 * sky
                + 0.24 * swing, // Luna
            0.081
                + 0.36 * sustain
                + 0.41 * body
                + 0.41 * sing
                + 0.33 * space
                + 0.31 * (1. - drive)
                + 0.13 * echo, // Stillpoint
            0.113 + 0.34 * metal + 0.39 * pulse + 0.38 * flux + 0.37 * drive + 0.34 * lift, // Evergarden
            0.131 + 0.39 * drive + 0.34 * metal + 0.35 * throb + 0.26 * space + 0.19 * lift, // Neon
            0.073
                + 0.42 * low
                + 0.36 * drive
                + 0.47 * sing
                + 0.31 * lift
                + 0.28 * dusk
                + 0.183 * swing, // Draco
            0.096
                + 0.54 * space
                + 0.32 * metal
                + 0.44 * throb
                + 0.36 * swing
                + 0.16 * body
                + 0.17 * flux, // Helix
            0.064
                + 0.58 * space
                + 0.431 * drive
                + 0.367 * flux
                + 0.301 * metal
                + 0.231 * lift
                + 0.113 * sing, // Plume
            0.128
                + 0.51 * sing
                + 0.31 * space
                + 0.36 * sustain
                + 0.36 * dusk
                + 0.221 * body
                + 0.24 * echo, // Diviner
            0.11 + 0.31 * space
                + 0.501 * metal
                + 0.31 * drive
                + 0.379 * pulse
                + 0.23 * flux
                + 0.21 * sky, // Polyphony
            0.143
                + 0.417 * sustain
                + 0.27 * space
                + 0.23 * body
                + 0.291 * swing
                + 0.239 * sky
                + 0.31 * sing
                + 0.131 * lift, // Mirage
            0.036
                + 0.461 * throb
                + 0.44 * drive
                + 0.381 * pulse
                + 0.346 * metal
                + 0.293 * swing
                + 0.173 * lift, // Labyrinth
            0.133
                + 0.437 * low
                + 0.417 * swing
                + 0.335 * body
                + 0.293 * sustain
                + 0.217 * space
                + 0.31 * dusk
                + 0.203 * echo, // Majestic
            0.121
                + 0.371 * low
                + 0.481 * space
                + 0.463 * sustain
                + 0.471 * sing
                + 0.181 * dusk
                + 0.163 * echo, // Leviathan
            0.061
                + 0.391 * sky
                + 0.461 * sustain
                + 0.409 * sing
                + 0.307 * low
                + 0.211 * space
                + 0.19 * body, // Arbor
            0.013
                + 0.421 * drive
                + 0.374 * pulse
                + 0.373 * space
                + 0.291 * throb
                + 0.241 * metal
                + 0.217 * lift, // Citadel
            0.019
                + 0.469 * drive
                + 0.389 * low
                + 0.327 * throb
                + 0.241 * metal
                + 0.313 * lift
                + 0.111 * sky, // Corona
            0.071
                + 0.39 * sustain
                + 0.471 * swing
                + 0.481 * sing
                + 0.237 * body
                + 0.219 * space
                + 0.293 * pulse
                + 0.131 * lift, // Arabesque
            0.017
                + 0.371 * metal
                + 0.339 * flux
                + 0.457 * swing
                + 0.491 * space
                + 0.31 * throb
                + 0.217 * dusk, // Synapse
            0.071
                + 0.33 * space
                + 0.273 * body
                + 0.374 * lift
                + 0.31 * sustain
                + 0.391 * throb
                + 0.187 * sky, // Opaline
            0.077
                + 0.317 * space
                + 0.247 * metal
                + 0.427 * flux
                + 0.423 * drive
                + 0.317 * body
                + 0.291 * throb
                + 0.191 * swing, // Manyfold
            0.037
                + 0.411 * metal
                + 0.471 * dusk
                + 0.31 * throb
                + 0.271 * body
                + 0.311 * swing
                + 0.19 * lift
                + 0.21 * sing, // Nightwatch
            0.023
                + 0.41 * sustain
                + 0.31 * body
                + 0.39 * throb
                + 0.211 * metal
                + 0.339 * space
                + 0.211 * drive
                + 0.131 * sky, // Resonance
            0.027
                + 0.473 * drive
                + 0.39 * pulse
                + 0.371 * low
                + 0.371 * space
                + 0.217 * dusk
                + 0.219 * lift, // Grotto
            0.033
                + 0.391 * lift
                + 0.343 * drive
                + 0.341 * sky
                + 0.431 * sing
                + 0.23 * space
                + 0.341 * body
                + 0.211 * throb, // Firebird
            0.067
                + 0.391 * sky
                + 0.374 * sing
                + 0.341 * space
                + 0.431 * sustain
                + 0.232 * swing
                + 0.199 * echo, // Paper Flight
            0.031
                + 0.392 * metal
                + 0.421 * pulse
                + 0.359 * drive
                + 0.41 * swing
                + 0.328 * throb
                + 0.204 * flux, // Switchyard
            0.053
                + 0.428 * dusk
                + 0.338 * body
                + 0.389 * space
                + 0.348 * low
                + 0.293 * sustain
                + 0.28 * lift, // Solar Barque
            0.019
                + 0.513 * drive
                + 0.329 * pulse
                + 0.336 * metal
                + 0.394 * flux
                + 0.373 * swing
                + 0.297 * space, // Counterflow
            0.063
                + 0.458 * sustain
                + 0.397 * space
                + 0.351 * sing
                + 0.343 * sky
                + 0.282 * echo
                + 0.271 * metal, // Wisteria
            0.036
                + 0.483 * pulse
                + 0.394 * low
                + 0.414 * swing
                + 0.367 * throb
                + 0.317 * body
                + 0.238 * space, // Censer
            0.067
                + 0.394 * metal
                + 0.367 * sustain
                + 0.397 * swing
                + 0.348 * space
                + 0.243 * sky
                + 0.268 * flux, // Tidepool
            0.026
                + 0.414 * pulse
                + 0.483 * swing
                + 0.363 * throb
                + 0.373 * drive
                + 0.289 * lift
                + 0.26 * dusk, // Arcade
            0.04 + 0.351 * tension
                + 0.357 * drive
                + 0.436 * metal
                + 0.346 * space
                + 0.291 * lift
                + 0.282 * flux, // Bismuth
            0.063
                + 0.327 * low
                + 0.383 * sustain
                + 0.379 * space
                + 0.383 * sing
                + 0.24 * dusk
                + 0.331 * body, // Manta
            // A busy, wide drum kit lights both sides of the city. Throb
            // already includes low bass. A sustained sub alone is not a storm.
            0.023
                + 0.303 * drive
                + 0.347 * flux
                + 0.356 * throb
                + 0.395 * metal
                + 0.217 * dusk
                + 0.389 * space, // Voltage
            0.073
                + 0.489 * space
                + 0.361 * sustain
                + 0.421 * low
                + 0.25 * sing
                + 0.277 * echo
                + 0.238 * sky, // Cassini
            0.049 + 0.51 * sustain + 0.339 * pulse + 0.436 * space + 0.32 * dusk + 0.27 * echo, // Beacon
            0.023 + 0.651 * throb + 0.361 * lift + 0.342 * metal + 0.211 * drive + 0.296 * j.warmth, // Ferrofluid
            0.081 + 0.36 * body + 0.393 * swing + 0.433 * space + 0.355 * sky + 0.274 * flux, // Damask
            0.013 + 0.473 * pulse + 0.386 * metal + 0.399 * lift + 0.539 * drive + 0.159 * j.pitch, // Slipstream
            0.039
                + 0.433 * swing
                + 0.533 * pulse
                + 0.41 * self.attacks
                + 0.264 * metal
                + 0.211 * body, // Reliquary
            0.091 + 0.413 * sky + 0.29 * low + 0.407 * j.warmth + 0.321 * sustain + 0.227 * flux, // Painted Desert
            0.031
                + 0.451 * space
                + 0.346 * sustain
                + 0.283 * width
                + 0.419 * lift
                + 0.297 * sky
                + 0.193 * high, // Borealis
            0.017
                + 0.391 * body
                + 0.311 * surprise
                + 0.331 * sustain
                + 0.283 * width
                + 0.523 * sing
                + 0.211 * throb, // Rill
            0.017
                + 0.391 * lift
                + 0.374 * swing
                + 0.476 * sing
                + 0.311 * width
                + 0.289 * high
                + 0.203 * metal, // Palmette
            0.033
                + 0.481 * throb
                + 0.311 * sky
                + 0.311 * swing
                + 0.337 * width
                + 0.373 * light
                + 0.203 * sustain, // Halocline
            0.011
                + 0.419 * drive
                + 0.327 * metal
                + 0.381 * tension
                + 0.391 * self.attacks
                + 0.291 * swing
                + 0.233 * throb, // Fugue
            0.013
                + 0.531 * sing
                + 0.311 * sustain
                + 0.329 * high
                + 0.347 * metal
                + 0.223 * tension
                + 0.219 * self.attacks
                + 0.143 * j.pitch, // Antiphon
            0.043
                + 0.347 * dusk
                + 0.427 * low
                + 0.289 * surprise
                + 0.351 * tension
                + 0.317 * space
                + 0.239 * throb, // Redshift
            0.026
                + 0.381 * tension
                + 0.309 * throb
                + 0.561 * sustain
                + 0.271 * light
                + 0.337 * space
                + 0.281 * echo, // Lantern
            0.014
                + 0.371 * low
                + 0.427 * sing
                + 0.39 * swing
                + 0.329 * dusk
                + 0.291 * width
                + 0.201 * sustain, // Inkfall
            0.051
                + 0.471 * width
                + 0.453 * metal
                + 0.311 * tension
                + 0.233 * self.lead
                + 0.298 * swing
                + 0.29 * body, // Harmonograph
            0.037
                + 0.379 * throb
                + 0.337 * swing
                + 0.547 * sing
                + 0.213 * space
                + 0.324 * echo
                + 0.227 * j.warmth, // Chambers
            0.028
                + 0.519 * pulse
                + 0.327 * sustain
                + 0.249 * j.pitch
                + 0.481 * dusk
                + 0.311 * lift
                + 0.187 * low, // Sandglass
            0.034 + 0.399 * width + 0.455 * pulse + 0.383 * drive + 0.429 * throb + 0.341 * flux, // Fathom
            0.027
                + 0.481 * swing
                + 0.297 * tension
                + 0.431 * pulse
                + 0.387 * high
                + 0.313 * echo
                + 0.137 * light, // Knotwork
            0.037
                + 0.391 * tension
                + 0.393 * drive
                + 0.474 * low
                + 0.471 * metal
                + 0.317 * self.attacks, // Scorpio
            0.039 + 0.473 * space + 0.351 * lift + 0.349 * high + 0.439 * sky + 0.391 * sustain, // Sidereal
            0.027
                + 0.389 * width
                + 0.479 * tension
                + 0.364 * echo
                + 0.417 * swing
                + 0.231 * self.lead
                + 0.211 * pulse, // Confluence
            0.033 + 0.413 * sustain + 0.417 * sing + 0.392 * echo + 0.377 * tension + 0.463 * lift, // Undertow
            0.043
                + 0.31 * space
                + 0.37 * sustain
                + 0.27 * lift
                + 0.51 * high
                + 0.61 * j.pitch
                + 0.41 * flux, // Skyfall
            0.051 + 0.51 * sky + 0.39 * sing + 0.43 * lift + 0.317 * metal + 0.143 * j.pitch, // Khepri
            0.061 + 0.573 * pulse + 0.417 * swing + 0.327 * tension + 0.397 * space + 0.239 * lift, // Stepwell
            0.039 + 0.391 * low + 0.37 * swing + 0.47 * dusk + 0.34 * space + 0.29 * self.lead, // Octave
            0.061 + 0.43 * sustain + 0.373 * space + 0.411 * swing + 0.39 * sing + 0.33 * body, // Sumi
            0.061 + 0.46 * throb + 0.46 * lift + 0.391 * metal + 0.39 * flux + 0.29 * sky, // Thunderhead
            0.033 + 0.53 * sing + 0.49 * j.pitch + 0.31 * low + 0.31 * dusk + 0.21 * sustain, // Hart
            0.07 + 0.49 * metal + 0.51 * flux + 0.53 * high + 0.33 * self.attacks + 0.19 * lift, // Cascade
            0.11 + 0.53 * j.pitch + 0.49 * swing + 0.37 * throb + 0.29 * echo + 0.23 * body, // Paradox
            0.04 + 0.39 * j.pitch + 0.46 * sustain + 0.47 * sing + 0.391 * space + 0.29 * lift, // Offering
            0.09 + 0.51 * sustain + 0.36 * width + 0.34 * swing + 0.31 * sing + 0.29 * high, // Murmuration
            0.11 + 0.53 * j.pitch + 0.38 * body + 0.47 * metal + 0.31 * swing + 0.23 * tension, // Geode
            0.04 + 0.39 * echo + 0.47 * j.pitch + 0.56 * sing + 0.23 * tension + 0.34 * pulse, // Argus
            0.03 + 0.64 * sing + 0.46 * sustain + 0.39 * dusk + 0.41 * echo + 0.17 * space, // Hypnos
            0.07 + 0.39 * light
                + 0.439 * sky
                + 0.41 * high
                + 0.731 * space
                + 0.213 * lift
                + 0.177 * self.lead, // Iridescence
            0.041
                + 0.637 * throb
                + 0.447 * drive
                + 0.31 * metal
                + 0.319 * tension
                + 0.41 * lift
                + 0.15 * high, // Caldera
            0.041 + 0.419 * sky + 0.517 * space + 0.31 * high + 0.659 * sustain + 0.39 * sing, // Zephyr
            0.049
                + 0.481 * body
                + 0.447 * light
                + 0.31 * space
                + 0.47 * swing
                + 0.327 * j.pitch
                + 0.331 * drive, // Villarceau
            0.041
                + 0.71 * sustain
                + 0.43 * (1. - pulse)
                + 0.28 * space
                + 0.31 * swing
                + 0.14 * j.warmth, // Minogame
            0.04 + 0.45 * space + 0.43 * sustain + 0.49 * swing + 0.37 * high + 0.27 * throb, // Foxfire
            0.04 + 0.49 * j.warmth + 0.51 * lift + 0.33 * sing + 0.37 * light + 0.27 * sustain, // Aureole
            0.04 + 0.57 * drive + 0.45 * flux + 0.39 * tension + 0.41 * width + 0.37 * throb, // Attractor
            0.04 + 0.59 * space + 0.43 * sing + 0.41 * j.warmth + 0.37 * light + 0.37 * sustain, // Pagoda
            0.04 + 0.59 * tension + 0.43 * metal + 0.37 * swing + 0.27 * echo + 0.34 * sustain, // Babel
            0.039 + 0.83 * self.attacks + 0.53 * high + 0.21 * sky + 0.43 * flux + 0.22 * metal, // Odonata
            0.04 + 0.49 * width + 0.61 * sustain + 0.38 * j.warmth + 0.27 * swing + 0.19 * flux, // Sirocco
            0.04 + 0.49 * tension + 0.53 * width + 0.47 * drive + 0.39 * flux + 0.27 * surprise, // Tempest
            0.04 + 0.61 * high + 0.39 * space + 0.49 * echo + 0.27 * sky + 0.17 * lift, // Radiolaria
            0.04 + 0.51 * pulse + 0.39 * swing + 0.38 * metal + 0.47 * throb + 0.17 * tension, // Tessera
            0.03 + 0.53 * pulse + 0.47 * drive + 0.41 * self.attacks + 0.38 * high + 0.27 * lift, // Hanabi
            0.049
                + 0.61 * j.pitch
                + 0.34 * pulse
                + 0.37 * dusk
                + 0.37 * swing
                + 0.19 * self.attacks, // Nocturne
            0.07 + 0.67 * width + 0.38 * swing + 0.31 * flux + 0.29 * throb, // Faraday
            0.05 + 0.49 * sustain + 0.57 * space + 0.41 * sky + 0.27 * lift, // Glacier
            0.04 + 0.71 * dusk + 0.39 * tension + 0.53 * high + 0.311 * drive, // Chiroptera
            0.041 + 0.791 * swing + 0.431 * throb + 0.339 * pulse + 0.23 * sky, // Pilgrim
            0.03 + 0.67 * width + 0.497 * pulse + 0.297 * tension + 0.471 * flux, // Duet
            0.04 + 0.62 * throb + 0.431 * tension + 0.279 * echo + 0.37 * self.attacks, // Dionaea
            0.047 + 0.71 * space + 0.21 * sky + 0.66 * lift + 0.26 * body,   // Redwood
            0.031 + 0.67 * low + 0.57 * throb + 0.43 * pulse + 0.27 * tension + 0.33 * body, // Systole
            0.037 + 0.641 * sustain + 0.617 * metal + 0.439 * lift + 0.41 * tension + 0.319 * body, // Concerto
            0.037 + 0.619 * swing + 0.417 * high + 0.437 * width + 0.39 * echo + 0.311 * flux, // Scintilla
            0.03 + 0.619 * swing + 0.471 * lift + 0.431 * sing + 0.319 * width + 0.271 * pulse, // Samara
            0.039 + 0.51 * metal + 0.43 * lift + 0.331 * sky + 0.617 * space + 0.271 * pulse, // Lagrange
            0.031 + 0.67 * pulse + 0.59 * swing + 0.53 * throb + 0.27 * low + 0.27 * metal, // Lacquer
            0.033 + 0.53 * swing + 0.46 * lift + 0.37 * width + 0.417 * sing + 0.29 * j.warmth, // Hippocampus
            0.037 + 0.611 * sky + 0.491 * sustain + 0.53 * lift + 0.31 * light + 0.211 * flux, // Parhelion
            0.039
                + 0.73 * pulse
                + 0.37 * metal
                + 0.43 * tension
                + 0.311 * self.attacks
                + 0.43 * swing, // Ascent
            0.039 + 0.53 * swing + 0.51 * width + 0.417 * high + 0.37 * metal + 0.29 * echo, // Harlequin
            0.033 + 0.89 * sing + 0.57 * self.lead + 0.311 * dusk + 0.31 * tension + 0.21 * low, // Memento
            0.039 + 0.49 * throb + 0.51 * swing + 0.46 * j.pitch + 0.36 * flux + 0.27 * j.warmth, // Actinia
            0.09 + 0.51 * swing + 0.44 * flux + 0.58 * tension + 0.45 * metal + 0.71 * j.pitch, // Ariadne
            0.04 + 0.71 * space + 0.41 * width + 0.51 * lift + 0.27 * sing + 0.37 * j.warmth, // Aerostat
            0.04 + 0.69 * throb + 0.37 * flux + 0.49 * metal + 0.37 * drive + 0.61 * j.pitch, // Filament
            0.06 + 0.63 * tension + 0.719 * echo + 0.49 * sing + 0.41 * space + 0.37 * j.pitch, // Ophanim
            0.04 + 0.71 * throb + 0.37 * metal + 0.55 * lift + 0.34 * tension, // Prominence
            0.04 + 0.71 * space + 0.51 * sustain + 0.36 * echo + 0.34 * dusk, // Cenote
            0.04 + 0.49 * metal + 0.47 * pulse + 0.54 * j.warmth + 0.38 * sing, // Rosette
            0.04 + 0.57 * swing + 0.51 * flux + 0.38 * width + 0.47 * lift, // Oxbow
            0.03 + 0.63 * sing + 0.49 * sustain + 0.39 * sky + 0.41 * space, // Sarus
            0.04 + 0.59 * drive + 0.51 * throb + 0.49 * swing + 0.37 * flux, // Lenticular
            0.04 + 0.61 * high + 0.53 * space + 0.43 * sky + 0.41 * echo, // Pappus
            0.03 + 0.51 * flux + 0.47 * metal + 0.46 * echo + 0.49 * pulse, // Noctiluca
            0.04 + 0.69 * sing + 0.37 * tension + 0.43 * dusk + 0.51 * j.pitch, // Janus
            0.03 + 0.61 * self.attacks + 0.43 * high + 0.43 * width + 0.47 * dusk, // Monsoon
            0.04 + 0.57 * metal + 0.39 * sustain + 0.53 * lift + 0.41 * body, // Rime
            0.04 + 0.61 * pulse + 0.43 * surprise + 0.51 * drive + 0.39 * width, // Parallax
            0.04 + 0.59 * dusk + 0.43 * low + 0.57 * tension + 0.39 * echo, // Blackwater
            0.03 + 0.59 * space + 0.43 * swing + 0.53 * sustain + 0.39 * j.warmth, // Caravan
            0.04 + 0.49 * metal + 0.49 * flux + 0.37 * surprise + 0.49 * light, // Millefiori
            0.04 + 0.53 * lift + 0.59 * throb + 0.37 * metal + 0.39 * space, // Cordillera
            0.04 + 0.53 * sustain + 0.39 * swing + 0.61 * sky + 0.43 * echo, // Vernation
            0.04 + 0.63 * drive + 0.47 * pulse + 0.51 * metal + 0.37 * lift, // Tachyon
            0.04 + 0.49 * swing + 0.47 * pulse + 0.49 * width + 0.43 * body, // Moirai
            0.04 + 0.57 * dusk + 0.49 * drive + 0.37 * throb + 0.47 * echo, // Skybridge
            0.04 + 0.51 * echo + 0.49 * sing + 0.57 * sustain + 0.43 * space, // Siphonophore
            0.03 + 0.71 * self.attacks + 0.43 * width + 0.57 * pulse + 0.39 * lift, // Limelight
            0.04 + 0.63 * tension + 0.47 * j.warmth + 0.51 * low + 0.39 * sing, // Anubis
            0.04 + 0.49 * flux + 0.57 * light + 0.39 * surprise + 0.53 * sustain, // Chromatogram
            0.04 + 0.73 * space + 0.59 * sustain + 0.36 * dusk + 0.35 * sing, // Karst
            0.04 + 0.67 * pulse + 0.54 * drive + 0.48 * width + 0.43 * flux, // Counterphase
            0.04 + 0.63 * sing + 0.61 * tension + 0.49 * echo + 0.35 * j.warmth, // Alkahest
            0.04 + 0.61 * swing + 0.49 * high + 0.55 * width + 0.31 * sustain, // Shoal
            0.04 + 0.57 * throb + 0.55 * self.attacks + 0.39 * surprise + 0.39 * drive, // Myriapod
            0.04 + 0.71 * metal + 0.49 * light + 0.51 * surprise + 0.33 * pulse, // Dichroic
            0.04 + 0.71 * pulse + 0.41 * drive + 0.39 * swing + 0.49 * body, // Windhorse
            0.04 + 0.67 * sustain + 0.47 * dusk + 0.43 * echo + 0.39 * tension, // Hypostyle
            0.04 + 0.61 * high + 0.59 * space + 0.47 * light + 0.37 * lift, // Dewpoint
            0.04 + 0.69 * self.attacks + 0.53 * flux + 0.49 * width + 0.39 * pulse, // Raster
            0.04 + 0.63 * j.warmth + 0.43 * metal + 0.47 * sky + 0.49 * swing, // Salinas
            0.04 + 0.59 * low + 0.61 * sing + 0.49 * sustain + 0.41 * throb, // Thalassa
            0.04 + 0.61 * drive + 0.41 * swing + 0.51 * tension + 0.49 * metal, // Triskelion
            0.04 + 0.71 * low + 0.57 * body + 0.49 * surprise + 0.29 * dusk, // Bengal
            0.04 + 0.69 * space + 0.57 * echo + 0.39 * width + 0.43 * sky, // Wayfinder
            0.04 + 0.67 * throb + 0.47 * sing + 0.43 * swing + 0.39 * pulse, // Azimuth
            0.04 + 0.61 * sustain + 0.51 * lift + 0.43 * sing + 0.39 * j.warmth, // Sarabande
            0.04 + 0.59 * high + 0.49 * light + 0.51 * drive + 0.39 * flux, // Cataract
            0.04 + 0.61 * swing + 0.49 * pulse + 0.43 * width + 0.57 * surprise, // Interlock
            0.04 + 0.63 * sing + 0.57 * high + 0.53 * lift + 0.37 * sky, // Psaltery
            0.04 + 0.71 * low + 0.59 * tension + 0.43 * sustain + 0.31 * body, // Lamassu
            0.04 + 0.63 * metal + 0.51 * echo + 0.53 * dusk + 0.43 * surprise, // Kintsugi
            0.04 + 0.53 * sustain + 0.53 * j.warmth + 0.37 * sing + 0.57 * space, // Votive
            0.04 + 0.63 * flux + 0.47 * metal + 0.55 * throb + 0.39 * drive, // Phosphene
            0.04 + 0.61 * sing + 0.53 * sky + 0.43 * lift + 0.51 * j.warmth, // Orchid
            0.04 + 0.67 * space + 0.57 * echo + 0.53 * sustain + 0.41 * tension, // Umbra
            0.04 + 0.71 * drive + 0.59 * lift + 0.39 * surprise + 0.43 * low, // Liftoff
            0.04 + 0.59 * echo + 0.59 * sustain + 0.39 * body + 0.43 * width, // Odeon
            0.04 + 0.73 * pulse + 0.51 * swing + 0.53 * high + 0.41 * metal, // Isochron
            0.04 + 0.59 * flux + 0.43 * metal + 0.53 * sing + 0.49 * light, // Chameleon
            0.04 + 0.63 * swing + 0.49 * flux + 0.53 * body + 0.43 * lift, // Ebru
            0.04 + 0.71 * drive + 0.57 * pulse + 0.47 * metal + 0.49 * high, // Interchange
            0.04 + 0.61 * low + 0.51 * throb + 0.57 * dusk + 0.41 * space, // Basalt
            0.04 + 0.61 * sing + 0.57 * echo + 0.49 * metal + 0.43 * swing, // Kelir
            0.04 + 0.57 * flux + 0.61 * high + 0.53 * surprise + 0.51 * pulse, // Cantor
            0.04 + 0.63 * sustain + 0.47 * space + 0.57 * echo + 0.43 * j.warmth, // Palimpsest
            0.04 + 0.69 * sing + 0.53 * sustain + 0.49 * j.warmth + 0.43 * body, // Cadenza
            0.04 + 0.67 * drive + 0.51 * metal + 0.61 * throb + 0.39 * surprise, // Foundry
            0.04 + 0.57 * dusk + 0.51 * swing + 0.57 * echo + 0.39 * width, // Tenement
            0.04 + 0.63 * sky + 0.49 * space + 0.53 * sustain + 0.47 * lift, // Alpenglow
            0.04 + 0.73 * pulse + 0.41 * flux + 0.57 * swing + 0.43 * drive, // Zoetrope
            0.04 + 0.59 * echo + 0.51 * light + 0.57 * space + 0.47 * surprise, // Anamorph
            0.04 + 0.63 * echo + 0.73 * metal + 0.49 * low + 0.41 * pulse, // Belfry
            0.04 + 0.59 * high + 0.53 * swing + 0.57 * flux + 0.51 * body, // Jacquard
            0.04 + 0.69 * surprise + 0.61 * throb + 0.57 * dusk + 0.49 * high, // Mantis
            0.04 + 0.69 * drive + 0.63 * lift + 0.61 * throb + 0.47 * metal, // Theia
            0.04 + 0.57 * space + 0.59 * swing + 0.53 * j.warmth + 0.51 * echo, // Flotilla
            0.04 + 0.61 * light + 0.63 * sustain + 0.57 * lift + 0.47 * sing, // Helianthus
            0.04 + 0.57 * sustain + 0.49 * space + 0.51 * echo + 0.39 * dusk, // Polder
            0.04 + 0.63 * low + 0.59 * pulse + 0.51 * lift + 0.61 * drive, // Afterturn
            0.04 + 0.67 * swing + 0.57 * pulse + 0.53 * metal + 0.51 * flux, // Atta
            0.04 + 0.59 * echo + 0.59 * metal + 0.47 * j.pitch + 0.61 * dusk, // Alembic
            0.04 + 0.57 * j.warmth + 0.63 * body + 0.71 * sing + 0.39 * light, // Pelagos
            0.04 + 0.59 * space + 0.63 * surprise + 0.53 * high + 0.41 * throb, // Doublet
            0.04 + 0.61 * drive + 0.59 * low + 0.57 * sustain + 0.47 * flux, // Accretion
            0.04 + 0.63 * echo + 0.51 * space + 0.49 * dusk + 0.61 * j.pitch, // Interferometer
            0.04 + 0.71 * sing + 0.47 * throb + 0.51 * lift + 0.49 * high, // Naja
            0.04 + 0.63 * surprise + 0.61 * echo + 0.53 * sing + 0.51 * j.warmth, // Lierne
            0.04 + 0.67 * pulse + 0.67 * metal + 0.49 * flux + 0.57 * drive, // Ignition
            0.04 + 0.51 * space + 0.59 * surprise + 0.61 * high + 0.57 * swing, // Talbot
            0.04 + 0.61 * sustain + 0.53 * dusk + 0.57 * echo + 0.53 * sing, // Torii
            0.04 + 0.61 * swing + 0.71 * pulse + 0.49 * flux + 0.51 * lift, // Kaleidocycle
            0.04 + 0.71 * low + 0.67 * drive + 0.41 * metal + 0.47 * throb, // Tyrant
            0.04 + 0.59 * high + 0.67 * space + 0.51 * swing + 0.47 * surprise, // Gerris
            0.04 + 0.63 * lift + 0.57 * j.warmth + 0.53 * echo + 0.53 * j.pitch, // Thermal
            0.04 + 0.67 * surprise + 0.59 * throb + 0.51 * flux + 0.53 * metal, // Ouchi
            0.04 + 0.61 * sustain + 0.67 * j.warmth + 0.53 * echo + 0.47 * lift, // Chankillo
            0.04 + 0.67 * low + 0.47 * metal + 0.61 * drive + 0.53 * throb, // Turbofan
            0.04 + 0.61 * sing + 0.47 * surprise + 0.63 * swing + 0.49 * space, // Sepia
            0.04 + 0.59 * high + 0.61 * space + 0.47 * swing + 0.57 * flux, // Karman
            0.04 + 0.69 * throb + 0.59 * pulse + 0.57 * drive + 0.47 * lift, // Velodrome
            0.04 + 0.67 * surprise + 0.59 * metal + 0.61 * flux + 0.47 * dusk, // Anabasis
        ];
        self.cast(r, j, affinities)
    }

    fn crossing(&self, r: &Rhythm, j: &Journey, reprise: bool) -> [f32; 2] {
        let [light, power, change, memory] = j.climate;
        let [low, high, pattern, width, body, flux] = self.mean;
        let scores: [f32; CROSSINGS] = [
            0.37 + 0.56 * body + 0.21 * light + 0.23 * r.groove.swing,
            0.12 + 0.92 * self.singing + 0.21 * width + 0.32 * change,
            0.16 + 0.55 * low + 0.34 * power + 0.24 * r.dynamics.drop,
            0.14 + 0.61 * width + 0.26 * r.groove.syncopation + 0.26 * self.lead,
            0.13 + 0.93 * high + 0.43 * pattern + 0.22 * self.attacks,
            0.09 + 0.45 * (1. - power) + 0.79 * memory + if reprise { 0.624 } else { 0. },
            // Staggered reeds, echo rings, bubbles, a rotating fan,
            // paper pleats and a wash of ink.
            0.14 + 0.55 * pattern + 0.24 * body + 0.39 * r.groove.syncopation + 0.14 * power,
            0.11 + 0.41 * power + 0.41 * low + 0.27 * memory + 0.16 * r.dynamics.drop,
            0.17 + 0.69 * high + 0.39 * width + 0.24 * self.attacks + 0.277 * change,
            0.073 + 0.31 * power + 0.28 * r.lock + 0.44 * r.groove.swing + 0.21 * width,
            0.169 + 0.469 * self.lead + 0.41 * change + 0.41 * flux + 0.29 * width,
            0.11 + 0.417 * (1. - power) + 0.29 * (1. - pattern) + 0.351 * self.singing,
            // Wide mixes split the image into two acoustic foci. A
            // harmonic change feeds the revolving, nested apertures.
            0.13 + 0.87 * width + 0.32 * body + 0.28 * pattern + 0.31 * change,
            0.11 + 0.47 * self.lead + 0.39 * power + 0.39 * change + 0.26 * memory,
        ];
        let mut top = f32::NEG_INFINITY;
        let mut choice = 0;
        for (i, x) in scores.into_iter().enumerate() {
            // Keep the last three out of the running. Older crossings
            // gradually become competitive again without a fixed playlist.
            let last = self.last_crossing[i];
            let age = self.count.saturating_sub(last);
            if last > 0 && age < 3 {
                continue;
            }
            let recent = if last > 0 {
                0.39 * unit(1. - age as f32 / 13.)
            } else {
                0.
            };
            let drift = 0.186 * (i as f32 * 2.399 + r.phrase * 0.3 + 1.2 * j.pitch).sin();
            let score = x + drift - recent;
            if score > top {
                top = score;
                choice = i;
            }
        }
        let sign = if (self.count + j.next as usize) % 2 == 0 {
            1.
        } else {
            -1.
        };
        let inclination = (0.39 + 0.21 * light + 0.31 * j.pitch + 0.42 * r.pan + 0.31 * j.poise[3])
            .clamp(0.21, 1.);
        [choice as f32, sign * inclination]
    }

    // Always finish a transition, even if the input stops halfway
    // through. An idle canvas needs only one live world.
    fn fold(&mut self, j: &mut Journey, dt: f32) -> bool {
        if j.next != j.current {
            // Let a Special print directly onto the departing scene. Start
            // the handoff under cover, or after an interrupted entrance has
            // faded out. Silence can still finish either kind of crossing.
            if self.change == 0. && j.special.is_some_and(|c| c.amount < 1.) {
                return true;
            }
            // Once moving, always travel forwards. New sounds shape the
            // opening but cannot interrupt or restart an unfinished fold.
            // Let the smoothed energy set the pace. Individual drops can
            // steer the camera without racing the dissolve to its endpoint.
            // Give the contour and the travel sheet 6–7.5 seconds to
            // exchange places. The next cue still uses the song clock.
            self.change += dt / (7.5 - 1.5 * j.climate[1]);
            j.flight.move_forward(j.mix, unit(self.change));
            j.mix = unit(self.change);
            if self.change >= 1. {
                self.last = j.current;
                j.current = j.next;
                j.appearance[0] = j.appearance[1];
                j.first_shape[0] = j.first_shape[1];
                self.tour.visits[j.current as usize] += 1;
                self.count += 1;
                self.tour.used[j.current as usize] = self.count;
                self.last_crossing[j.bridge[0] as usize] = self.count;
                self.change = 0.;
                j.flight = Flight::default();
                j.mix = 0.;
            }
            return true;
        }

        false
    }

    pub fn step(
        &mut self,
        r: &Rhythm,
        spectrum: &[f32; 128],
        voice: &Voice,
        harmony: &Harmony,
        dt: f32,
        j: &mut Journey,
    ) {
        if !self.ready {
            self.ready = true;
            self.last = j.current;
            self.tour.visits[j.current as usize] = 1;
            j.pitch = 0.5;
        }
        // Squared, normalized spectral mass across the melodic register.
        // This is a pitch-colour cue, not a claim to identify the key.
        let mut weight = 0.001;
        let mut position = 0.0005;
        let mut tone = 0.;
        for (i, &b) in spectrum[32..96].iter().enumerate() {
            let a = b * b * b;
            let u = i as f32 / 63.;
            weight += a;
            position += u * a;
            tone += a * (i as f32 * 0.448).sin();
        }
        smooth(&mut j.pitch, position / weight, dt, 0.076);
        smooth(&mut j.warmth, 0.5 + 0.5 * tone / weight, dt, 0.36);
        let controls = [voice.bend, voice.register - 0.42, voice.opening, voice.pan];
        for (output, value) in j.poise.iter_mut().zip(controls) {
            smooth(output, voice.presence * value, dt, 0.083);
        }
        smooth(&mut self.singing, voice.presence, dt, 1.18);
        let (on, accent) = self.dancer.step(r, dt, j);
        smooth(
            &mut j.arousal,
            unit(0.48 * r.sub + 0.25 * r.air + 0.29 * r.body + 0.22 * r.pattern),
            dt,
            0.29,
        );
        smooth(
            &mut j.bow,
            unit(0.49 * r.sub + 0.33 * r.body + 0.25 * r.kick + 0.27 * r.turn),
            dt,
            0.12,
        );
        let beat = r.groove.boundary && r.lock > 0.54;
        if beat {
            self.beat = self.beat.wrapping_add(1);
        }
        let detected = self.memory.listen(r, voice, harmony, spectrum, dt, j);
        #[cfg(test)]
        {
            j.recalled = detected.map(|x| (x.scene, x.lag));
        }
        if let Some(heard) = detected {
            // A theme should have time to return in a fresh arrangement.
            self.reserve = Some(heard.scene);
            self.expiry = (heard.lag * 0.21).clamp(4.5, 6.5);
        }
        self.expiry = (self.expiry - dt).max(0.);
        if self.expiry == 0. {
            self.reserve = None;
        }
        j.descent.advance(r, dt);
        self.specials.step(r, dt, &mut j.special);
        // Even a sudden downbeat at maximum drive cannot open the next
        // crossing before this time. Offer the foreground that much music.
        let time = spectroscope::Timing {
            dt,
            remaining: (minimum_length(self.count == 0, 1.) - self.length) * SCENE_TIME_SCALE,
        };
        self.instruments
            .step(self.shuffle_seed, r, voice, harmony, time, j);
        if r.life < 0.035 {
            self.darkness += dt;
            self.major_pending = false;
            self.eligible = 0.;
            smooth(&mut j.unison, 0., dt, 0.73);
            self.fold(j, dt);
            for x in j.climate.iter_mut() {
                smooth(x, 0., dt, 0.46);
            }
            if self.darkness > 3. {
                self.mean = [0.; 6];
                self.lead = 0.;
                self.attacks = 0.;
                // Give the scene a full turn when playback resumes.
                self.length = 0.;
                self.reserve = None;
            }
            return;
        }
        self.darkness = 0.;
        let flow = dt * unit(r.life * 2.76);
        let values = [r.sub, r.air, r.pattern, r.width, r.body, r.turn];
        let novelty = self.memory.turn;
        for (y, x) in self.mean.iter_mut().zip(values) {
            smooth(y, x, flow, 1.63 - 0.81 * novelty);
        }
        smooth(&mut self.lead, voice.lead, flow, 1.29);
        let taps = r.percussion;
        smooth(
            &mut self.attacks,
            unit(1.82 * taps[0] + 1.14 * taps[1] + 0.62 * taps[2]),
            flow,
            0.611,
        );
        let mood = (1.26 * harmony.quality + 0.33 * harmony.release - 0.42 * harmony.tension
            + 0.19 * voice.inflection.direction * voice.presence
            + 0.17 * r.dynamics.swell)
            .clamp(-1., 1.);
        let vitality = unit(
            0.22 * r.dynamics.level
                + 0.27 * self.attacks
                + 0.32 * self.mean[0]
                + 0.38 * self.mean[1]
                + 0.21 * r.pattern
                + 0.17 * r.groove.syncopation
                + 0.21 * r.dynamics.drop
                + 0.23 * r.dynamics.swell,
        );
        smooth(&mut j.climate[0], mood, flow, 0.91);
        smooth(&mut j.climate[1], vitality, flow, 0.54);
        smooth(&mut j.climate[2], novelty, flow, 0.243);
        smooth(&mut j.climate[3], self.memory.echo, flow, 0.264);

        let mass = j.climate[1] + 0.13 * self.mean[0] + 0.071 * novelty - 0.33 * self.singing;
        let gather = unit((mass - 0.46) * 2.27);
        smooth(
            &mut j.unison,
            gather * gather * (3. - 2. * gather),
            flow,
            0.73,
        );

        // The underlying handoff can finish behind a Special. Give the
        // arriving scene its own full turn once it is back in view.
        if j.special.is_none() {
            self.length += flow / SCENE_TIME_SCALE;
        }
        if j.current != j.next {
            j.flight.steer(r, voice, harmony, j.climate[2], dt);
        }
        if self.fold(j, dt) || j.special.is_some() {
            return;
        }

        let intro = self.count == 0;
        let drive = j.climate[1];
        let pace = (r.bpm / 120. - 1.).clamp(-0.33, 0.42) * r.lock;
        let character = (self.count as f32 * 2.37 + j.warmth + 0.98 * j.climate[0]).sin();
        let minimum = minimum_length(intro, drive);
        let nominal = if intro {
            minimum
        } else {
            12.08 + 1.86 * character - 2.95 * drive - 1.6 * pace + 0.51 * self.singing
        };
        if self.length < minimum {
            return;
        }
        // A familiar theme can cue a passage or echo its silhouette, but
        // it must draw from the same remaining scenes as any other cue.
        let reprise = self.reserve.is_some_and(|id| {
            let i = id as usize;
            // A short loop shouldn't keep triggering early transitions.
            let minimum = if self.tour.visits[i] > 1 { 8 } else { 4 };
            self.count.saturating_sub(self.tour.used[i]) >= minimum
        });
        let impact = r.dynamics.drop > 0.23 || (r.kick > 0.5 && r.sub > self.mean[0] + 0.34);
        let new_part = j.climate[2] > 0.537 || (r.turn > 0.44 && r.turn > self.mean[5] + 0.12);
        let turning = (impact || new_part) && !intro;
        // Remember a turning point while waiting for a downbeat.
        self.major_pending |= turning;
        if self.length >= nominal || turning || reprise || self.eligible > 0. {
            self.eligible += flow;
        }
        if self.eligible == 0. {
            return;
        }
        // Prefer a real downbeat. When a group of beats is ambiguous
        // let a played accent, melodic entrance or release propose the cue.
        let g = r.groove;
        let marker = if g.certainty > 0.38 {
            g.index == 0
        } else {
            self.beat % 4 == 0
        };
        let accent = on || accent || voice.articulation > 0.49 || harmony.change > 0.46;
        let cadence = if r.lock > 0.52 {
            (beat && (marker || self.eligible > 1.73)) || (impact && on && self.eligible < 0.13)
        } else {
            accent || r.turn > 0.51 || voice.inflection.release > 0.44
        };
        if cadence || self.eligible > 2.44 {
            j.next = self.choose(r, j);
            let index = j.next as usize;
            j.appearance[1] = self.tour.visits[index];
            if j.appearance[1] == 0 {
                self.tour.shapes[index] = self.entrance(r, j);
            }
            j.first_shape[1] = self.tour.shapes[index];
            j.bridge = self.crossing(r, j, reprise);
            j.flight = Flight::launch(j, r, voice, harmony, self.major_pending || reprise);
            let appearances = self.count + 1 + self.instruments.appearances();
            j.special = self.specials.draw(self.shuffle_seed, appearances);
            // Occasionally extend a crossing into the next phrase. Leave
            // the signature shots and the conductor's scene clock alone.
            let due = self.next_descent.max(2);
            if j.special.is_none()
                && self.count >= due
                && j.flight.can_descend(self.count - due)
                && !j.descent.active()
            {
                j.descent = Descent::begin(j.bridge[1]);
                self.next_descent = self.count + 5 + j.bridge[0] as usize % 3;
            }
            self.major_pending = false;
            self.eligible = 0.;
            self.length = 0.;
            self.reserve = None;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn opening_seed(with_special: bool) -> u64 {
        (0..100_000)
            .find(|&seed| special::Player::default().draw(seed, 2).is_some() == with_special)
            .unwrap()
    }

    #[test]
    fn special_hands_off_between_full_visits_without_skipping_either_deck() {
        let mut c = Conductor {
            shuffle_seed: opening_seed(true),
            ..Default::default()
        };
        let mut j = Journey::default();
        let r = Rhythm {
            life: 1.,
            ..Default::default()
        };
        let mut full = 0;
        let mut second = None;
        for tick in 0..7200 {
            c.step(
                &r,
                &[0.; 128],
                &Voice::default(),
                &Harmony::default(),
                1. / 60.,
                &mut j,
            );
            if let Some(cue) = j.special {
                assert!(tick >= 13 * 60);
                assert!(!j.descent.active());
                assert_eq!(c.instruments.appearances(), 1);
                if cue.amount == 1. {
                    assert_eq!(j.instrument.design, spectroscope::Design::Tide);
                    full += 1;
                }
            } else if full > 0 {
                let (start, id) = *second.get_or_insert((tick, j.current));
                assert_ne!(id, 0);
                if tick - start < 24 * 60 {
                    assert_eq!(j.current, id);
                    assert_eq!(j.next, id);
                } else {
                    assert_eq!(c.instruments.appearances(), 2);
                    break;
                }
            }
        }
        assert!(second.is_some());
        assert!((19 * 60..23 * 60).contains(&full));
    }

    #[test]
    fn no_short_spectroscope_visits_before_a_change_of_scene() {
        for drive in [0., 1.] {
            let mut c = Conductor::default();
            let mut j = Journey::default();
            let mut r = Rhythm {
                life: 1.,
                sub: drive,
                air: drive,
                body: drive,
                turn: drive,
                pattern: drive,
                percussion: [drive; 3],
                ..Default::default()
            };
            r.dynamics.level = drive;
            r.dynamics.drop = drive;
            let mut held = 0;
            let mut last_end = 0;
            let mut turns = 0;
            for tick in 0..30_000 {
                c.step(
                    &r,
                    &[0.; 128],
                    &Voice::default(),
                    &Harmony::default(),
                    0.01,
                    &mut j,
                );
                let cue = j.instrument.visible(1., j.mix);
                if cue.amount == 1. {
                    assert!(turns == 0 || tick - last_end >= 750);
                    held += 1;
                } else if held > 0 {
                    let minimum = if turns == 0 { 1000 } else { 1200 };
                    assert!(held >= minimum, "Only {held} ticks before handoff {turns}");
                    held = 0;
                    last_end = tick;
                    turns += 1;
                }
            }
            assert!(turns >= 5);
        }
    }

    #[test]
    fn sustained_turning_points_leave_room_for_the_whole_scene() {
        for shuffle_seed in [opening_seed(false), opening_seed(true)] {
            let mut c = Conductor {
                shuffle_seed,
                ..Default::default()
            };
            let mut j = Journey::default();
            let mut r = Rhythm {
                life: 1.,
                turn: 1.,
                ..Default::default()
            };
            r.dynamics.drop = 1.;
            let mut launches = Vec::new();
            let mut arrivals = 0;
            let mut scene_clock = 0;
            let mut cue = 0;
            let mut crossing = 0;
            // Allow even three full 27.6-second Specials. Keep their holds
            // separate from the visiting time promised to regular scenes.
            for tick in 1..=17_000 {
                let (from, to, mix) = (j.current, j.next, j.mix);
                c.step(
                    &r,
                    &[0.; 128],
                    &Voice::default(),
                    &Harmony::default(),
                    0.01,
                    &mut j,
                );
                if j.special.is_none() || j.next != to {
                    scene_clock += 1;
                }
                if j.next != to {
                    assert_eq!(from, to);
                    launches.push(scene_clock);
                    cue = tick;
                }
                if mix == 0. && j.mix > 0. {
                    if let Some(special) = j.special {
                        assert_eq!(special.amount, 1.);
                        assert!((260..=261).contains(&(tick - cue)));
                    } else {
                        assert_eq!(tick - cue, 1);
                    }
                    crossing = tick - 1;
                }
                if j.current != from {
                    assert_eq!(j.current, to);
                    assert!((600..=751).contains(&(tick - crossing)));
                    arrivals += 1;
                }
                if scene_clock == 8200 {
                    break;
                }
            }
            assert_eq!(scene_clock, 8200);
            // A sustained drop holds the energy at 0.21. The first possible
            // cues are 14.54 seconds into the opening and 28.77 seconds apart.
            assert!((1453..=1455).contains(&launches[0]));
            assert!(launches
                .windows(2)
                .all(|t| (2876..=2878).contains(&(t[1] - t[0]))));
            assert_eq!(arrivals, 3);
        }
    }

    #[test]
    fn a_pause_finishes_the_fold_once_and_then_settles() {
        // A fixed seed can change which opening it gives as the catalog
        // grows. Exercise the exposed fold and the one behind a Special.
        for with_special in [false, true] {
            pause_during_first_fold(with_special);
        }
    }

    fn pause_during_first_fold(with_special: bool) {
        let mut c = Conductor {
            shuffle_seed: opening_seed(with_special),
            ..Default::default()
        };
        let mut j = Journey::default();
        let mut r = Rhythm {
            life: 1.,
            sub: 0.7,
            body: 0.53,
            ..Default::default()
        };
        let tick = |c: &mut Conductor, j: &mut Journey, r: &Rhythm| {
            c.step(
                r,
                &[0.; 128],
                &Voice::default(),
                &Harmony::default(),
                0.005,
                j,
            )
        };
        // A Special spends 2.6 seconds covering the outgoing scene
        // before the fold starts. Keep the original budget for the fold.
        let entrance = if with_special { 520 } else { 0 };
        for _ in 0..4000 + entrance {
            tick(&mut c, &mut j, &r);
            if j.mix > 0.17 {
                break;
            }
        }
        assert!(j.mix > 0.17 && j.current != j.next);
        assert_eq!(j.special.is_some(), with_special);
        let arrival = j.next;
        r = Rhythm::default();
        for _ in 0..1600 {
            tick(&mut c, &mut j, &r);
            assert_eq!(j.next, arrival);
        }
        assert_eq!(j.current, arrival);
        assert!(j.special.is_none());
        assert_eq!(j.mix, 0.);
        assert!(j.climate.iter().all(|k| k.abs() < 0.001));

        // A loud restart must not cut the newly arrived scene short.
        r.life = 1.;
        r.turn = 1.;
        r.dynamics.drop = 1.;
        for _ in 0..4800 {
            tick(&mut c, &mut j, &r);
            assert_eq!(j.next, arrival);
        }
        for _ in 0..1200 {
            tick(&mut c, &mut j, &r);
        }
        assert_ne!(j.next, arrival);
    }

    #[test]
    fn launches_on_real_sound_and_varies_with_content() {
        let mut choices = [0; 2];
        for variant in 0..2 {
            let mut c = Conductor::default();
            let mut j = Journey::default();
            let mut r = Rhythm::default();
            for _ in 0..4000 {
                c.step(
                    &r,
                    &[0.; 128],
                    &Voice::default(),
                    &Harmony::default(),
                    0.005,
                    &mut j,
                );
            }
            assert_eq!((j.current, j.next), (0, 0));
            r.life = 1.;
            if variant == 1 {
                r.sub = 0.97;
                r.kick = 0.74;
                r.pattern = 0.83;
                r.body = 0.39;
            }
            let mut previous = 0;
            let mut seen = [false; WORLDS];
            seen[0] = true;
            for i in 0..WORLDS * 14000 {
                c.step(
                    &r,
                    &[0.; 128],
                    &Voice::default(),
                    &Harmony::default(),
                    0.005,
                    &mut j,
                );
                if previous != j.current {
                    seen[j.current as usize] = true;
                    if choices[variant] == 0 {
                        choices[variant] = j.current;
                    }
                    assert!(i > 2300);
                    previous = j.current;
                    if seen.iter().all(|&v| v) {
                        break;
                    }
                }
                assert!((0.0..=1.).contains(&j.mix));
            }
            assert!(seen.into_iter().all(|v| v));
        }
        assert_ne!(choices[0], choices[1]);
    }
}
