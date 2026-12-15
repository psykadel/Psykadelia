//! Glasshouse. A wordless test performance with changing metre, timbre
//! and tempo. The same two themes return with altered orchestration.
//! Synthesis is confined to the test executable. The engine hears only PCM.
use super::{glass, hz, kick, ramp, random, sound, space, RATE};
use std::f32::consts::TAU;

pub const SECONDS: usize = 136;
type Track = [[f32; 2]];
const THREE: usize = 32_000;
const FOUR: usize = 24_000;
const FIVE: usize = 28_800;

// G minor, Bb, Eb major, D suspended.
const SONG: [[i32; 6]; 8] = [
    [31, 50, 55, 58, 65, 69],
    [34, 50, 57, 60, 65, 67],
    [39, 51, 55, 58, 62, 65],
    [36, 51, 55, 58, 62, 67],
    [31, 50, 55, 58, 65, 69],
    [29, 48, 53, 57, 60, 65],
    [39, 55, 58, 62, 65, 69],
    [38, 50, 57, 60, 62, 67],
];
const REFRAIN: [[i32; 6]; 8] = [
    [31, 55, 58, 62, 65, 74],
    [39, 55, 58, 62, 65, 70],
    [34, 53, 58, 62, 69, 72],
    [29, 53, 57, 60, 65, 72],
    [31, 50, 55, 58, 65, 69],
    [39, 51, 55, 58, 62, 65],
    [36, 48, 51, 58, 62, 67],
    [38, 50, 54, 57, 60, 69],
];

// A short, damped fractional-delay string, excited at different points.
// Mix in a pair of body modes for the hollow wooden attack.
fn pluck(buf: &mut Track, at: usize, note: i32, pan: f32, volume: f32, soft: f32) {
    let f = hz(note);
    let len = RATE as f32 / f - 0.5;
    let size = len.floor() as usize;
    let frac = len - size as f32;
    let mut line = vec![0.; size + 1];
    let mut prev = 0.;
    let mut head = 0;
    let mut seed = 0.;
    let rate = RATE as f32;
    let count = RATE * 2;
    for (i, v) in buf[at..].iter_mut().take(count).enumerate() {
        let t = i as f32 / rate;
        let slot = (head + 1) % line.len();
        let y = line[head] * frac + line[slot] * (1. - frac);
        let u = i as f32 / size as f32;
        let impulse = if i < size {
            let bow = (TAU * u).sin() + 0.49 * (2. * TAU * u).sin();
            seed = 0.61 * seed + 0.39 * random(at + i);
            0.81 * bow + seed * (0.84 - soft * 0.51)
        } else {
            0.
        };
        line[head] = 0.4991 * (prev + y) + impulse;
        prev = y;
        head = slot;
        let body =
            0.17 * ((TAU * 286. * t).sin() + 0.73 * (TAU * 512. * t).sin()) * (-41. * t).exp();
        let value =
            (y + body) * volume * ramp(0., 0.002, t) * (-t * (2.3 + soft)).exp() * ramp(2., 1.7, t);
        v[0] += value * (1. - pan).sqrt();
        v[1] += value * (1. + pan).sqrt();
    }
}
fn strings(buf: &mut Track, at: usize, notes: &[i32], level: f32, life: f32) {
    for (i, &note) in notes.iter().enumerate() {
        let pos = i as f32 / notes.len() as f32;
        let phi = random(i + at) * TAU;
        let pitch = hz(note);
        let pan = 0.56 * random(i + at + 3);
        let t0 = at + (0.062 * RATE as f32 * pos) as usize;
        sound(buf, t0, life, pan, |t, _| {
            let a = ramp(0., 0.38 + pos * 0.17, t) * ramp(life, life * 0.57, t);
            let p = TAU * t * pitch + 0.17 * (t * TAU * 4.7 + phi).sin();
            let low = (p + 0.39 * (p * 1.0021 + phi).sin()).sin();
            let motion = 0.57 + 0.42 * (t * 1.73 + phi).cos();
            let upper = (2.0013 * p + phi).sin() + 0.36 * (3.002 * p - phi).sin();
            a * level * (low + 0.31 * motion * upper + 0.46 * (p * 0.997 - phi).sin())
        });
    }
}
fn chime(buf: &mut Track, at: usize, note: i32, level: f32, pan: f32) {
    let pitch = hz(note);
    sound(buf, at, 2.67, pan, |t, i| {
        let p = TAU * pitch * t;
        let bell = (p + 0.47 * (-31. * t).exp() * (3. * p).sin()).sin();
        let fifth = 0.35 * (3.002 * p).sin() + 0.17 * (4.081 * p).sin();
        let pinch = 0.54 * random(at + i) * (-185. * t).exp();
        let modulate = 0.832 + 0.168 * (TAU * t * 3.21).cos();
        level
            * ramp(0., 0.0017, t)
            * modulate
            * (bell * (-1.96 * t).exp() + fifth * (-6.97 * t).exp() + pinch)
    });
}

