//! Ricochet. The peg pattern repeats at each inlet. Integrate a bank
//! of throws once, then translate them across the board and reflect at
//! the side rails. Looking a throw up by audio age keeps playback stable
//! through a missed frame or a seek. Beads interact only with the board.
use crate::analysis::{Music, BANDS, ROWS};

const LANES: usize = 18;
const ROWS_OF_PINS: usize = 9;
const WIDTH: f32 = LANES as f32;
pub(super) const PINS: usize = (LANES + 1) * ROWS_OF_PINS;
const INTERVAL: usize = 8;
const GROUPS: usize = ROWS / INTERVAL;
pub(super) const BEADS: usize = LANES * GROUPS;
pub(super) type Board = [[f32; 4]; PINS + BEADS];

const ANGLES: usize = 32;
const SPEEDS: usize = 3;
const SAMPLES: usize = 3;
const CONTACT: f32 = 0.113 + 0.161;
const END: f32 = -5.431;
const TICK: f32 = 1. / (60 * SAMPLES) as f32;

struct Hit {
    age: f32,
    x: f32,
    row: usize,
    pressure: f32,
}

#[derive(Default)]
struct Throw {
    path: Vec<[f32; 2]>,
    hits: Vec<Hit>,
}

fn integrate(angle: usize, speed: usize) -> Throw {
    let mut arc = Throw::default();
    let launch = 2. * angle as f32 / (ANGLES - 1) as f32 - 1.;
    let (mut x, mut y) = (0.093 * launch, 5.267);
    let (mut vx, mut vy) = (2.73 * launch, -0.91 - 1.27 * speed as f32);
    const G: f32 = 37.;
    const E: f32 = 0.47;

    arc.path.push([x, y]);
    for tick in 1..=ROWS * SAMPLES {
        x += TICK * vx;
        y += TICK * (vy - 0.5 * TICK * G);
        vy -= TICK * G;

        // At most one contact circle can be reached in a substep.
        let row = (4. - y).round() as usize;
        let dy = y - (4. - row as f32);
        if row < ROWS_OF_PINS && dy.abs() < CONTACT {
            let shift = (row % 2) as f32 * 0.5;
            let peg = (x - shift).round() + shift;
            let dx = x - peg;
            let r2 = dx * dx + dy * dy;
            if r2 < CONTACT * CONTACT {
                let r = r2.sqrt().max(0.0001);
                let (nx, ny) = (dx / r, dy / r);
                x += nx * (CONTACT - r);
                y += ny * (CONTACT - r);
                let inward = -(vx * nx + vy * ny);
                if inward > 0. {
                    vx += (1. + E) * inward * nx;
                    vy += (1. + E) * inward * ny;
                    if inward > 0.137 {
                        arc.hits.push(Hit {
                            age: tick as f32 / SAMPLES as f32,
                            x: peg,
                            row,
                            pressure: (inward * 0.173).min(1.),
                        });
                    }
                }
            }
        }
        arc.path.push([x, y]);
        if y < END {
            break;
        }
    }
    arc
}

fn reflect(x: f32) -> f32 {
    let half = WIDTH / 2.;
    half - ((x + half).rem_euclid(2. * WIDTH) - WIDTH).abs()
}

pub(super) struct Bank(Vec<Throw>);

impl Bank {
    pub(super) fn new() -> Self {
        let throws = (0..ANGLES * SPEEDS)
            .map(|i| integrate(i % ANGLES, i / ANGLES))
            .collect();
        Self(throws)
    }

    pub(super) fn strike(&self, m: &Music) -> Board {
        const _: () = assert!(ROWS == GROUPS * INTERVAL);
        let mut display = [[0.; 4]; PINS + BEADS];
        for group in 0..GROUPS {
            let first = group * INTERVAL;
            let elapsed = (m.next + ROWS - first) % ROWS;
            if elapsed == 0 {
                continue;
            }
            for lane in 0..LANES {
                let last = first + elapsed.min(INTERVAL);
                let Some(note) = release(m, first, last, lane) else {
                    continue;
                };
                let age = (first + elapsed - note.row - 1) as f32 + m.fraction;
                let origin = lane as f32 + 0.5 - WIDTH * 0.5;
                let spread = ((group * 37 + note.band * 17) % 19) as f32 / 9. - 1.;
                let pan = (note.pan + spread * 0.31).clamp(-1., 1.);
                let angle = (0.5 * (1. + pan) * (ANGLES - 1) as f32).round() as usize;
                let speed = ((SPEEDS as f32 * note.gain) as usize).min(SPEEDS - 1);
                let arc = &self.0[angle + speed * ANGLES];
                let key = note.band as f32 / (BANDS - 1) as f32;
                let energy = note.gain.min(1.) * ((228. - age) / 16.).clamp(0., 1.);
                let tick = age * SAMPLES as f32;
                let j = tick as usize;
                if j + 1 < arc.path.len() {
                    let [x, y] = arc.path[j];
                    let [u, v] = arc.path[j + 1];
                    let x = reflect(origin + x + (u - x) * tick.fract());
                    let y = y + (v - y) * tick.fract();
                    let fade = ((y - END) * 2.7).clamp(0., 1.);
                    display[PINS + group * LANES + lane] = [x, y, key, energy * fade];
                }
                for hit in &arc.hits {
                    let life = 1. - (age - hit.age) / 19.;
                    if life > 1. {
                        break;
                    }
                    if life <= 0. {
                        continue;
                    }
                    let x = reflect(origin + hit.x);
                    let col = (x + 8.5 + 0.5 * (hit.row % 2) as f32).round() as usize;
                    // Let the glass compress against the peg over one
                    // integration tick. At the instant of contact the
                    // new strike still contributes zero light.
                    let contact = ((age - hit.age) * SAMPLES as f32).clamp(0., 1.);
                    let pulse = contact * life * life * energy * hit.pressure;
                    let pin = &mut display[(LANES + 1) * hit.row + col];
                    if pin[0] < pulse {
                        *pin = [pulse, key, 1. - life, note.pan];
                    }
                }
            }
        }
        display
    }
}

