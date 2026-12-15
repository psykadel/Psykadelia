//! Reproducible offline visual checks. This module only compiles in test builds.
//! It never starts a tap, opens an audio file or uses the system audio output.
use super::*;
use std::{f32::consts::TAU, fs::File, io::Write, path::PathBuf};

const FPS: usize = 60;
const PER_FRAME: usize = 48000 / FPS;
const MARKS: [usize; 12] = [
    12, 196, 403, 591, 782, 961, 1212, 1406, 1552, 1670, 1881, 2190,
];

fn ramp(a: f32, b: f32, x: f32) -> f32 {
    let u = ((x - a) / (b - a)).clamp(0., 1.);
    u * u * (3. - 2. * u)
}
fn score(i: usize) -> [f32; 2] {
    // A short original diagnostic score. Play an evolving chord with a
    // shifting bass line, ringing melodic partials and discrete attacks.
    let t = i as f32 / 48000.;
    if t < 1. || t >= 32. {
        return [0.; 2];
    }
    let tick = (i / 12000) as usize;
    let sub = (i % 12000) as f32 / 48000.;
    let bar = (i % 96000) as f32 / 48000.;
    let beat = (i % 24000) as f32 / 48000.;
    let chord = (i / 96000) % 4;
    let root = [55., 65.4064, 49., 73.4162][chord];
    let note = root * [4., 6., 9., 12., 5., 8., 10., 6.][tick % 8];
    let pluck = |f: f32| {
        let p = TAU * f * sub;
        let envelope = (-sub * 10.).exp() * ramp(0., 0.009, sub) * ramp(0.25, 0.23, sub);
        (p.sin() + 0.31 * (p * 2.01).sin() + 0.11 * (p * 4.03).sin()) * envelope
    };
    let bass = (TAU * (root * beat + 1.4 * (1. - (-beat * 41.).exp()))).sin()
        * (-beat * 4.3).exp()
        * ramp(0.5, 0.45, beat);
    let mut pad = [0., 0.];
    for k in 0..12 {
        let ratio = [2., 3., 4., 5., 6., 8., 9., 12., 15., 16., 22., 24.][k];
        let p = TAU * root * bar * ratio;
        let a = (0.35 + 0.32 * (t * (k + 1) as f32 * 0.41).sin()) / ratio.sqrt();
        pad[0] += a * p.sin();
        pad[1] += a * (1.0017 * p).sin();
    }
    let h = (i as u32).wrapping_mul(2654435761);
    let white = (((h ^ (h >> 16)).wrapping_mul(2246822519) >> 8) as f32 / 8388608.) - 1.;
    let hit = (i % 6000) as f32 / 48000.;
    let drum = white
        * ((-hit * 59.).exp() * if tick % 2 == 1 { 0.13 } else { 0.042 }
            + if tick % 4 == 2 {
                0.18 * (-sub * 19.).exp()
            } else {
                0.
            });
    let rest = 1. - ramp(23.4, 24., t) * ramp(26.2, 25.8, t);
    let dense = ramp(7.6, 13.4, t) * rest;
    let punch = ramp(5., 8., t) * rest;
    let gain = (0.026 + 0.96 * ramp(3.8, 11., t)) * ramp(1., 1.8, t) * ramp(32., 31.85, t);
    let harmony = 0.24 * dense * ramp(0., 0.14, bar) * ramp(2., 1.85, bar);
    let p = 0.27 * pluck(note);
    let b = 0.43 * bass * punch;
    [
        (b + p + pad[0] * harmony + drum * dense) * gain,
        (b + 0.65 * p + pad[1] * harmony - drum * dense) * gain,
    ]
}
const CASE_FRAMES: usize = 270;
const CASES: [&str; 12] = [
    "quiet piano",
    "soft sustained",
    "strong sustained",
    "sub bass",
    "high hats",
    "left only",
    "bright chord",
    "dense beat",
    "loud mix",
    "broadband",
    "paused",
    "resumed",
];

