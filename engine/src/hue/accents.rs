//! One moving highlight, with soft crossfades or a single-lamp chase.
//! A performed attack starts an occasional pass. The live beat grid times
//! every handoff, including the first one after the room has gone dark.
use super::{mix, Channel, Lamp, Rgb, Score, Spatial};
use std::f32::consts::{PI, TAU};

const DARK_HOLD: f32 = 0.05;
const CHASE_LAPS: usize = 3;

#[derive(Clone, Copy, PartialEq)]
enum Path {
    Orbit,
    Depth,
    Chase,
    Across,
    Rise,
}

// Keep the screen projection with the lamp when reversing, repeating or
// handing off between routes. XY is screen position (+Y up), Z is ring
// radius, W elongates the light across the direction of a linear sweep.
#[derive(Default, Clone, Copy)]
struct Stop {
    channel: usize,
    focus: [f32; 4],
}

struct Route {
    path: Path,
    order: Vec<Stop>,
}

impl Route {
    fn new(path: Path, channels: &[Channel]) -> Option<Self> {
        let mut points = Vec::new();
        for (i, c) in channels.iter().enumerate() {
            let p = c.position;
            let (axis, across, height) = match path {
                Path::Orbit | Path::Chase => {
                    let radius = p.x.hypot(p.y);
                    if radius < 0.08 {
                        continue;
                    }
                    ((p.x.atan2(p.y) + 0.04).rem_euclid(TAU), radius, p.z)
                }
                Path::Depth => (-p.y, p.x, p.z),
                Path::Across => (p.x, -p.y, p.z),
                Path::Rise => (p.z, p.x, -p.y),
            };
            points.push((axis, across, height, i));
        }
        points.sort_by(|a, b| a.0.total_cmp(&b.0));
        let first = points.first()?.0;
        let last = points.last()?.0;
        if last - first < 0.08 {
            return None;
        }
        let ring = matches!(path, Path::Orbit | Path::Chase);
        if ring {
            // A row of lights across the TV isn't a ring around the listener.
            if points.len() < 3
                || first + TAU - last > PI + 0.05
                || points
                    .windows(2)
                    .any(|pair| pair[1].0 - pair[0].0 > PI + 0.05)
            {
                return None;
            }
        }
        // Snake through each row instead of lighting a whole row together.
        // Co-located channels still get independent turns in a stable order.
        let mut start = 0;
        let mut reverse = false;
        while start < points.len() {
            let mut end = start + 1;
            while end < points.len() && points[end].0 - points[start].0 < 0.08 {
                end += 1;
            }
            let row = &mut points[start..end];
            row.sort_by(|a, b| {
                a.1.total_cmp(&b.1)
                    .then(a.2.total_cmp(&b.2))
                    .then(channels[a.3].channel_id.cmp(&channels[b.3].channel_id))
            });
            if reverse {
                row.reverse();
            }
            if row.len() > 1 {
                reverse = !reverse;
            }
            start = end;
        }
        let mut order: Vec<_> = points
            .into_iter()
            .map(|(axis, radius, _, channel)| {
                let p = channels[channel].position;
                let u = (axis - first) / (last - first);
                let focus = match path {
                    Path::Orbit | Path::Chase => [0.84 * p.x / radius, 0.84 * p.y / radius, 0., 0.],
                    Path::Depth => [0., 0., 0.09 + 0.77 * u, 0.],
                    Path::Across => [1.68 * u - 0.84, 0., 0., -1.],
                    Path::Rise => [0., 1.68 * u - 0.84, 0., 1.],
                };
                Stop { channel, focus }
            })
            .collect();
        // Close only the last lap. Repeating an already closed loop would
        // leave the starting light on twice as long at every lap boundary.
        if path == Path::Chase {
            order = order.repeat(CHASE_LAPS);
        }
        if ring {
            order.push(order[0]);
        }
        Some(Self { path, order })
    }
}