struct Note {
    row: usize,
    band: usize,
    gain: f32,
    pan: f32,
}

fn release(m: &Music, first: usize, last: usize, lane: usize) -> Option<Note> {
    let range = BANDS * lane / LANES..BANDS * (lane + 1) / LANES;
    // The first eligible row commits the throw. A later hit in this
    // interval cannot retarget a bead that is already in flight.
    for row in first..last {
        let sustain = row == first && (first / INTERVAL + lane) % 2 == 0;
        let mut choice = None;
        let mut best = 0.127;
        for band in range.clone() {
            let detail = m.retained[row][band];
            let attack = ((detail >> 16) & 255) as f32 / 255.;
            let level = m.history[row][band];
            let gain = attack + if sustain { level * 0.71 } else { 0. };
            if gain > best {
                best = gain;
                choice = Some(Note {
                    row,
                    band,
                    gain: gain + 0.27 * level,
                    pan: (detail & 255) as f32 / 127.5 - 1.,
                });
            }
        }
        if choice.is_some() {
            return choice;
        }
    }
    None
}

#[test]
fn launches_do_not_pass_through_brass() {
    let bank = Bank::new();
    let mut touches = 0;
    let mut exits = 0;
    for arc in &bank.0 {
        if arc.path.last().unwrap()[1] <= END {
            exits += 1;
        }
        for [x, y] in &arc.path {
            assert!(x.is_finite() && y.is_finite());
            for row in 0..ROWS_OF_PINS {
                let shift = (row % 2) as f32 * 0.5;
                let peg = (x - shift).round() + shift;
                assert!((x - peg).hypot(y - 4. + row as f32) >= CONTACT - 0.0001);
            }
        }
        for hit in &arc.hits {
            let frame = (hit.age * SAMPLES as f32).round() as usize;
            let [x, y] = arc.path[frame];
            let d = (x - hit.x).hypot(y - 4. + hit.row as f32);
            assert!((d - CONTACT).abs() < 0.0001 && hit.pressure > 0.);
            touches += 1;
        }
    }
    println!(
        "{touches} contacts. {exits} of {} throws reached the drain",
        bank.0.len()
    );
    assert!(touches > 3 * bank.0.len());
    assert!(exits > bank.0.len() * 9 / 10);
}

#[test]
fn an_onset_keeps_its_trajectory_across_the_end_of_the_ring() {
    let bank = Bank::new();
    let mut m = Music::default();
    let previous = ROWS - 3;
    m.retained[previous][63] = 255 | (193 << 16);
    let mut all = Vec::new();
    for time in 1..100 {
        m.next = (previous + time) % ROWS;
        let state = bank.strike(&m);
        assert_eq!(state, bank.strike(&m));
        if time == 2 {
            m.retained[previous + 1][63] = 255 << 16;
            assert_eq!(
                state,
                bank.strike(&m),
                "a later stroke redirected the earlier one"
            );
        }
        let pin = state[..PINS].iter().any(|p| p[0] > 0.);
        let ball = state[PINS..].iter().find(|p| p[3] > 0.).copied();
        if let Some([x, y, _, _]) = ball {
            assert!(x.abs() <= WIDTH * 0.5 && y >= END);
        }
        all.push((ball, pin));
    }
    assert!(all.iter().any(|(_, pin)| *pin));
    assert!(all[0].0.unwrap()[0] < all[5].0.unwrap()[0]);
    for pair in all.windows(2) {
        if let (Some([x, y, _, _]), Some([u, v, _, _])) = (pair[0].0, pair[1].0) {
            assert!((x - u).hypot(y - v) < 0.39);
        }
    }
    assert_eq!(bank.strike(&Music::default()), [[0.; 4]; PINS + BEADS]);
}

#[test]
fn a_second_throw_can_light_another_post_while_the_first_is_falling() {
    let bank = Bank::new();
    let mut m = Music::default();
    m.retained[0][28] = 3 | (211 << 16);
    m.next = 17;
    let first = bank.strike(&m);
    let earlier = first[PINS..].iter().position(|p| p[3] > 0.).unwrap() + PINS;
    m.retained[16][103] = 251 | (195 << 16);
    let second = bank.strike(&m);
    assert_eq!(first[earlier], second[earlier]);
    assert_eq!(second[PINS..].iter().filter(|p| p[3] > 0.).count(), 2);
    let mut both = false;
    for i in 18..71 {
        m.next = i;
        let b = bank.strike(&m);
        let left = b[..PINS].iter().any(|v| v[0] > 0. && v[1] < 0.5);
        let right = b[..PINS].iter().any(|v| v[0] > 0. && v[1] > 0.5);
        both |= left && right;
    }
    assert!(both);
}