fn bass(buf: &mut Track, at: usize, note: i32, target: i32, life: f32, vol: f32, heat: f32) {
    let root = hz(note);
    let end = hz(target);
    let down = life * 0.53;
    sound(buf, at, life, 0., |t, _| {
        let u = (t - down).max(0.);
        let glide = 0.127 * (1. - (-u / 0.127).exp());
        let p = TAU * (root * t + (end - root) * (u - glide) + 0.064 * (1. - (-85. * t).exp()));
        let bite = (p * 2.007 + 0.134 * (p * 4.).sin()).sin();
        let swell = ramp(0., 0.042, t) * ramp(life, life - 0.08, t);
        let moving = 0.72 + heat * 0.62 * (t * 10.6 + 0.27).cos();
        let low = p.sin() + 0.311 * bite + 0.12 * (3. * p).sin();
        vol * swell * (0.79 * low + 0.34 * (p * 2. + heat * moving * 2.3 * bite).sin()).tanh()
    });
}
fn drum(buf: &mut Track, at: usize, base: f32, pan: f32, vol: f32) {
    sound(buf, at, 0.48, pan, |t, i| {
        let p = TAU * (base * t + 0.49 * (1. - (-53. * t).exp()));
        let skin = (p + 0.198 * (p * 1.4).sin()).sin() + 0.35 * (p * 1.59).sin();
        let slap = (random(at + i) - random(at + i + 1)) * 0.35 * (-78. * t).exp();
        vol * ramp(0., 0.001, t) * (slap + (-13. * t).exp() * skin)
    });
}
fn tambourine(buf: &mut Track, at: usize, pan: f32, vol: f32, wide: bool) {
    let k = if wide { 19. } else { 69. };
    sound(buf, at, 0.38, pan, |t, i| {
        let p = TAU * t;
        let steel = (p * 6410.).sin() * (p * 917.).sin() + 0.517 * (p * 7819.).sin();
        let hiss = random(at + i) - random(at + i + 1);
        vol * ramp(0., 0.0021, t) * (-k * t).exp() * (hiss + 0.388 * steel)
    });
}
fn clap(buf: &mut Track, at: usize, vol: f32) {
    drum(buf, at, 194., 0., vol * 0.64);
    for (i, pan) in [0.0, -0.46, 0.66, 0.03].into_iter().enumerate() {
        let t0 = at + i * 391;
        sound(buf, t0, 0.287, pan, |t, k| {
            let n = |j: usize| random(at + j + 9517 * i);
            let sand = (n(k) + 0.71 * n(k + 1) - 0.47 * n(k + 3) - 0.61 * n(k + 4)) * 0.46;
            let env = if i == 3 { 18. } else { 116. };
            sand * ramp(0., 0.001, t) * (-env * t).exp() * vol
        });
    }
}
fn swell(buf: &mut Track, at: usize, length: usize, volume: f32) {
    for i in 0..length.min(buf.len() - at) {
        let f = i as f32 / length as f32;
        let t = i as f32 / RATE as f32;
        let tone = (TAU * (67. * t + 51. * t * t)).sin();
        for (k, side) in [-1., 1.].into_iter().enumerate() {
            let n = random(i + 11257 * k) + 0.59 * random(i + 1 + 11257 * k);
            let rise = ramp(0., 1., f) * ramp(1., 0.987, f);
            buf[at + i][k] += volume
                * rise
                * rise
                * (0.43 * tone + n * (0.67 + side * 0.28 * (TAU * t * 0.34).sin()));
        }
    }
}