// Independent four-and-a-half-second passages, long enough to replace
// the entire history. In the pause passage the prior phrase decays naturally.
fn variations(i: usize) -> [f32; 2] {
    let samples = CASE_FRAMES * PER_FRAME;
    let part = i / samples;
    let n = i % samples;
    let t = n as f32 / 48000.;
    let a = TAU * t;
    let h = (i as u32).wrapping_mul(2654435761);
    let noise = (((h ^ (h >> 16)).wrapping_mul(2246822519) >> 8) as f32 / 8388608.) - 1.;
    let hat = ((a * 6821.).sin() + (a * 8751.).sin() + (a * 11897.).sin() + 0.65 * noise)
        * (-45. * (t % 0.125)).exp();
    let pulse = 0.48 * (-6.1 * (t % 0.5)).exp();
    let chord = |x: f32| {
        let mut sound = 0.;
        for f in [196., 246.94, 293.66, 369.99] {
            for k in 1..=6 {
                sound += (x * f * k as f32).sin() / k as f32;
            }
        }
        sound * 0.086
    };
    match part {
        0 => [0.006 * chord(a) * (-2.7 * (t % 0.5)).exp(); 2],
        1 => [0.012 * (a * 440.).sin(); 2],
        2 => [0.52 * (a * 440.).sin(); 2],
        3 => [0.58 * (a * 53.).sin(); 2],
        4 => [0.13 * hat; 2],
        5 => [chord(a), 0.],
        6 => [chord(a * 2.), chord(a * 2.003)],
        7 | 8 | 11 => {
            let gain = if part == 7 { 0.22 } else { 1.13 };
            let drum = (a * 64.).sin() * pulse + 0.115 * hat + noise * 0.055;
            [
                ((chord(a) + drum) * gain).tanh(),
                ((chord(a * 1.005) + drum) * gain).tanh(),
            ]
        }
        9 => [0.38 * noise, -0.38 * noise],
        _ => [0.; 2],
    }
}

fn option(name: &str, fallback: usize) -> usize {
    std::env::var(name)
        .ok()
        .and_then(|x| x.parse().ok())
        .unwrap_or(fallback)
}
#[test]
#[ignore = "Offline Metal rendering, independent from timing runs"]
fn replay() {
    let w = option("WIDTH", 1920) as u32;
    let h = option("HEIGHT", 1080) as u32;
    let dest = PathBuf::from(std::env::var("REPLAY_DIR").unwrap());
    let start = option("START_FRAME", 0);
    let cases = option("CASES", 0) != 0;
    let end = option(
        "END_FRAME",
        if cases {
            CASES.len() * CASE_FRAMES
        } else {
            MARKS[MARKS.len() - 1] + 1
        },
    );
    let signal = if cases { variations } else { score };
    let stride = option("STRIDE", 0);
    let reduced = option("REDUCED", 0) != 0;
    let mut stream = std::env::var("MOVIE_PIPE")
        .ok()
        .map(|p| File::create(p).unwrap());
    let mut a = Analyzer::new(48000.);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let mut phase = 0.;
    let style = Style {
        motion: if reduced { 0. } else { 1. },
        curl: 1.,
        hue: 0.,
        bloom: 1.,
        trails: 1.,
    };
    for frame in 0..end {
        let block: [_; PER_FRAME] = std::array::from_fn(|j| signal(frame * PER_FRAME + j));
        a.push(&block, (frame + 1) as f64 / FPS as f64);
        let m = &a.music;
        if !reduced {
            phase += (0.23 + 0.96 * m.meter.energy) / FPS as f32;
        }
        let mark = if cases {
            frame % CASE_FRAMES == CASE_FRAMES - 22
        } else {
            MARKS.contains(&frame)
        };
        if frame < start
            || (stream.is_none()
                && !(if stride > 0 {
                    (frame - start) % stride == 0
                } else {
                    mark
                }))
        {
            continue;
        }
        renderer.draw(
            Frame {
                time: phase,
                style,
                target: &target,
                width: w,
                height: h,
            },
            |latest| latest.update_from(m),
        );
        let bytes = renderer.readback(&texture);
        if let Some(file) = stream.as_mut() {
            file.write_all(&bytes).unwrap();
        } else {
            std::fs::write(dest.join(format!("{frame:04}.bgra")), bytes).unwrap();
        }
        if mark {
            if cases {
                println!("{}", CASES[frame / CASE_FRAMES]);
            }
            println!("f={frame} t={:.2} phase={phase:.3} rms={:.5} energy={:.3} low={:.2} mid={:.2} high={:.2} hit={:.2}",
                (frame+1) as f32/60.,m.meter.left,m.meter.energy,m.meter.bass,m.meter.mid,m.meter.treble,m.meter.onset);
        }
    }
}