// Each gradient traverses saturated colors in order, with one primary channel
// at full strength. The brightness cap applies equally to every palette.
fn tint(sequence: usize, t: f32) -> Rgb {
    if sequence % 2 == 0 {
        return [1.; 3];
    }
    let stops: &[Rgb] = match (sequence / 2) % 3 {
        0 => &[
            [1., 0.04, 0.08],
            [1., 0.75, 0.02],
            [0.1, 1., 0.1],
            [0.02, 0.9, 1.],
            [0.15, 0.08, 1.],
            [1., 0.03, 0.72],
        ],
        1 => &[
            [1., 0.58, 0.04],
            [1., 0.06, 0.03],
            [1., 0.03, 0.55],
            [0.32, 0.07, 1.],
        ],
        _ => &[
            [0.12, 1., 0.38],
            [0.02, 0.9, 1.],
            [0.03, 0.19, 1.],
            [0.70, 0.06, 1.],
        ],
    };
    let pos = t * (stops.len() - 1) as f32;
    let i = (pos as usize).min(stops.len() - 2);
    let rgb: Rgb = std::array::from_fn(|k| mix(stops[i][k], stops[i + 1][k], pos - i as f32));
    let peak = rgb.into_iter().fold(0., f32::max);
    rgb.map(|v| v / peak)
}

#[derive(Default)]
pub(super) struct Frame {
    spots: [(Stop, Rgb); 2],
    restore: f32,
    pub(super) solo: bool,
}
impl Frame {
    // Read the actual clipped lamp colors. A blackout or a fully restored
    // ambient frame must never leave a highlight on the screen.
    pub(super) fn light(&self, lamps: &[Lamp]) -> crate::gpu::RoomLight {
        let mut light = crate::gpu::RoomLight::default();
        let mut total = 0.;
        for (stop, target) in self.spots {
            let power = target.into_iter().fold(0., f32::max);
            if power == 0. {
                continue;
            }
            let rgb = lamps[stop.channel].rgb;
            let peak = rgb.into_iter().fold(0., f32::max);
            if peak < 0.5 / 65535. {
                continue;
            }
            let weight = power.min(peak);
            for (v, c) in light.color.iter_mut().zip(rgb) {
                *v += c * (weight / peak);
            }
            for (v, x) in light.focus.iter_mut().zip(stop.focus) {
                *v += x * weight;
            }
            total += weight;
        }
        if total > 0. {
            light.focus = light.focus.map(|x| x / total);
            light.color = light.color.map(|c| c / total);
            light.color[3] = (total * (1. - self.restore)).sqrt();
        }
        light
    }

    pub(super) fn sample(&self, channel: usize, ambient: Rgb) -> Rgb {
        let mut rgb = [0.; 3];
        for (index, color) in self.spots {
            if index.channel == channel {
                for (v, c) in rgb.iter_mut().zip(color) {
                    *v += c;
                }
            }
        }
        std::array::from_fn(|i| mix(rgb[i], ambient[i], self.restore))
    }
}

// Keep a continuous beat count. Use the analyzer's current tempo and phase,
// gently correcting drift without skipping a lamp or running backwards.
#[derive(Default)]
struct Clock {
    beats: f32,
    period: f32,
    strength: f32,
}
impl Clock {
    fn advance(&mut self, score: &Score, dt: f32) {
        let marks = &score.journey.movement.marks;
        let age = marks[0][0];
        let kick = age < 0.065 && marks[1][0] > 0.55;
        let strength = score.level.max(score.bass).clamp(0., 1.);
        if self.period == 0. {
            self.period = score.beat;
            self.strength = strength;
            self.beats = score
                .phase
                .unwrap_or(if kick { age / self.period } else { 0. });
            return;
        }
        if score.phase.is_some() {
            self.period = score.beat;
        } else if kick {
            // A repeated kick can establish the pace before tempo lock.
            let gap = marks[0][1] - age;
            let previous = marks[0][2] - marks[0][1];
            if (0.30..=1.).contains(&gap) && (previous - gap).abs() < 0.06 {
                self.period = gap;
            }
        }
        let step = dt / self.period;
        // Follow the phrase so the bass envelope can't pull a crest off beat.
        self.strength += (strength - self.strength) * (1. - (-2. * step).exp());
        self.beats += step;
        let phase = score.phase.or_else(|| kick.then_some(age / self.period));
        if let Some(phase) = phase {
            let error = (phase - self.beats + 0.5).rem_euclid(1.) - 0.5;
            self.beats += (error * (1. - (-dt * 12.).exp())).clamp(-0.22 * step, 0.22 * step);
        }
    }
}

struct Pass {
    route: usize,
    reverse: bool,
    sequence: usize,
    steps: usize,
    stride: f32,
    // None until a completely black frame has gone to the bridge.
    start: Option<f32>,
    pickup: f32,
    previous: Option<(Stop, Rgb)>,
}