// A five-note hook cameos in the slower interlude and the final refrain.
const HOOK: [(usize, i32); 13] = [
    (0, 74),
    (3, 77),
    (6, 79),
    (9, 81),
    (14, 82),
    (18, 81),
    (24, 77),
    (30, 74),
    (32, 72),
    (37, 74),
    (40, 70),
    (42, 67),
    (45, 69),
];
fn trio(buf: &mut Track, at: usize, part: usize, low: bool) {
    let span = THREE * 3;
    if !low {
        for block in 0..2 {
            for (j, &(pos, n)) in HOOK.iter().enumerate() {
                let start = at + block * 4 * span + pos * THREE / 4;
                let amp = 0.093 + 0.023 * random(j + part * 17);
                let note = n + if block == 1 && j > 9 { 5 } else { 0 };
                chime(buf, start, note, amp, 0.13 * random(pos + block));
                if part == 2 {
                    pluck(buf, start + 765, note - 12, 0.33, 0.061, 0.34);
                }
            }
        }
    }
    for (bar, notes) in SONG.iter().enumerate() {
        let pos = at + bar * span;
        if !low {
            strings(
                buf,
                pos,
                &notes[1..5],
                if part == 0 { 0.009 } else { 0.019 },
                3.,
            );
            for (j, k) in [1, 3, 2, 4, 3, 5].into_iter().enumerate() {
                let off = if j % 2 == 1 { 1852 } else { 0 };
                let side = 0.68 * (TAU * j as f32 / 6. + bar as f32).sin();
                pluck(buf, pos + j * THREE / 2 + off, notes[k], side, 0.107, 0.77);
            }
        } else {
            if part == 0 {
                if bar >= 3 {
                    bass(buf, pos, notes[0], notes[0], 1.87, 0.135, 0.14);
                }
                continue;
            }
            kick(buf, pos, 0.74);
            bass(buf, pos + 2381, notes[0], notes[0], 1.73, 0.26, 0.18);
            drum(buf, pos + THREE, 213., -0.21, 0.22);
            drum(buf, pos + 2 * THREE, 167., 0.39, 0.176);
            for j in 0..6 {
                let off = if j % 2 == 1 { 1852 } else { 0 };
                let level = if j % 2 == 1 { 0.051 } else { 0.029 };
                tambourine(
                    buf,
                    pos + j * THREE / 2 + off,
                    0.55 * random(j + bar),
                    level,
                    j == 5 && bar % 2 == 1,
                );
            }
        }
    }
}
fn pulse(buf: &mut Track, at: usize, high: bool, returning: bool, low: bool) {
    let span = FOUR * 4;
    for (bar, n) in REFRAIN.iter().enumerate() {
        let pos = at + bar * span;
        let steady = high || returning;
        if !low {
            strings(buf, pos, &n[1..5], if high { 0.017 } else { 0.029 }, 2.87);
            let steps = [1, 3, 2, 4, 2, 4, 5, 3];
            for (j, k) in steps.into_iter().enumerate() {
                if !steady && j % 2 == 1 {
                    continue;
                }
                let p = pos + j * (FOUR / 2);
                let up = if j % 2 == 0 { 0 } else { 12 };
                let pan = 0.68 * random(117 + bar * 3 + j);
                let level = 0.057 + 0.031 * random(bar + j);
                if high {
                    glass(buf, p, n[k] + up, level, pan, 0.719);
                } else {
                    pluck(buf, p, n[k] + up, pan, level * 1.42, 0.21);
                }
            }
            let lead = &[0, 3, 6, 7, 11, 14];
            for (j, step) in lead.iter().enumerate() {
                let k = [2, 3, 5, 4, 3, 1][j];
                let note = n[k] + if j != 2 { 12 } else { 0 };
                let p = pos + (FOUR / 4) * step;
                if !high && j > 0 {
                    continue;
                }
                if returning && j % 2 == 0 {
                    chime(buf, p + 43, note - 12, 0.062, -0.31);
                }
                chime(buf, p, note, 0.089, 0.21 * random(bar + j + 1));
            }
            continue;
        }
        let shift = REFRAIN[(bar + 1) % 8][0];
        let pattern: &[usize] = if high {
            &[0, 3, 7, 10, 12, 15]
        } else {
            &[0, 8]
        };
        for (i, &step) in pattern.iter().enumerate() {
            let note = n[0] + if step == 7 || step == 15 { 12 } else { 0 };
            let length = (*pattern.get(i + 1).unwrap_or(&16) - step) as f32 * 0.125;
            let target = if i + 1 == pattern.len() { shift } else { note };
            let level = if high { 0.39 } else { 0.287 };
            bass(
                buf,
                pos + step * FOUR / 4,
                note,
                target,
                length,
                level,
                if high { 1. } else { 0.47 },
            );
        }
        if !returning && !high && bar == 7 {
            continue;
        }
        for beat in 0..4 {
            let p = pos + beat * FOUR;
            if high || beat % 2 == 0 {
                kick(buf, p, if high { 1.0 } else { 0.85 });
            }
            if beat % 2 == 1 {
                clap(buf, p, 0.197);
            }
            if !high && bar >= 4 {
                drum(buf, p + 3 * FOUR / 4, 235., -0.43, 0.083);
            }
        }
        for j in 0..16 {
            if !steady && j % 2 == 1 {
                continue;
            }
            let mut amp = if j % 4 == 2 { 0.061 } else { 0.027 };
            if j % 2 == 1 {
                amp *= 0.51;
            }
            tambourine(
                buf,
                pos + j * FOUR / 4,
                0.68 * random(j + 23 * bar),
                amp,
                j % 4 == 2,
            );
        }
        if high && bar % 4 == 3 {
            for (k, note) in [206., 194., 155., 125., 98.].into_iter().enumerate() {
                drum(
                    buf,
                    pos + 3 * FOUR + k * FOUR / 5,
                    note,
                    0.64 - 0.32 * k as f32,
                    0.109,
                );
            }
        }
    }
}
fn suspension(buf: &mut Track, at: usize, end: bool, low: bool) {
    for bar in 0..4 {
        let pos = at + bar * FIVE * 5;
        let n = SONG[[2, 0, 5, 0][bar]];
        if low {
            if !end {
                drum(buf, pos, 113., 0.08, 0.131);
                drum(buf, pos + 3 * FIVE, 173., -0.46, 0.066);
            }
        } else {
            strings(buf, pos, &n[1..], 0.026, 3.31);
            for (j, k) in [1, 2, 5, 4, 2].into_iter().enumerate() {
                pluck(
                    buf,
                    pos + j * FIVE,
                    n[k],
                    0.56 * random(bar * 7 + j),
                    0.071,
                    0.93,
                );
            }
            chime(buf, pos, n[4] + 12, 0.067, 0.19);
        }
    }
}

