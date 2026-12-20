//! Spatial light field sampled at the bridge cadence, in audio time.
#[path = "accents.rs"]
mod accents;
#[cfg(test)]
#[path = "tests.rs"]
mod tests;
use crate::{color, Music, Shared};
use serde::{Deserialize, Serialize};

#[derive(Clone, Copy, Debug, PartialEq, Default, Serialize, Deserialize)]
pub(super) enum Level {
    Low,
    #[default]
    Medium,
    High,
}
impl Level {
    pub fn name(self) -> &'static str {
        match self {
            Self::Low => "Low",
            Self::Medium => "Medium",
            Self::High => "High",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Default, Serialize, Deserialize)]
pub(super) enum Spatial {
    Off,
    #[default]
    Low,
    Medium,
    High,
    Always,
}

#[derive(Clone, Copy, Debug, PartialEq, Default, Serialize, Deserialize)]
#[serde(default)]
pub(super) struct Settings {
    pub level: Level,
    pub cap_brightness: bool,
    pub spatial: Spatial,
}

#[derive(Clone, Copy, Default, Deserialize)]
pub(super) struct Position {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

#[derive(Clone, Copy, Deserialize)]
pub(super) struct Channel {
    pub channel_id: u8,
    #[serde(default)]
    pub position: Position,
}

pub(super) struct Score {
    pub audible: bool,
    pigment: color::Pigments,
    journey: crate::choreography::Journey,
    bass: f32,
    energy: f32,
    pan: f32,
    lead: f32,
    lead_x: f32,
    swell: f32,
    drop: f32,
    level: f32,
    beat: f32,
    phase: Option<f32>,
    tint: [f32; 2],
}

impl Score {
    pub(super) fn latest(input: &Shared) -> Self {
        let music = input.music.lock().unwrap();
        Self::from_music(&music)
    }

    fn from_music(m: &Music) -> Self {
        let locked = m.rhythm.lock >= 0.3 && m.rhythm.bpm > 0.;
        Self {
            audible: m.meter.left.max(m.meter.right) > 0.0001,
            pigment: color::palette(m, true),
            journey: m.journey,
            bass: m.rhythm.sub.max(m.meter.bass),
            energy: m.meter.energy,
            pan: m.rhythm.pan,
            lead: m.voice.lead,
            lead_x: m.voice.pan,
            swell: m.rhythm.dynamics.swell,
            drop: m.rhythm.dynamics.drop,
            level: m.rhythm.dynamics.level,
            beat: if locked {
                60. / m.rhythm.bpm.clamp(60., 200.)
            } else {
                0.5
            },
            phase: locked.then_some(m.rhythm.phase),
            tint: m.harmony.tint,
        }
    }
}

type Rgb = [f32; 3];

struct Lamp {
    id: u8,
    position: Position,
    distance: f32,
    rgb: Rgb,
}

// Offline replay uses a synthetic eight-light room and the production
// packet generator. No bridge, network or saved settings.
#[cfg(test)]
pub(crate) fn preview() -> impl FnMut(&Music) -> crate::gpu::RoomLight {
    let channels = [0, 1, 2, 3, 4, 5, 6, 7].map(|id| {
        let angle = std::f32::consts::TAU * id as f32 / 8.;
        Channel {
            channel_id: id,
            position: Position {
                x: angle.sin(),
                y: angle.cos(),
                z: id as f32 / 7.,
            },
        }
    });
    let mut room = Room::new(
        "00000000-0000-0000-0000-000000000000",
        &channels,
        Level::High,
    );
    let settings = Settings {
        level: Level::High,
        spatial: Spatial::Always,
        cap_brightness: false,
    };
    move |music| {
        room.next(&Score::from_music(music), settings, 0.025);
        room.cue
    }
}

pub(super) struct Room {
    pub(super) cue: crate::gpu::RoomLight,
    lamps: Vec<Lamp>,
    accents: accents::Accents,
    intensity: f32,
    frame: Vec<u8>,
    silence: f32,
}

fn mix(a: f32, b: f32, t: f32) -> f32 {
    a + (b - a) * t
}

// Only the wake lags. Keep the head on the exact lamp in this packet.
// Two time-based followers retain the direction through corners and jumps
// without storing video frames or touching the audio path.
fn with_trail(
    mut light: crate::gpu::RoomLight,
    previous: crate::gpu::RoomLight,
    elapsed: f32,
    phase: f32,
) -> crate::gpu::RoomLight {
    if light.color[3] <= 0. {
        return Default::default();
    }
    if previous.color[3] <= 0. || elapsed >= 0.125 {
        light.trail = [light.focus; 2];
        light.echo = light.color;
    } else {
        let follow = |a: [f32; 4], b: [f32; 4], seconds: f32| {
            let t = 1. - (-elapsed / seconds).exp();
            std::array::from_fn(|i| mix(a[i], b[i], t))
        };
        light.trail[0] = follow(previous.trail[0], light.focus, 0.075);
        light.trail[1] = follow(previous.trail[1], light.trail[0], 0.135);
        light.echo = follow(previous.echo, light.color, 0.155);
    }
    light.echo[3] = phase;
    light
}

impl Room {
    pub fn new(id: &str, channels: &[Channel], level: Level) -> Self {
        // Hue's +Y faces the screen. Measure from front center, then scale to
        // this particular layout so a pair of lamps can still carry a wave.
        let distance = |p: Position| p.x.hypot(1. - p.y);
        let mut lo = f32::INFINITY;
        let mut hi = 0_f32;
        for c in channels {
            let d = distance(c.position);
            lo = lo.min(d);
            hi = hi.max(d);
        }
        let lamps = channels
            .iter()
            .map(|c| Lamp {
                id: c.channel_id,
                position: c.position,
                distance: (distance(c.position) - lo) / (hi - lo).max(0.35),
                rgb: [0.; 3],
            })
            .collect();
        // HueStream v2, RGB, ASCII area UUID, then channel + 3 big-endian u16s.
        let mut frame = Vec::with_capacity(52 + channels.len() * 7);
        frame.extend_from_slice(b"HueStream");
        frame.extend_from_slice(&[2, 0, 0, 0, 0, 0, 0]);
        frame.extend_from_slice(id.as_bytes());
        Self {
            lamps,
            cue: Default::default(),
            accents: accents::Accents::new(channels),
            frame,
            silence: 0.,
            intensity: level as u8 as f32,
        }
    }