impl Pass {
    fn spot(&self, route: &Route, index: usize) -> (Stop, Rgb) {
        let progress = index as f32 / self.steps as f32;
        let u = if self.reverse {
            1. - progress
        } else {
            progress
        };
        let i = (u * (route.order.len() - 1) as f32).round() as usize;
        (route.order[i], tint(self.sequence, progress))
    }

    fn frame(&self, route: &Route, beats: f32, power: f32, pulse: f32) -> Frame {
        let last = self.steps as f32;
        let position = beats / self.stride;
        if route.path == Path::Chase && (0.0..last).contains(&position) {
            // Hand off in a single packet. A small lift on the musical pulse
            // keeps the whole room from flashing on every fast lamp change.
            let (channel, color) = self.spot(route, position.round() as usize);
            let phase = beats / pulse;
            let lift = 1. - 0.8 * (phase - phase.round()).abs().min(0.22);
            let mut frame = Frame {
                solo: true,
                ..Frame::default()
            };
            frame.spots[0] = (channel, color.map(|v| v * power * lift));
            return frame;
        }
        let (from, to, t) = if position < 0. {
            (
                self.previous.unwrap_or_default(),
                self.spot(route, 0),
                (1. + beats / self.pickup).clamp(0., 1.),
            )
        } else {
            let i = (position as usize).min(self.steps - 1);
            (
                self.spot(route, i),
                self.spot(route, i + 1),
                (position - i as f32).min(1.),
            )
        };
        // A slight dip halfway through the handoff puts the brightest point
        // on the beat. At most two channels contribute before restoration.
        let lit = |(id, color): (Stop, Rgb), amount: f32| {
            let weight = amount * (0.6 + 0.4 * amount);
            (id, color.map(|c| c * weight * power))
        };
        let tail = ((position - last) * self.stride).clamp(0., 1.);
        Frame {
            spots: [lit(from, 1. - t), lit(to, t)],
            restore: tail * tail * (3. - 2. * tail),
            solo: false,
        }
    }
}

pub(super) struct Accents {
    routes: Vec<Route>,
    stride: f32,
    positioned: bool,
    continuous: bool,
    pass: Option<Pass>,
    clock: Clock,
    sequence: usize,
    since_launch: f32,
    previous_peak: bool,
    previous_hit: bool,
}

impl Accents {
    pub(super) fn phase(&self) -> f32 {
        self.clock.beats.fract()
    }

    pub(super) fn new(channels: &[Channel]) -> Self {
        let mut routes: Vec<_> = [
            Path::Orbit,
            Path::Depth,
            Path::Chase,
            Path::Across,
            Path::Rise,
        ]
        .into_iter()
        .filter_map(|path| Route::new(path, channels))
        .collect();
        let positioned = !routes.is_empty();
        if !positioned && !channels.is_empty() {
            // Always still has a musical pulse on a single lamp or a strip
            // without individual position metadata.
            let mut order: Vec<_> = (0..channels.len()).collect();
            order.sort_by_key(|&i| channels[i].channel_id);
            routes.push(Route {
                path: Path::Across,
                order: order
                    .into_iter()
                    .enumerate()
                    .map(|(i, channel)| {
                        let focus = if channels.len() == 1 {
                            [0., 0., 0.44, 0.]
                        } else {
                            [
                                1.68 * i as f32 / (channels.len() - 1) as f32 - 0.84,
                                0.,
                                0.,
                                -1.,
                            ]
                        };
                        Stop { channel, focus }
                    })
                    .collect(),
            });
        }
        // Pick one subdivision for the room. This keeps the pulse and the
        // available fade time steady as an orbit gives way to a shorter line.
        let stride = if routes
            .iter()
            .any(|r| r.path != Path::Chase && r.order.len() > 7)
        {
            0.5
        } else {
            1.
        };
        Self {
            routes,
            stride,
            positioned,
            continuous: false,
            pass: None,
            clock: Clock::default(),
            sequence: 0,
            since_launch: 0.,
            previous_peak: false,
            previous_hit: false,
        }
    }