// Find the peak of the luminous front line near one frequency. Summing
// five adjacent columns reduces subpixel tie-breaking on steep crests.
fn trace_height(bgra: &[u8], w: u32, h: u32, column: u32) -> i32 {
    let score = |y: &u32| -> u32 {
        let start = ((w * *y + column - 2) * 4) as usize;
        bgra[start..start + 20]
            .chunks_exact(4)
            .map(|pixel| pixel[0] as u32 + pixel[1] as u32 + pixel[2] as u32)
            .sum()
    };
    (h / 6..h).max_by_key(score).unwrap() as i32
}

#[test]
#[ignore = "Metal readback at individual analysis hops"]
fn onset_pixels() {
    // Measure response in *input samples*. Holding presentation time fixed
    // removes idle drift. Readbacks serialize execution intentionally, so
    // this is not a throughput, display-scanout or speaker-latency test.
    const RATE: f32 = 48000.;
    const HOPS: usize = 18;
    let (w, h) = (1440, 900);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style {
        motion: 1.,
        curl: 1.,
        hue: 0.,
        bloom: 1.,
        trails: 1.,
    };
    for hz in [110.0_f32, 440., 8000.] {
        let mut analyzer = Analyzer::new(RATE);
        let center = ((hz / 32.).ln() / (18000.0_f32 / 32.).ln()) * 128. - 0.5;
        let x = ((0.5 + 0.944 * (center / 127. - 0.5)) * w as f32).round() as u32;
        let mut position = |m: &Music| {
            renderer.draw(
                Frame {
                    time: 0.,
                    style,
                    target: &target,
                    width: w,
                    height: h,
                },
                |latest| latest.update_from(m),
            );
            trace_height(&renderer.readback(&texture), w, h, x)
        };
        let preroll = 96 * HOP;
        for hop in 1..=96 {
            analyzer.push(&[[0.; 2]; HOP], (hop * HOP) as f64 / RATE as f64);
        }
        let still = position(&analyzer.music);
        assert_eq!(position(&analyzer.music), still);
        let mut rise = Vec::new();
        let mut digest = 14695981039346656037_u64;
        for hop in 0..HOPS {
            let signal: [_; HOP] = std::array::from_fn(|j| {
                [0.31 * (TAU * hz * (hop * HOP + j) as f32 / RATE).sin(); 2]
            });
            analyzer.push(&signal, (preroll + (hop + 1) * HOP) as f64 / RATE as f64);
            // Hash the exact FFT output to compare analysis across builds.
            for level in analyzer.music.spectrum {
                for byte in level.to_le_bytes() {
                    digest = (digest ^ u64::from(byte)).wrapping_mul(1099511628211);
                }
            }
            rise.push(still - position(&analyzer.music));
        }
        let peak = *rise.iter().max().unwrap();
        assert!(peak > 40, "No clear foreground response at {hz} Hz");
        let elapsed = |px| {
            let i = rise.iter().position(|d| *d >= px).unwrap() + 1;
            1000. * (i * HOP) as f32 / RATE
        };
        println!(
            "{hz} Hz spectrum_fnv64={digest:016x} x={x} y0={still} rise_px={rise:?} first_3px_ms={:.2} half_peak_ms={:.2}",
            elapsed(3),
            elapsed((peak + 1) / 2)
        );
        assert!(elapsed(3) <= 21.34);
        assert!(elapsed((peak + 1) / 2) <= 48.);
    }
}