    pub fn finished(&self) -> bool {
        self.silence >= 30.
    }

    pub fn next(&mut self, score: &Score, settings: Settings, dt: f32) -> &[u8] {
        self.silence = if score.audible { 0. } else { self.silence + dt };
        let elapsed = dt;
        let dt = dt.min(0.05);
        self.intensity += (settings.level as u8 as f32 - self.intensity).clamp(-dt * 1.6, dt * 1.6);
        let profile = |a, b, c| {
            if self.intensity < 1. {
                mix(a, b, self.intensity)
            } else {
                mix(b, c, self.intensity - 1.)
            }
        };
        let ceiling = profile(0.35, 0.70, 1.);
        // Round down so even the brightest packet stays at or below 25%.
        let limit = if settings.cap_brightness {
            ceiling.min(16383. / 65535.)
        } else {
            ceiling
        };
        let strength = profile(0.21, 0.72, 1.);
        let travel = profile(0.55, 0.32, 0.22);
        let attack = profile(0.42, 0.095, 0.048);
        let release = profile(0.85, 0.34, 0.22);
        let speed = profile(0.26, 1.65, 3.);
        let slew = speed * dt;
        let live = (1. - self.silence / 2.5).clamp(0., 1.);
        let accent = self.accents.advance(
            score,
            settings.spatial,
            elapsed,
            &self.lamps,
            profile(0.27, 0.94, 1.) * limit,
            speed,
        );
        // A chase transfers its brightness in one frame. Smooth the overall
        // peak when lifting the cap without leaving any previous lamp lit.
        let solo = accent.as_ref().is_some_and(|frame| frame.solo);
        let limit = if solo {
            let peak = self
                .lamps
                .iter()
                .flat_map(|lamp| lamp.rgb)
                .fold(0., f32::max);
            limit.min(peak + slew)
        } else {
            limit
        };
        let j = &score.journey;
        let m = &j.movement;
        self.frame.truncate(52);
        self.frame[11] = self.frame[11].wrapping_add(1);
        for (channel, lamp) in self.lamps.iter_mut().enumerate() {
            let Position { x, y: _, z } = lamp.position;
            let d = lamp.distance;
            // Four performed strikes per register survive between bridge frames.
            // A kick travels outward, a snare sweeps across the stereo field,
            // and only the nearest upper lights catch the small treble glints.
            let wave = |lane: usize, delay: f32, width: f32| -> f32 {
                let mut peak = 0_f32;
                for i in 0..4 {
                    let age = m.marks[2 * lane][i] - delay;
                    if age < 0. {
                        continue;
                    }
                    let weight = m.marks[2 * lane + 1][i];
                    let side = (x - m.side[lane][i]).abs();
                    let focus = match lane {
                        0 => 1. - 0.18 * side,
                        1 => 1. - 0.43 * side,
                        _ => (1. - side).max(0.) * (0.66 + 0.34 * z),
                    };
                    peak = peak.max(weight * focus * (-age / width).exp());
                }
                peak.min(1.)
            };
            let kick = wave(0, d * travel, 0.145);
            let snap = wave(1, 0.055 * (1. + x), 0.105);
            let air = wave(2, 0.04 * (1. - z), 0.085);
            let focus = (1. - d * 0.72) * (1. - (x - score.lead_x).abs() * 0.5);
            let lead = score.lead * focus;
            let swell = score.swell * (1. - d);
            let drop = m.tone[2] * (0.4 + 0.6 * kick);
            let roll = 0.5 + 0.5 * (m.pose[0] * 1.7 + 2.7 * d + 1.8 * x + score.tint[0]).sin();
            let bass = score.bass * (0.45 + 0.55 * roll);
            let pulse =
                0.54 * kick + 0.21 * snap + 0.13 * air * strength + 0.34 * drop + 0.19 * swell;
            let base =
                0.16 + 0.23 * score.energy + 0.16 * bass + 0.17 * lead + 0.08 * x * score.pan;
            let brightness = ceiling * mix(0.105, (base + strength * pulse).clamp(0.09, 1.), live);

            // Returning worlds share the same palette. Crossfade neighbors on
            // the RGB color wheel with complementary accents on struck lamps.
            let phase = j.current as f32 * 0.618 + j.climate[0] * 0.24 + score.tint[1] * 0.12;
            let hue = (phase
                + live
                    * (0.145 * x
                        + 0.09 * d
                        + 0.06 * z
                        + strength * (0.09 * roll + 0.34 * kick + 0.15 * snap - 0.09 * lead)))
                .rem_euclid(1.)
                * 6.;
            let wheel = [0, 5, 1, 3, 2, 4, 0];
            let index = hue.floor() as usize % 6;
            let a = score.pigment[wheel[index]];
            let b = score.pigment[wheel[index + 1]];
            let rgb: Rgb = std::array::from_fn(|i| mix(a[i], b[i], hue.fract()).max(0.));
            let max = rgb[0].max(rgb[1]).max(rgb[2]).max(0.01);
            let ambient = rgb.map(|color| {
                brightness.min(limit) * mix(color / max, 1., 0.035 + 0.1 * air * strength)
            });
            let target = accent
                .as_ref()
                .map_or(ambient, |frame| frame.sample(channel, ambient));

            // Preserve hue and quieter passages. Scale a bright previous frame
            // immediately on toggling the cap, then ease back up on release.
            let previous = lamp.rgb.into_iter().fold(0., f32::max);
            if settings.cap_brightness && previous > limit {
                lamp.rgb = lamp.rgb.map(|v| v * limit / previous);
            }
            self.frame.push(lamp.id);
            for (value, goal) in lamp.rgb.iter_mut().zip(target) {
                // Spatial fades have their own envelope. An exponential tail
                // would leave the previous lamps glowing behind the highlight.
                let mut delta = goal - *value;
                if accent.is_none() {
                    let tau = if delta > 0. { attack } else { release };
                    delta *= 1. - (-dt / tau).exp();
                }
                *value = if solo {
                    goal
                } else {
                    *value + delta.clamp(-slew, slew)
                }
                .min(limit);
                self.frame
                    .extend_from_slice(&((*value * 65535.).round() as u16).to_be_bytes());
            }
        }
        let head = accent
            .map(|frame| frame.light(&self.lamps))
            .unwrap_or_default();
        self.cue = with_trail(head, self.cue, elapsed, self.accents.phase());
        &self.frame
    }
}