    fn begin(&mut self, score: &Score, continuation: Option<(f32, (Stop, Rgb))>, always: bool) {
        let sequence = self.sequence;
        self.sequence = sequence.wrapping_add(1);
        let index = sequence % self.routes.len();
        let route = &self.routes[index];
        let reverse = match route.path {
            Path::Across if score.pan.abs() > 0.12 => score.pan > 0.,
            Path::Across | Path::Orbit | Path::Chase => (sequence / self.routes.len()) % 2 == 1,
            _ => false,
        };
        // Keep subdivisions musical even in a long strip. Short occasional
        // passes span the room, while Always can visit every single segment.
        let steps = (route.order.len() - 1).max(1);
        let (steps, stride) = if route.path == Path::Chase {
            // Aim for five 40 Hz frames per lamp, allowing at least four
            // at the starting tempo. Each lap returns on the same beat phase.
            let count = (steps / CHASE_LAPS) as f32;
            let period = if self.clock.period > 0. {
                self.clock.period
            } else {
                score.beat
            };
            let min_beats = (count * 0.10 / period).ceil();
            let lap_beats = (count * 0.125 / period).round().max(min_beats);
            (steps, lap_beats / count)
        } else {
            (if always { steps } else { steps.min(12) }, self.stride)
        };
        let mut pass = Pass {
            route: index,
            reverse,
            sequence,
            steps,
            stride,
            start: None,
            pickup: self.stride,
            previous: None,
        };
        if let Some((end, last)) = continuation {
            // Carry the final lamp directly into the next movement. Never
            // restore the ambient field or black out between Always passes.
            let whole = end.floor();
            self.clock.beats -= whole;
            pass.start = Some(end - whole + self.stride);
            pass.previous = Some(last);
            if pass.spot(route, 0).0.channel == last.0.channel
                && !matches!(route.path, Path::Orbit | Path::Chase)
            {
                pass.reverse = !pass.reverse;
            }
        }
        self.since_launch = 0.;
        self.pass = Some(pass);
    }

    pub(super) fn advance(
        &mut self,
        score: &Score,
        mode: Spatial,
        dt: f32,
        lamps: &[Lamp],
        brightness: f32,
        speed: f32,
    ) -> Option<Frame> {
        self.since_launch += dt;
        let always = mode == Spatial::Always;
        if self.continuous != always {
            self.pass = None;
            self.continuous = always;
        }
        let (bass_gap, peak_gap) = match mode {
            Spatial::Low => (32., 18.),
            Spatial::Medium => (16., 9.),
            Spatial::High => (8., 5.),
            Spatial::Off | Spatial::Always => (0., 0.),
        };
        let marks = &score.journey.movement.marks;
        let peak = score.drop > 0.45 || (score.swell > 0.52 && score.level > 0.8);
        let hit =
            marks[0][0] < 0.065 && marks[1][0] >= 0.87 && score.bass > 0.58 && score.energy > 0.42;
        let first = self.sequence == 0;
        let launch = (peak && !self.previous_peak && (first || self.since_launch >= peak_gap))
            || (hit
                && !self.previous_hit
                && self.since_launch >= if first { 2. } else { bass_gap });
        self.previous_peak = peak;
        self.previous_hit = hit;

        if mode == Spatial::Off
            || !score.audible
            || (!always && !self.positioned)
            || self.routes.is_empty()
        {
            self.pass = None;
            return always.then(Frame::default);
        }
        if self.pass.is_none() {
            if !always && !launch {
                return None;
            }
            self.clock = Clock::default();
            self.begin(score, None, always);
        }
        self.clock.advance(score, dt);
        let pass = self.pass.as_mut()?;
        if pass.start.is_none() {
            if lamps.iter().any(|lamp| lamp.rgb != [0.; 3]) {
                return Some(Frame::default());
            }
            // Account for both the blackout and the available attack speed
            // before committing the first crest to a whole beat.
            let ready = self.clock.beats + DARK_HOLD / self.clock.period;
            let rise = (0.9 * brightness / speed).max(0.14);
            let start = (ready + rise / self.clock.period).ceil();
            pass.start = Some(start);
            pass.pickup = start - ready;
        }
        let end = pass.start? + pass.steps as f32 * pass.stride;
        if always && self.clock.beats >= end {
            let last = pass.spot(&self.routes[pass.route], pass.steps);
            self.begin(score, Some((end, last)), true);
        } else if self.clock.beats >= end + 1. {
            self.pass = None;
            return None;
        }
        let pass = self.pass.as_ref()?;
        // Even a quick chase uses the room's regular crossfade on entry and exit.
        let power = brightness.min(speed * self.clock.period * self.stride * 0.96);
        let dynamics = if always {
            0.50 + 0.50 * self.clock.strength
        } else {
            1.
        };
        Some(pass.frame(
            &self.routes[pass.route],
            self.clock.beats - pass.start?,
            power * dynamics,
            self.stride,
        ))
    }
}