pub fn mix() -> Vec<[f32; 2]> {
    let mut buf = vec![[0.; 2]; SECONDS * RATE];
    for low in [false, true] {
        trio(&mut buf, 0, 0, low);
        trio(&mut buf, 16 * RATE, 1, low);
        pulse(&mut buf, 32 * RATE, false, false, low);
        pulse(&mut buf, 48 * RATE, true, false, low);
        suspension(&mut buf, 64 * RATE, false, low);
        trio(&mut buf, 76 * RATE, 2, low);
        pulse(&mut buf, 92 * RATE, true, true, low);
        pulse(&mut buf, 108 * RATE, false, true, low);
        suspension(&mut buf, 124 * RATE, true, low);
        if !low {
            space(&mut buf);
            for n in [32, 48, 76, 92] {
                swell(&mut buf, (n - 2) * RATE, 2 * RATE, 0.119);
            }
        }
    }
    let final_time = buf.len() as f32 / RATE as f32;
    let mut dc = [0.; 2];
    for (i, frame) in buf.iter_mut().enumerate() {
        let t = i as f32 / RATE as f32;
        let level = 1.33 * ramp(0., 0.031, t) * ramp(final_time - 0.071, final_time - 3.36, t);
        for (sample, offset) in frame.iter_mut().zip(&mut dc) {
            *offset += 0.0015 * (*sample - *offset);
            *sample = 0.93 * ((*sample - *offset) * level).tanh();
        }
    }
    buf
}
