//! Reproducible offline visual checks. This module only compiles in test builds.
//! It never starts a tap, opens an audio file or uses the system audio output.
use super::*;
use crate::choreography::special::{self, Special};
use crate::choreography::spectroscope::{Cue, Design};
use crate::choreography::{CROSSINGS, WORLDS};
use std::{f32::consts::TAU, fs::File, io::Write, path::PathBuf};

#[path = "chapters.rs"]
mod chapters;
#[path = "composition.rs"]
mod composition;
#[path = "response.rs"]
mod response;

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

// A directed comparison can use the same scene order as a cost run. These
// controls exist only in the offline test harness and never alter the analyzer.
fn scene_route(key: &str) -> Option<Vec<u32>> {
    let value = std::env::var(key).ok()?;
    let ids: Vec<u32> = value
        .split(',')
        .map(|s| {
            let id = s
                .trim()
                .parse::<u32>()
                .unwrap_or_else(|_| panic!("{key} needs comma-separated scene IDs"));
            assert!(id < WORLDS as u32, "{key} contains unknown scene {id}");
            id
        })
        .collect();
    Some(ids)
}

// A named foreground can be held over several paintings, or several
// designs compared over the same passage without touching the conductor.
fn instrument_route() -> Option<Vec<Design>> {
    let names = std::env::var("SPECTROSCOPE").ok()?;
    Some(
        names
            .split(',')
            .map(|s| {
                std::iter::once(Design::Tide)
                    .chain(Design::ALTERNATES)
                    .find(|d| format!("{d:?}").eq_ignore_ascii_case(s.trim()))
                    .unwrap_or_else(|| panic!("Unknown spectroscope {s}"))
            })
            .collect(),
    )
}

fn held_instrument() -> Option<Cue> {
    let route = instrument_route()?;
    assert_eq!(
        route.len(),
        1,
        "Choose one SPECTROSCOPE for this comparison"
    );
    Some(full_instrument(route[0]))
}

fn full_special(kind: Special) -> special::Cue {
    special::Cue {
        kind,
        amount: 1.,
        age: 8.,
        variation: 0,
    }
}

fn special_route() -> Option<Vec<Special>> {
    let names = std::env::var("SPECIAL").ok()?;
    Some(
        names
            .split(',')
            .map(|name| {
                Special::ALL
                    .into_iter()
                    .find(|kind| format!("{kind:?}").eq_ignore_ascii_case(name.trim()))
                    .unwrap_or_else(|| panic!("Unknown Special {name}"))
            })
            .collect(),
    )
}

fn full_instrument(design: Design) -> Cue {
    Cue {
        design,
        amount: 1.,
        variation: (option("EDITION", 0) % 96) as u8,
        progress: 0.5,
    }
}

// The album samples a settled foreground from each world. Several
// consecutive stills fall within one actual instrument phrase, so give
// each alternate two settings and leave the other paintings on Tide.
// This only affects the synthetic gallery, never playback or movie timing.
fn gallery_instrument(world: usize) -> Cue {
    use Design::*;
    const PAIRS: [(Design, [usize; 2]); Design::ALTERNATES.len()] = [
        (Quicksilver, [65, 162]),
        (Oscillon, [23, 207]),
        (Nacre, [19, 139]),
        (Pinion, [52, 169]),
        (Carillon, [27, 189]),
        (Vectorscope, [58, 177]),
        (Guilloche, [98, 185]),
        (Waterfall, [66, 179]),
        (Hyperspace, [72, 155]),
        (Aeolian, [125, 226]),
        (Mobius, [49, 180]),
        (Overtone, [41, 211]),
        (Lodestone, [61, 138]),
        (Fountain, [84, 201]),
        (Cymatics, [32, 205]),
        (Pinwheel, [2, 209]),
        (Starlings, [94, 210]),
        (Gimbal, [75, 219]),
        (Quartz, [116, 172]),
        (Volta, [89, 229]),
        (Cursive, [74, 171]),
        (Compression, [112, 196]),
        (Tesseract, [43, 193]),
        (Skyline, [38, 200]),
        (Ruff, [6, 192]),
        (Kresling, [56, 221]),
        (Moire, [127, 227]),
        (Aurelia, [36, 194]),
        (Cylinder, [20, 204]),
        (Eversion, [109, 231]),
    ];
    let Some(&(design, [first, _])) = PAIRS.iter().find(|(_, pair)| pair.contains(&world)) else {
        return Cue::default();
    };
    // Show the original pose and a second edition of each instrument.
    // Keep the scenery visible in the album, including in twilight.
    let variation = if world == first {
        (1 + (13 * world + 16) % 83) as u8
    } else {
        0
    };
    Cue {
        design,
        variation,
        amount: 1.,
        progress: 0.5,
    }
}

#[test]
fn gallery_includes_every_instrument() {
    for design in Design::ALTERNATES {
        let editions: Vec<_> = (0..WORLDS)
            .map(gallery_instrument)
            .filter(|cue| cue.design == design)
            .map(|cue| cue.variation)
            .collect();
        assert_eq!(editions.len(), 2, "{design:?}");
        assert_ne!(editions[0], editions[1], "{design:?}");
        assert!(editions.iter().all(|&v| v < 84));
    }
}

#[test]
#[ignore = "Offline Metal rendering, independent from timing runs"]
fn replay() {
    let w = option("WIDTH", 1920) as u32;
    let h = option("HEIGHT", 1080) as u32;
    let dest = PathBuf::from(std::env::var("REPLAY_DIR").unwrap());
    let start = option("START_FRAME", 0);
    let cases = option("CASES", 0) != 0;
    let composed = match option("SCORE", 0) {
        0 => None,
        1 => Some(composition::afterimage()),
        2 => Some(composition::heliotrope::mix()),
        3 => Some(composition::glasshouse::mix()),
        _ => {
            panic!("SCORE must be 0 (diagnostic), 1 (Afterimage), 2 (Heliotrope) or 3 (Glasshouse)")
        }
    };
    let end = option(
        "END_FRAME",
        if let Some(pcm) = &composed {
            pcm.len() / PER_FRAME
        } else if cases {
            CASES.len() * CASE_FRAMES
        } else {
            MARKS[MARKS.len() - 1] + 1
        },
    );
    let signal = if cases { variations } else { score };
    if let Some(pcm) = &composed {
        assert!(start < end && end <= pcm.len() / PER_FRAME);
        if std::env::var_os("MOVIE_PIPE").is_some() {
            let samples = &pcm[start * PER_FRAME..end * PER_FRAME];
            std::fs::write(dest.join("score.f32"), bytemuck::cast_slice(samples)).unwrap();
        }
    }
    // Share a single gallery schedule between the Mac and Windows exporters.
    // A partial final interval must not wrap around and duplicate scene zero.
    let gallery_stills = option("GALLERY_STILLS", 0) == 1;
    // Software adapters can sample the same lead-in less often. Keep
    // intervals inside the feedback clock's discontinuity threshold.
    let warmup_stride = option("WARMUP_STRIDE", 1).clamp(1, 6);
    let (start, end, stride, gallery, first, variants) = if gallery_stills {
        assert!(std::env::var_os("MOVIE_PIPE").is_none());
        let step = composed.as_ref().unwrap().len() / PER_FRAME / WORLDS;
        assert!(step > 0);
        (step * 2 / 3, step * WORLDS, step, step, 0, WORLDS)
    } else {
        (
            start,
            end,
            option("STRIDE", 0),
            option("GALLERY", 0),
            option("FIRST", 0),
            option("VARIANTS", WORLDS).max(1),
        )
    };
    let bridge = option("BRIDGE", 0).min(gallery);
    if gallery > 0 {
        assert!(first < WORLDS && variants <= WORLDS - first);
    }
    let route = if gallery > 0 && !gallery_stills {
        scene_route("SCENE_ROUTE")
    } else {
        None
    };
    let scene_at = |i: usize| match &route {
        Some(ids) => ids[i % ids.len()],
        None => (first + i % variants) as u32,
    };
    let mut stills = 0;
    let mut chapters = chapters::Chapters::default();
    let passage = option("PASSAGE", CROSSINGS);
    let edition = option("EDITION", 0) as u32;
    let instruments = instrument_route();
    let specials = special_route();
    assert!(
        specials.is_none() || (instruments.is_none() && gallery == 0),
        "Choose one study at a time"
    );
    // A list gives each Special a fresh entry clock. Leave single
    // studies unbounded so existing long renders stay reproducible.
    let special_span = if specials.as_ref().is_some_and(|r| r.len() > 1) {
        option("SPECIAL_SPAN", 24 * FPS).max(1)
    } else {
        (end - start).max(1)
    };
    let span = option("SCOPE_SPAN", gallery.max(end - start)).max(1);
    let fade = option("SCOPE_FADE", 0).min(span / 2);
    let mut last_world = u32::MAX;
    let reduced = option("REDUCED", 0) != 0;
    let mut stream = std::env::var("MOVIE_PIPE")
        .ok()
        .map(|p| File::create(p).unwrap());
    let mut a = Analyzer::new(48000.);
    a.music.journey = crate::choreography::Journey::opening(option("OPENING", 0) as u32);
    // Repeat a live-style draw without prescribing scenes or instruments.
    // Zero preserves the shared gallery and the reference performances.
    a.set_shuffle_seed(option("SHUFFLE_SEED", 0) as u64);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    renderer.visual.isolate_instrument = option("SCOPE_ONLY", 0) != 0;
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let mut phase = 0.;
    let style = Style {
        motion: if reduced { 0. } else { 1. },
        ..Style::default()
    };
    let mut room = (option("HUE_PREVIEW", 0) != 0).then(hue::preview);
    let mut cue = gpu::RoomLight::default();
    for frame in 0..end {
        let block: [_; PER_FRAME] = std::array::from_fn(|j| {
            let index = frame * PER_FRAME + j;
            composed
                .as_ref()
                .map_or_else(|| signal(index), |pcm| pcm[index])
        });
        a.push(&block, (frame + 1) as f64 / FPS as f64);
        let m = &a.music;
        if let Some(tick) = &mut room {
            if (frame + 1) * 40 / FPS != frame * 40 / FPS {
                cue = tick(m);
            }
        }
        if last_world != m.journey.next {
            println!(
                "world={} at {:.3} s, lock {:.2} bpm {:.1} dive={}",
                m.journey.next,
                frame as f32 / 60.,
                m.rhythm.lock,
                m.rhythm.bpm,
                m.journey.descent.view(1., 1.)[2] != 0.
            );
            last_world = m.journey.next;
        }
        if !reduced {
            phase += (0.23 + 0.96 * m.meter.energy) / FPS as f32;
        }
        let mark = if composed.is_some() {
            frame % 480 == 212
        } else if cases {
            frame % CASE_FRAMES == CASE_FRAMES - 22
        } else {
            MARKS.contains(&frame)
        };
        let capture = frame >= start
            && (stream.is_some()
                || if stride > 0 {
                    (frame - start) % stride == 0
                } else {
                    mark
                });
        // Give each gallery still its own moving history. The gap between
        // paintings can be shorter than the live trail clock's cutoff.
        let warmup = gallery_stills
            && frame % gallery < start
            && (start - frame % gallery) % warmup_stride == 0;
        if !capture && !warmup {
            continue;
        }
        if gallery_stills && frame % gallery == start % warmup_stride {
            // First submitted frame of this painting, even if the chosen
            // stride does not divide the lead-in evenly.
            renderer.visual.reset_feedback();
        }
        renderer.draw_lit(
            Frame {
                time: phase,
                style,
                target: &target,
                width: w,
                height: h,
            },
            |latest| {
                latest.update_from(m);
                if instruments.is_some() || gallery != 0 {
                    latest.journey.special = None;
                }
                if let Some(route) = &specials {
                    let offset = frame.saturating_sub(start);
                    let kind = route[(offset / special_span) % route.len()];
                    latest.journey.special = Some(special::Cue {
                        age: (offset % special_span) as f32 / FPS as f32,
                        variation: (edition % 96) as u8,
                        ..full_special(kind)
                    });
                    latest.journey.instrument = Cue::default();
                }
                if let Some(route) = &instruments {
                    let offset = frame.saturating_sub(start);
                    let step = offset % span;
                    let amount = if fade == 0 {
                        1.
                    } else {
                        ramp(0., fade as f32, step.min(span - step) as f32)
                    };
                    latest.journey.instrument = Cue {
                        design: route[(offset / span) % route.len()],
                        amount,
                        variation: (edition % 96) as u8,
                        progress: step as f32 / span as f32,
                    };
                } else if gallery_stills {
                    latest.journey.instrument = gallery_instrument(frame / gallery);
                }
                if gallery != 0 {
                    // Override only the snapshot. The conductor must remain a
                    // pure function of the score under a study camera.
                    let id = scene_at(frame / gallery);
                    latest.journey.current = id;
                    latest.journey.descent = Default::default();
                    latest.journey.appearance = [edition; 2];
                    latest.journey.first_shape = [0; 2];
                    let family = if passage < CROSSINGS {
                        passage
                    } else {
                        (frame / gallery) % CROSSINGS
                    };
                    latest.journey.bridge =
                        [family as f32, if family % 2 == 1 { -0.61 } else { 0.51 }];
                    let segment = frame % gallery;
                    let from = gallery - bridge;
                    if bridge > 0 && segment >= from && frame - segment + gallery < end {
                        latest.journey.next = scene_at(frame / gallery + 1);
                        latest.journey.flight =
                            crate::choreography::Flight::directed(id, latest.journey.next);
                        latest.journey.mix = (segment - from) as f32 / bridge as f32;
                    } else {
                        latest.journey.next = id;
                        latest.journey.mix = 0.;
                    }
                }
                if stream.is_some() {
                    // The guided tour starts chapters on each settled view.
                    // In an unforced performance mark the visible midpoint
                    // of the handoff rather than the preceding musical cue.
                    let j = latest.journey;
                    let id = if reduced {
                        0
                    } else if gallery > 0 || j.mix < 0.5 {
                        j.current
                    } else {
                        j.next
                    };
                    let active = j.special.filter(|c| !reduced && c.amount >= 0.5);
                    chapters.observe(frame - start, id as usize, active.map(|c| c.kind));
                }
                cue
            },
        );
        if !capture {
            continue;
        }
        let bytes = renderer.readback(&texture);
        if let Some(file) = stream.as_mut() {
            file.write_all(&bytes).unwrap();
        } else {
            std::fs::write(dest.join(format!("{frame:04}.bgra")), bytes).unwrap();
            stills += 1;
        }
        if mark {
            if cases {
                println!("{}", CASES[frame / CASE_FRAMES]);
            }
            let v = m.voice;
            println!("lead t={:.2} pitch={:.2} strength={:.2} voice={:.2} vowel={:.2} phrase={:.2} re-attack={:.2}",frame as f32/60.,v.hz,v.lead,v.presence,v.opening,v.phrase,v.articulation);
            let r = m.rhythm;
            println!("rhythm sub={:.3} kick={:.3} hat={:.3} lock={:.2} bpm={:.2} pattern={:.3} novelty={:.2} travel={:.2} phrase={:.2} depth={:.2}",r.sub,r.kick,r.glitter,r.lock,r.bpm,r.pattern,r.turn,r.travel,r.phrase,r.life);
            println!("f={frame} t={:.2} phase={phase:.3} rms={:.5} energy={:.3} low={:.2} mid={:.2} high={:.2} hit={:.2}",
                (frame+1) as f32/60.,m.meter.left,m.meter.energy,m.meter.bass,m.meter.mid,m.meter.treble,m.meter.onset);
        }
    }
    if gallery_stills {
        assert_eq!(stills, WORLDS, "Incomplete scene gallery");
    }
    if stream.is_some() {
        chapters
            .write(
                end - start,
                File::create(dest.join("chapters.ffmeta")).unwrap(),
            )
            .unwrap();
    }
}

// Incremental camera motion exposes aliasing on detail smaller than a pixel.
// This is a diagnostic for comparing renders, not an estimate of frame rate.
// A few scenes interpret stereo position themselves in addition to the pan.
#[test]
#[ignore = "Frozen score subpixel camera steps on Metal"]
fn subpixel_walk() {
    let first = option("FIRST", 0);
    let variants = option("VARIANTS", WORLDS - first);
    let cue = held_instrument().unwrap_or_default();
    camera_walk((first..first + variants).map(|id| (id, cue, None)));
}

#[test]
#[ignore = "Subpixel camera motion through every alternate instrument"]
fn instrument_motion() {
    let first = option("FIRST", 0);
    let variants = option("VARIANTS", 1);
    let route = instrument_route().unwrap_or_else(|| Design::ALTERNATES.to_vec());
    camera_walk(route.into_iter().flat_map(|d| {
        let cue = full_instrument(d);
        (first..first + variants).map(move |id| (id, cue, None))
    }));
}

#[test]
#[ignore = "Subpixel motion through every Special"]
fn special_motion() {
    camera_walk(special_studies().map(|kind| (0, Cue::default(), Some(full_special(kind)))));
}

fn special_studies() -> impl Iterator<Item = Special> {
    special_route()
        .unwrap_or_else(|| Special::ALL.to_vec())
        .into_iter()
}

// Keep the conductor in charge. A forced portrait would miss a handoff
// that leaves a painting visible, or a Special that never gets a full turn.
#[test]
#[ignore = "Live shuffle through both fades and the two acts of each Special"]
fn special_handoffs() {
    let folder = std::env::var_os("SPECIAL_DIR").map(PathBuf::from);
    if let Some(dir) = &folder {
        std::fs::create_dir_all(dir).unwrap();
    }
    let (width, height) = (864, 540);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let song = composition::heliotrope::mix();
    let mut visits = 0;
    for (seed, expected) in special::openings() {
        let kind = expected.kind;
        let mut listener = Analyzer::new(48000.);
        listener.music.journey = crate::choreography::Journey::opening(207);
        listener.set_shuffle_seed(seed);
        renderer.visual.reset_feedback();
        let mut phase = 0.;
        let mut shot = 0;
        for (frame, block) in song.chunks_exact(PER_FRAME).take(48 * FPS).enumerate() {
            listener.push(block, (frame + 1) as f64 / FPS as f64);
            let m = &listener.music;
            phase += (0.23 + 0.96 * m.meter.energy) / FPS as f32;
            let j = m.journey;
            if let Some(cue) = j.special {
                assert_eq!((cue.kind, cue.variation), (kind, expected.variation));
                let ready = match shot {
                    0 => cue.amount >= 0.5,
                    1 => cue.age >= 6.5,
                    2 => cue.age >= 19.,
                    3 => cue.amount <= 0.5,
                    _ => false,
                };
                if !ready {
                    continue;
                }
                if shot == 1 || shot == 2 {
                    assert_eq!(cue.amount, 1.);
                } else {
                    assert!((0.48..0.52).contains(&cue.amount));
                    assert_eq!(j.mix, 0.);
                }
            } else if shot != 4 {
                continue;
            } else {
                assert_ne!(j.current, 207);
                assert_eq!(j.current, j.next);
            }
            renderer.draw(
                Frame {
                    time: phase,
                    width,
                    height,
                    style: Style::default(),
                    target: &target,
                },
                |snapshot| snapshot.update_from(m),
            );
            let pixels = renderer.readback(&texture);
            let lit = pixels
                .chunks_exact(4)
                .filter(|p| p[..3].iter().any(|&v| v > 32))
                .count();
            assert!(
                lit > (width * height / 500) as usize,
                "dark {kind:?} shot {shot}"
            );
            if let Some(dir) = &folder {
                std::fs::write(dir.join(format!("{kind:?}-{shot}.bgra")), pixels).unwrap();
            }
            shot += 1;
            if shot == 5 {
                println!(
                    "{kind:?} seed={seed} returned to {} at frame {frame}",
                    j.current
                );
                visits += 1;
                break;
            }
        }
        assert_eq!(shot, 5, "incomplete {kind:?} with seed {seed}");
    }
    assert_eq!(visits, Special::ALL.len());
}

// Measure before the two bloom gathers and tone curve. A single hot
// sample from an edge-on facet can otherwise hide under a wide halo.
#[test]
#[ignore = "Specials in linear light across aspect ratios and listening history"]
fn special_highlights() {
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let mut a = Analyzer::new(48000.);
    let mut poses = Vec::new();
    let mut phase = 0.;
    // Catch the tape folding back along a sight line, and the hands
    // opening and closing. Keep all pitches from the actual score.
    let start = 1470;
    let step = 129;
    for (frame, block) in composition::afterimage()
        .chunks_exact(PER_FRAME)
        .take(start + 12 * step)
        .enumerate()
    {
        a.push(block, (frame + 1) as f64 / FPS as f64);
        phase += (0.23 + 0.96 * a.music.meter.energy) / FPS as f32;
        if frame >= start && (frame - start) % step == 0 {
            poses.push((phase, (frame - start) as f32 / FPS as f32, a.music.clone()));
        }
    }
    for (width, height) in [(547, 913), (864, 486)] {
        let texture = renderer.offscreen(width, height);
        let target = texture.create_view(&Default::default());
        // The Ligature press owns a separate surface.
        for kind in special_studies().filter(|&kind| kind != Special::Ligature) {
            for (time, age, m) in &poses {
                renderer.draw(
                    Frame {
                        time: *time,
                        width,
                        height,
                        style: Style::default(),
                        target: &target,
                    },
                    |latest| {
                        latest.update_from(m);
                        latest.journey.special = Some(special::Cue {
                            age: *age,
                            variation: 3,
                            ..full_special(kind)
                        });
                        latest.journey.instrument = Cue::default();
                    },
                );
                let light = renderer.visual.special_light();
                let raw = renderer.readback(light);
                if kind == Special::Regolith {
                    assert!(light.width().max(light.height()) <= 544);
                    assert_eq!(raw.len(), (light.width() * light.height() * 8) as usize);
                } else {
                    assert_eq!(raw.len(), (width * height * 8) as usize);
                }
                // The resin covers the whole screen, even while the
                // two edges fold around the pupil. A black wedge means
                // that the inside and outside met in the wrong order.
                if kind == Special::Dendrite {
                    assert!(
                        raw.chunks_exact(8).all(|p| p[..6] != [0; 6]),
                        "Gap in Dendrite at {age}s"
                    );
                }
                // Ignore alpha. Binary16 orders like-signed values by
                // magnitude. Allow a little undershoot (-1/256) and peaks
                // up to 32x white. Both infinities and NaNs fail too.
                let clipped = raw.chunks_exact(8).position(|pixel| {
                    pixel[..6].chunks_exact(2).any(|c| {
                        let bits = u16::from_le_bytes([c[0], c[1]]);
                        matches!(bits, 0x5000..=0x7fff | 0x9c00..=0xffff)
                    })
                });
                if let Some(i) = clipped {
                    let (x, y) = (i as u32 % light.width(), i as u32 / light.width());
                    panic!("{kind:?} {width}x{height} at {age:.3}s, stray light at ({x},{y})");
                }
            }
        }
    }
}

// How far the middle sample strays outside the range of its neighbors.
// A moving edge can cross a pixel in a single step. A flash doubles back.
fn excursion(a: u8, b: u8, c: u8) -> u8 {
    b.abs_diff(b.clamp(a.min(c), a.max(c)))
}

#[test]
fn a_moving_edge_and_a_flickering_pixel_have_different_traces() {
    assert_eq!(excursion(0, 255, 255), 0);
    assert_eq!(excursion(228, 97, 12), 0);
    assert_eq!(excursion(21, 140, 40), 100);
    assert_eq!(excursion(200, 71, 139), 68);
}

fn camera_walk(shots: impl Iterator<Item = (usize, Cue, Option<special::Cue>)>) {
    let (w, h) = (option("WIDTH", 1280) as u32, option("HEIGHT", 800) as u32);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut analyzer = Analyzer::new(48000.);
    for n in 0..674 {
        let signal: [_; PER_FRAME] = std::array::from_fn(|j| score(j + n * PER_FRAME));
        analyzer.push(&signal, (n + 1) as f64 / FPS as f64);
    }
    let mut m = analyzer.music;
    m.journey.mix = 0.;
    let fraction = m.fraction;
    let mut unstable = Vec::new();
    // Some pieces keep the camera still and give stereo to the subject.
    // A walk in pan alone can compare eleven identical frames. Hold the
    // score fixed and also advance each performance in both of its acts.
    let walks = shots.flat_map(|shot| {
        let probes: &[_] = if shot.2.is_some() {
            &[None, Some(6.5), Some(19.)]
        } else {
            &[None]
        };
        probes.iter().map(move |&age| (shot, age))
    });
    for ((id, cue, special), age) in walks {
        assert!(id < WORLDS);
        m.journey.special = special;
        let suffix = age.map_or_else(String::new, |a| format!("-{a}s"));
        let label = match special {
            Some(cue) => format!("special={:?}{suffix}", cue.kind),
            None => format!("instrument={:?}", cue.design),
        };
        m.journey.instrument = cue;
        m.journey.current = id as u32;
        m.journey.next = id as u32;
        let mut older: Vec<u8> = Vec::new();
        let mut old: Vec<u8> = Vec::new();
        let mut total = 0;
        let mut ss = 0u64;
        let mut sudden = 0;
        let mut flicker = 0;
        let mut edges = 0;
        let mut peak = [0; 3];
        let mut moved = false;
        for step in 0..11 {
            let offset = step as f32 - 5.;
            if let (Some(piece), Some(t)) = (&mut m.journey.special, age) {
                // Keep the 60 Hz history cursor in step with the piece.
                // Holding the cursor still would drag a different note
                // under a particle that has already left the instrument.
                let frames = offset / 16.;
                m.fraction = 0.5 + frames;
                piece.age = t + frames / FPS as f32;
                m.rhythm.pan = 0.;
            } else {
                // focus() projects 0.067 * pan into clip space.
                m.fraction = fraction;
                m.rhythm.pan = offset * (0.25 * 2.) / (w as f32 * 0.067);
            }
            renderer.draw(
                Frame {
                    time: 11.233,
                    style,
                    target: &target,
                    width: w,
                    height: h,
                },
                |s| s.update_from(&m),
            );
            let pixels = renderer.readback(&texture);
            if let (Some(piece), Some(folder)) = (special, std::env::var_os("WALK_DIR")) {
                let file = format!("{:?}{suffix}-{step:02}.bgra", piece.kind);
                std::fs::write(PathBuf::from(folder).join(file), &pixels).unwrap();
            }
            if age.is_some() && step > 0 && !moved {
                moved = pixels != old;
            }
            if step > 1 {
                for (index, c) in pixels.chunks_exact(4).enumerate() {
                    let delta = (0..3)
                        .map(|k| {
                            let pos = index * 4 + k;
                            (older[pos] as i32 - 2 * old[pos] as i32 + c[k] as i32).unsigned_abs()
                        })
                        .max()
                        .unwrap();
                    total += 1u64;
                    sudden += u64::from(delta >= 48);
                    if age.is_some() && delta >= 48 {
                        let flash = (0..3).any(|k| {
                            let pos = index * 4 + k;
                            excursion(older[pos], old[pos], c[k]) >= 24
                        });
                        flicker += u64::from(flash);
                    }
                    if delta > peak[0] {
                        peak = [delta, index as u32 % w, index as u32 / w];
                    }
                    ss += u64::from(delta) * u64::from(delta);
                    edges += u64::from(c[1].abs_diff(old[index * 4 + 1]));
                }
            }
            older = old;
            old = pixels;
        }
        let rms = (ss as f64 / total as f64).sqrt() * 0.5;
        let bright = sudden as f64 / total as f64 * 1e6;
        // A timed walk has no fixed spatial step. The pixel moon and
        // woven cloth have deliberately sharp edges. Keep reporting the
        // raw midpoint error, but test for reversals over a millisecond.
        let (rate, trace) = if age.is_some() {
            assert!(moved, "{label} did not move as its clock advanced");
            let ppm = flicker as f64 / total as f64 * 1e6;
            (ppm, format!(" flicker_ppm={ppm:.2}"))
        } else {
            (bright, String::new())
        };
        // The two ear spans used to compound the camera pan, producing
        // >1,600 ppm on these quarter-pixel steps. Leave device headroom.
        // Unfiltered crystal steps also exceeded 1,700 ppm at this scale.
        // Include the fine refractions, facets and filaments in the
        // scenes from Prominence onwards at the same resolution.
        if (matches!(id, 35 | 56 | 138..) || cue.design != Design::Tide || special.is_some())
            && (w, h) == (1280, 800)
        {
            if rate >= 1000. {
                unstable.push((id, label.clone(), rate));
            }
        }
        println!("scene={id:2} {w}x{h} midpoint_residual_rms={rms:.3} over_24_ppm={bright:.2} delta_green={:.3} peak={peak:?} {label}{trace}",edges as f64/total as f64);
    }
    assert!(unstable.is_empty(), "Unstable scenes (ppm): {unstable:?}");
}

// Indices on the real folded 3D contour within two log bands of a note.
// The two halves carry the same frequency in opposite stereo directions.
fn probe_indices(hz: f32, len: usize) -> impl Iterator<Item = usize> {
    let index = (hz / 32.).ln() / (18000.0_f32 / 32.).ln() * 128. - 0.5;
    (0..len).filter(move |i| {
        let x = (2. * *i as f32 / (len - 1) as f32 - 1.).abs();
        (127. * x - index).abs() <= 2.
    })
}

fn pixel(coord: [f32; 3], w: u32, h: u32) -> (f32, f32) {
    (
        (coord[0] + 1.) * 0.5 * w as f32,
        (1. - coord[1]) * 0.5 * h as f32,
    )
}

// Look for a local contrast change in an 11x11 patch at the measured
// position. A camera drift alone cannot pass the frozen-pose test.
fn changed(quiet: &[u8], frame: &[u8], w: u32, h: u32, p: (f32, f32)) -> usize {
    let x = p.0.round() as i32;
    let y = p.1.round() as i32;
    let mut count = 0;
    for row in (y - 5).max(0)..(y + 6).min(h as i32) {
        for col in (x - 5).max(0)..(x + 6).min(w as i32) {
            let start = (row as usize * w as usize + col as usize) * 4;
            let delta = (start..start + 3)
                .map(|i| quiet[i].abs_diff(frame[i]))
                .max()
                .unwrap();
            count += usize::from(delta >= 14);
        }
    }
    count
}

const PROBE_RATE: f32 = 48000.;
const PROBE_HOPS: usize = 18;
type LiveSpectrum = ([f32; crate::analysis::BANDS], [u32; crate::analysis::BANDS]);

fn onset_hops(hz: f32) -> Vec<LiveSpectrum> {
    let mut analyzer = Analyzer::new(PROBE_RATE);
    for hop in 1..=96 {
        analyzer.push(&[[0.; 2]; HOP], (hop * HOP) as f64 / PROBE_RATE as f64);
    }
    let mut samples = vec![(analyzer.music.edge, analyzer.music.detail)];
    let mut digest = 14695981039346656037_u64;
    for hop in 0..PROBE_HOPS {
        let signal: [_; HOP] = std::array::from_fn(|j| {
            [0.31 * (TAU * hz * (hop * HOP + j) as f32 / PROBE_RATE).sin(); 2]
        });
        analyzer.push(&signal, ((97 + hop) * HOP) as f64 / PROBE_RATE as f64);
        samples.push((analyzer.music.edge, analyzer.music.detail));
        for level in analyzer.music.spectrum {
            for byte in level.to_le_bytes() {
                digest = (digest ^ u64::from(byte)).wrapping_mul(1099511628211);
            }
        }
    }
    println!("{hz} Hz spectrum_fnv64={digest:016x}");
    samples
}

// Measure only the direct path from audio to pixels. A strong beat cue,
// a moving camera or a read of a future spectrum row cannot pass this test.
#[test]
#[ignore = "First visible response to a new tone in both acts of every Special"]
fn special_onset_pixels() {
    let (width, height) = (800, 500);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let mut frozen = Music::default();
    frozen.rhythm.life = 1.;
    let mut slow = Vec::new();
    for hz in [44., 110., 440., 8000.] {
        let samples = onset_hops(hz);
        for kind in special_studies() {
            for age in [6.5, 19.] {
                frozen.journey.special = Some(special::Cue {
                    age,
                    ..full_special(kind)
                });
                let mut draw = |hop: usize| {
                    (frozen.edge, frozen.detail) = samples[hop];
                    renderer.draw(
                        Frame {
                            time: age,
                            width,
                            height,
                            style: Style::default(),
                            target: &target,
                        },
                        |m| m.update_from(&frozen),
                    );
                    renderer.readback(&texture)
                };
                let quiet = draw(0);
                assert!(quiet == draw(0), "moving baseline in {kind:?}");
                // Require 25 distinct pixels to change by at least eight
                // code values. Four 256-sample hops span 21.33 ms at 48 kHz.
                let first = (1..=PROBE_HOPS).find(|&hop| {
                    draw(hop)
                        .chunks_exact(4)
                        .zip(quiet.chunks_exact(4))
                        .filter(|(a, b)| (0..3).any(|k| a[k].abs_diff(b[k]) >= 8))
                        .nth(24)
                        .is_some()
                });
                println!("{kind:?} age={age} hz={hz} first_visible_hop={first:?}");
                if !matches!(first, Some(1..=4)) {
                    slow.push((kind, age, hz, first));
                }
            }
        }
    }
    assert!(slow.is_empty(), "late spectrum responses {slow:?}");
}

#[test]
#[ignore = "Metal readback at individual analysis hops"]
fn onset_pixels() {
    // Vary *only* the direct frequency data. Hold the camera, journey, beat,
    // history, envelope and particle clocks still. This deliberately excludes
    // any apparent response from the animation alone. Times are audio sample
    // counts at the analysis boundary, never wall-clock or display latency.
    let (w, h) = (1440, 900);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut frozen = Music::default();
    frozen.rhythm.life = 1.;
    frozen.rhythm.travel = 10.31;
    frozen.journey.pitch = 0.5;
    let first = option("FIRST", 0);
    let count = option("VARIANTS", WORLDS);
    let mut bad = 0;
    // Also probe the live edge halfway through each kind of flight.
    let flights = [(5, 72), (4, 23), (55, 12), (5, 22), (7, 12)];
    for hz in [44.0_f32, 110., 440., 8000.] {
        let samples = onset_hops(hz);
        let settled = (first..first + count).map(|id| (id, id));
        let probes = settled
            .chain(flights)
            .map(|pair| (pair, false))
            .chain([((80, 80), true)]);
        for ((id, next), diving) in probes {
            frozen.journey.descent = if diving {
                crate::choreography::Descent::midpoint(0.5)
            } else {
                Default::default()
            };
            frozen.journey.current = id as u32;
            frozen.journey.next = next as u32;
            frozen.journey.mix = if id == next { 0. } else { 0.5 };
            frozen.journey.flight = crate::choreography::Flight::directed(id as u32, next as u32);
            let mut render = |hop: usize| {
                frozen.edge = samples[hop].0;
                frozen.detail = samples[hop].1;
                renderer.draw(
                    Frame {
                        time: 0.,
                        style,
                        target: &target,
                        width: w,
                        height: h,
                    },
                    |m| m.update_from(&frozen),
                );
                let pos = renderer
                    .visual
                    .live_contour(&renderer.device, &renderer.queue);
                (pos, renderer.readback(&texture))
            };
            let (reference, quiet) = render(0);
            let (same, repeat) = render(0);
            assert_eq!(same, reference);
            assert!(quiet == repeat);
            let mut rise = [0.0_f32; PROBE_HOPS];
            for hop in 1..=PROBE_HOPS {
                let (nodes, frame) = render(hop);
                for i in probe_indices(hz, nodes.len()) {
                    let p = pixel(nodes[i], w, h);
                    let rest = pixel(reference[i], w, h);
                    if changed(&quiet, &frame, w, h, p) >= 5 && nodes[i][2] > 0.02 {
                        rise[hop - 1] = rise[hop - 1].max((p.0 - rest.0).hypot(p.1 - rest.1));
                    }
                }
            }
            let peak = rise.iter().copied().fold(0.0_f32, f32::max);
            let elapsed = |px| {
                rise.iter()
                    .position(|d| *d >= px)
                    .map_or(f32::INFINITY, |i| {
                        1000. * ((i + 1) * HOP) as f32 / PROBE_RATE
                    })
            };
            let first = elapsed(3.);
            let half = elapsed(0.5 * peak);
            let pass = peak >= 9. && first <= 21.34 && half <= 48.01;
            bad += usize::from(!pass);
            println!("world={id} to={next} dive={diving} hz={hz} peak_px={peak:.1} first_3px_ms={first:.2} half_peak_ms={half:.2} pass={pass}");
        }
    }
    assert_eq!(bad, 0);
}

/// Real-time companion to onset_pixels. The onset advances by an odd sample
/// count relative to both the 256-sample hop and the 800-sample frame clock.
/// Capture the completion timestamp *before* copying the texture back to check
/// the analyzed band and the visible patch at its true 3D location. The real
/// renderer moves freely, so only onset_pixels isolates displacement. No
/// playback device, compositor, scanout or speaker is in this loop.
#[test]
#[ignore = "Wall-clock latency with an independent producer and Metal readback"]
fn event_to_frame() {
    const RATE: usize = 48000;
    const COUNT: usize = 48;
    const INTERVAL: usize = 20123;
    const FIRST: usize = RATE / 2;
    const NOTES: [f32; 4] = [44., 440., 110., 8000.];
    let (w, h) = (option("WIDTH", 3420) as u32, option("HEIGHT", 2146) as u32);
    // Match the paced test's opening by default. A fresh app launch can
    // otherwise give two timing runs different models for the same cue.
    let input = Arc::new(make_input_at(None, option("OPENING", 0) as u32));
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let hz = |i: usize| NOTES[i % NOTES.len()];
    let sender = input.clone();
    let start = Instant::now();
    let producer = thread::spawn(move || {
        for pos in (0..FIRST + COUNT * INTERVAL).step_by(HOP) {
            let block: [_; HOP] = std::array::from_fn(|i| {
                let Some(index) = (pos + i).checked_sub(FIRST) else {
                    return [0.; 2];
                };
                let t = (index % INTERVAL) as f32 / RATE as f32;
                let fall = 1. - ramp(0.07, 0.1, t);
                [0.31 * fall * (TAU * hz(index / INTERVAL) * t).sin(); 2]
            });
            let end = (pos + HOP) as f64 / RATE as f64;
            thread::sleep(Duration::from_secs_f64(end).saturating_sub(start.elapsed()));
            unsafe {
                tide_push(&sender, block.as_ptr(), HOP, RATE as u32, end);
            }
        }
    });
    let mut measurements = Vec::with_capacity(COUNT);
    let mut rest: Option<(Vec<[f32; 3]>, Vec<u8>)> = None;
    let mut frame = 0;
    while measurements.len() < COUNT {
        let index = measurements.len();
        let onset = (FIRST + index * INTERVAL) as f64 / RATE as f64;
        // Keep the strip under measurement visible. The alternate shapes
        // have different coordinates and their own attack probes in
        // instrument_pitch. Preserve live history and late sampling here.
        let meter = renderer.draw_live(
            &input,
            Frame {
                time: 0.,
                style,
                target: &target,
                width: w,
                height: h,
            },
            |m| m.journey.instrument = Cue::default(),
        );
        renderer.device.poll(wgpu::Maintain::Wait);
        let completed = start.elapsed().as_secs_f64();
        let contour = || {
            renderer
                .visual
                .live_contour(&renderer.device, &renderer.queue)
        };
        if rest.is_none() && (onset - 0.055..onset).contains(&meter.stamp) {
            rest = Some((contour(), renderer.readback(&texture)));
        } else if meter.stamp > onset {
            let (base, quiet) = rest.as_ref().expect("missed pre-onset frame");
            let nodes = contour();
            // A pixel change alone could reflect ongoing motion. Check the
            // level of the specific incoming frequency in the GPU strip too.
            let lifted = |i: &usize| nodes[*i][2] > base[*i][2] + 0.075;
            let mut patches = probe_indices(hz(index), nodes.len())
                .filter(lifted)
                .peekable();
            let contrast = if patches.peek().is_some() {
                let image = renderer.readback(&texture);
                patches
                    .map(|i| changed(quiet, &image, w, h, pixel(nodes[i], w, h)))
                    .max()
                    .unwrap_or(0)
            } else {
                0
            };
            if contrast >= 5 {
                let latency = (completed - onset) * 1000.;
                println!(
                    "event={index} hz={} input_ms={:.2} completion_ms={latency:.2} changed_pixels={contrast}",
                    hz(index),
                    (meter.stamp - onset) * 1000.
                );
                measurements.push(latency);
                rest = None;
            }
        }
        assert!(completed < onset + 0.20, "missed note {index}");
        frame += 1;
        let deadline = Duration::from_secs_f64(frame as f64 / FPS as f64);
        thread::sleep(deadline.saturating_sub(start.elapsed()));
    }
    producer.join().unwrap();
    let dropped = tide_meter(&input).dropped;
    println!(
        "{w}x{h} events={COUNT} drops={dropped} onset_to_frame_ms median={:.2} p95={:.2} max={:.2}",
        percentile(&mut measurements, 0.5),
        percentile(&mut measurements, 0.95),
        percentile(&mut measurements, 1.)
    );
    assert_eq!(dropped, 0);
}

fn full_groove(stamp: f64) -> bool {
    (10.0..24.0).contains(&stamp) || (34.0..48.0).contains(&stamp) || (70.0..88.0).contains(&stamp)
}

#[test]
#[ignore = "Offline evaluation of the entire original studio score"]
fn afterimage_track() {
    let pcm = composition::afterimage();
    let mut a = Analyzer::new(48000.);
    let mut power = 0.0;
    let mut peak = 0.0f32;
    let mut seen = [false; WORLDS];
    let mut timed = 0;
    let mut accurate = 0;
    let mut locked = 0;
    let mut step = 0;
    let mut worst = 0.0f32;
    let mut times = Vec::new();
    for (index, chunk) in pcm.chunks_exact(HOP).enumerate() {
        let stamp = ((index + 1) * HOP) as f64 / 48000.;
        for s in chunk {
            for x in s {
                power += (*x as f64).powi(2);
                peak = peak.max(x.abs());
            }
        }
        a.push(chunk, stamp);
        let r = a.music.rhythm;
        let j = a.music.journey;
        seen[j.current as usize] = true;
        times.push(a.music.meter.analysis_us as f64);
        worst = worst.max(a.music.meter.analysis_us);
        if full_groove(stamp) {
            timed += 1;
            if r.lock > 0.5 {
                locked += 1;
                if (r.bpm - 120.).abs() < 3. {
                    accurate += 1;
                }
            }
        }
        if stamp >= step as f64 {
            println!("t={step:02} bpm={:5.1} lock={:.2} repeat={:.2} sub={:.2} snap={:.2} width={:.2} world={} -> {} blend={:.2}",r.bpm,r.lock,r.pattern,r.sub,r.snap,r.width,j.current,j.next,j.mix);
            step += 2;
        }
    }
    let rms = (power / (pcm.len() * 2) as f64).sqrt();
    let count = seen.iter().filter(|v| **v).count();
    println!("96s stereo rms={rms:.4} peak={peak:.4} distinct_worlds={count} in time {accurate} locked {locked} total full-groove hops {timed}");
    println!(
        "analysis microseconds median={:.2} p95={:.2} p99={:.2} max={worst:.2}",
        percentile(&mut times, 0.5),
        percentile(&mut times, 0.95),
        percentile(&mut times, 0.99)
    );
    assert!(rms > 0.06 && peak <= 0.92);
    // Include the opening and let each scene settle before the next cue.
    assert!((3..=5).contains(&count));
    assert!(accurate as f32 / timed as f32 > 0.85);
}

#[test]
#[ignore = "Repeat the same piece with different mix levels and stereo relationships"]
fn afterimage_dynamics() {
    let pcm = composition::afterimage();
    // Input gain is applied to the original PCM, before any analysis or
    // normalization. No gain, BPM or arrangement metadata reaches the engine.
    for (mode, db) in [
        ("stereo", 0.),
        ("stereo", -12.),
        ("stereo", -24.),
        ("stereo", -36.),
        ("stereo", -48.),
        ("mono", 0.),
        ("antiphase", 0.),
        ("limited", 0.),
    ] {
        let gain = 10f32.powf(db / 20.);
        let mut analyzer = Analyzer::new(48000.);
        let (mut hits, mut locked, mut count) = (0, 0, 0);
        let mut seen = [false; WORLDS];
        let mut life = 0.;
        for (index, chunk) in pcm.chunks_exact(HOP).enumerate() {
            let stamp = ((index + 1) * HOP) as f64 / 48000.;
            let block: [_; HOP] = std::array::from_fn(|i| {
                let [l, r] = chunk[i];
                let mid = (l + r) * 0.5;
                match mode {
                    "mono" => [mid, mid],
                    "antiphase" => [mid, -mid],
                    "limited" => [(l * 5.).tanh() * 0.51, (r * 5.).tanh() * 0.51],
                    _ => [l * gain, r * gain],
                }
            });
            analyzer.push(&block, stamp);
            let m = &analyzer.music;
            seen[m.journey.current as usize] = true;
            hits += i32::from(m.journey.ripples[0] == 0.);
            if full_groove(stamp) {
                count += 1;
                life += m.rhythm.life;
                locked += i32::from(m.rhythm.lock > 0.5 && (m.rhythm.bpm - 120.).abs() < 3.);
            }
        }
        let fraction = locked as f32 / count as f32;
        println!(
            "{mode} gain_db={db} worlds={} launches={hits} life={:.3} on_grid={:.2}%",
            seen.iter().filter(|v| **v).count(),
            life / count as f32,
            100. * fraction
        );
        assert!(fraction > 0.85);
        if db >= -24. {
            assert!((3..=5).contains(&seen.iter().filter(|v| **v).count()));
        }
    }
}

/// Draw each directed pair once per bridge at its midpoint. Keep the note
/// and time fixed. Rotate the bridge order so the first draw after changing
/// pipelines is not always charged to the same bridge. These samples can
/// screen for expensive pairs, but are too few to estimate a tail per pair.
fn screen_pairs(renderer: &mut Renderer, frame: Frame<'_>, snapshot: &Music) -> Vec<(u32, u32)> {
    let count = WORLDS * (WORLDS - 1);
    let mut ranking = Vec::with_capacity(count);
    let mut all = Vec::with_capacity(count * CROSSINGS);
    for step in 1..WORLDS {
        for from in 0..WORLDS {
            let to = (from + step) % WORLDS;
            let pair = (from as u32, to as u32);
            let mut times = [0.; CROSSINGS];
            for (i, ms) in times.iter_mut().enumerate() {
                let bridge = (from + i) % CROSSINGS;
                let start = Instant::now();
                renderer.draw(Frame { ..frame }, |m| {
                    m.update_from(snapshot);
                    let j = &mut m.journey;
                    j.descent = Default::default();
                    j.current = pair.0;
                    j.next = pair.1;
                    j.mix = 0.5;
                    j.appearance = [pair.0 % 3, pair.1 % 3];
                    j.first_shape = [0; 2];
                    j.bridge = [bridge as f32, if from < to { 0.71 } else { -0.63 }];
                });
                renderer.device.poll(wgpu::Maintain::Wait);
                *ms = start.elapsed().as_secs_f64() * 1000.;
                assert_eq!(renderer.displayed_scenes(), [pair.0, pair.1]);
            }
            all.extend_from_slice(&times);
            times.sort_unstable_by(f64::total_cmp);
            let median = (times[(CROSSINGS - 1) / 2] + times[CROSSINGS / 2]) * 0.5;
            ranking.push((median, pair));
        }
        if step % 8 == 0 {
            println!("Midpoint sweep {}/{} pairs", ranking.len(), count);
        }
    }
    assert_eq!(ranking.len(), count);
    assert_eq!(all.len(), count * CROSSINGS);
    ranking.sort_unstable_by(|a, b| b.0.total_cmp(&a.0));
    println!(
        "{}x{} pairs={} bridges={} frames={} p50={:.3} p95={:.3} p99={:.3} max={:.3} ms over_budget={}",
        frame.width, frame.height, count, CROSSINGS, all.len(),
        percentile(&mut all, 0.50), percentile(&mut all, 0.95),
        percentile(&mut all, 0.99), percentile(&mut all, 1.),
        all.iter().filter(|&&ms| ms > 1000. / 60.).count()
    );
    println!("Replaying the eight pairs with highest median costs on the moving score");
    ranking.into_iter().take(8).map(|(_, pair)| pair).collect()
}

/// Unpaced pass-cost comparison. No file I/O or texture readback inside the run.
#[test]
#[ignore = "Metal profiling at fixed backing resolution"]
fn scene_cost() {
    let (w, h) = (option("WIDTH", 3420) as u32, option("HEIGHT", 2146) as u32);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut a = Analyzer::new(48000.);
    let length = option("COUNT", 72);
    let special_start = option("COST_SPECIAL_AGE", 6) as f32;
    let mut i = 460800;
    let mut t = 24.;
    let first = option("FIRST", 0) as u32;
    let worlds = option("VARIANTS", WORLDS).max(1) as u32;
    let crossing = option("PASSAGE", CROSSINGS);
    let instrument = held_instrument();
    // COST_FADES without a name covers the entire deck on one adapter.
    // Four warmup frames stay outside the measured interval for every pass.
    let fades = option("COST_FADES", 0) == 1;
    let mut studies = Vec::new();
    if let Some(route) = special_route().or_else(|| fades.then(|| Special::ALL.to_vec())) {
        assert!(instrument.is_none(), "Choose one study at a time");
        // The regular per-stage counters span passes a Special skips.
        // Measure fenced time for the entire submitted frame.
        renderer.visual.counters = None;
        for kind in route {
            let cue = special::Cue {
                variation: (option("EDITION", 0) % 96) as u8,
                ..full_special(kind)
            };
            let hold = (0..length + 4)
                .map(|tick| special::Cue {
                    age: special_start + tick as f32 / FPS as f32,
                    ..cue
                })
                .collect();
            if fades {
                let [enter, leave] = special::fades(cue, 1. / FPS as f32);
                studies.extend([("enter", enter), ("hold", hold), ("leave", leave)]);
            } else {
                studies.push(("hold", hold));
            }
        }
    }
    // Exercise each shader against the same heavy passage. Analyze the
    // preroll once. Neither synthesis nor readback belongs in these timings.
    let exhaustive = option("COST_PAIRS", 0) == 1;
    let descent = option("COST_DESCENT", 0) == 1;
    let common = if exhaustive || option("COST_SOURCE", 0) == 1 {
        let mut take = Vec::new();
        let mut listener = Analyzer::new(48000.);
        let pcm = composition::afterimage();
        let intro = 34 * FPS;
        for (n, block) in pcm
            .chunks_exact(PER_FRAME)
            .take(intro + length.min(240) + 4)
            .enumerate()
        {
            listener.push(block, (n + 1) as f64 / FPS as f64);
            if n >= intro {
                take.push(listener.music.clone());
            }
        }
        println!(
            "Shared 120 BPM full mix, {} cached analysis frames from t=34s",
            take.len()
        );
        take
    } else {
        vec![]
    };
    let cases: Vec<_> = if !studies.is_empty() {
        vec![(first, first); studies.len()]
    } else if exhaustive {
        let attack = &common[2];
        screen_pairs(
            &mut renderer,
            Frame {
                time: attack.meter.stamp as f32,
                style,
                target: &target,
                width: w,
                height: h,
            },
            attack,
        )
    } else if let Some(ids) = scene_route("COST_ROUTE") {
        // Replay specific pairs seen in the paced test's slow-frame trace.
        // Repeat an ID to measure the settled scene with no second backdrop.
        assert!(ids.len() >= 2);
        ids.windows(2).map(|p| (p[0], p[1])).collect()
    } else {
        (0..worlds * 2)
            .map(|label| {
                let current = first + label % worlds;
                let next = if label < worlds {
                    current
                } else {
                    first + (label + 1) % worlds
                };
                (current, next)
            })
            .collect()
    };
    for (study, (current, next)) in cases.into_iter().enumerate() {
        let special = studies.get(study);
        if let Some((phase, cues)) = special {
            println!("Special {:?} {phase}", cues[0].kind);
        }
        let mut times = Vec::with_capacity(length);
        let mut spans = Vec::new();
        for tick in 0..length + 4 {
            let snapshot = if common.is_empty() {
                let signal: [_; PER_FRAME] = std::array::from_fn(|j| score(j + i));
                // The diagnostic score stops at 32s. Longer sweeps must
                // keep feeding real samples to every scene and transition.
                i += PER_FRAME;
                if i >= 31 * 48000 {
                    i = 10 * 48000;
                }
                t += 1. / 60.;
                a.push(&signal, t as f64);
                &a.music
            } else {
                let m = &common[tick % common.len()];
                t = m.meter.stamp as f32;
                m
            };
            let mix = if current == next {
                0.
            } else {
                0.52 + 0.22 * (tick as f32 * 0.062).sin()
            };
            let start = Instant::now();
            renderer.draw(
                Frame {
                    time: t,
                    style,
                    target: &target,
                    width: w,
                    height: h,
                },
                |m| {
                    m.update_from(snapshot);
                    m.journey.current = current;
                    m.journey.next = next;
                    m.journey.mix = mix;
                    m.journey.special = special.map(|(_, cues)| {
                        // Evenly span the fade, whatever sample count the
                        // caller chose. Hold studies use one tick per frame.
                        cues[tick * (cues.len() - 1) / (length + 3)]
                    });
                    if let Some(cue) = instrument {
                        m.journey.instrument = cue;
                    }
                    m.journey.descent = if descent {
                        crate::choreography::Descent::midpoint((tick % FPS) as f32 / FPS as f32)
                    } else {
                        Default::default()
                    };
                    m.journey.flight = crate::choreography::Flight::directed(current, next);
                    if crossing < CROSSINGS {
                        m.journey.bridge = [crossing as f32, 0.71];
                    }
                },
            );
            renderer.device.poll(wgpu::Maintain::Wait);
            if tick >= 4 {
                times.push(start.elapsed().as_secs_f64() * 1000.);
                if let Some(counters) = &renderer.visual.counters {
                    spans.push(counters.times(&renderer.device, &renderer.queue));
                }
            }
        }
        if !spans.is_empty() {
            print!("stage {current} {next}");
            for i in 0..spans[0].len() {
                let mut sample: Vec<_> = spans.iter().map(|p| p[i]).collect();
                print!(" {:.3}", percentile(&mut sample, 0.5));
            }
            println!();
        }
        println!(
            "{} to {} at {w}x{h} ms median {:.2} p95 {:.2} p99 {:.2} max {:.2} over_budget={} over25={}",
            current,
            next,
            percentile(&mut times, 0.5),
            percentile(&mut times, 0.95),
            percentile(&mut times, 0.99),
            percentile(&mut times, 1.),
            times.iter().filter(|&&ms| ms > 1000. / 60.).count(),
            times.iter().filter(|&&ms| ms > 25.).count()
        );
    }
}

#[test]
#[ignore = "Complete Heliotrope composition through the production analyzer"]
fn song_phrases() {
    let pcm = composition::heliotrope::mix();
    let mut a = Analyzer::new(48000.);
    let mut rms = 0.;
    let mut peak = 0.0_f32;
    let mut singing = Vec::new();
    let mut instrumental = Vec::new();
    let mut costs = Vec::new();
    let mut at = 1;
    let mut in_time = 0;
    let mut count = 0;
    for (i, chunk) in pcm.chunks_exact(HOP).enumerate() {
        let t = ((i + 1) * HOP) as f64 / 48000.;
        for &x in chunk.iter().flatten() {
            rms += (x * x) as f64;
            peak = peak.max(x.abs());
        }
        a.push(chunk, t);
        let v = a.music.voice;
        let r = a.music.rhythm;
        costs.push(a.music.meter.analysis_us as f64);
        if (25.0..39.0).contains(&t) {
            instrumental.push(v.presence as f64);
        }
        if (1.0..21.0).contains(&t) || (41.0..87.0).contains(&t) {
            singing.push(v.presence as f64);
        }
        if (30.0..40.0).contains(&t) || (68.0..85.0).contains(&t) {
            count += 1;
            if r.lock > 0.5 && (r.bpm - 90.).abs() < 3. {
                in_time += 1;
            }
        }
        if t >= at as f64 {
            let j = a.music.journey;
            println!("t={t:.1} lead_hz={:.1} voice={:.3} pitch={:.2} open={:.2} vib={:.2} bpm={:.2} lock={:.2} sub={:.2} scene={}->{}",v.hz,v.presence,v.register,v.opening,v.vibrato,r.bpm,r.lock,r.sub,j.current,j.next);
            at += 1;
        }
    }
    let vocal = singing.iter().sum::<f64>() / singing.len() as f64;
    let plain = instrumental.iter().sum::<f64>() / instrumental.len() as f64;
    let rms = (rms / (pcm.len() * 2) as f64).sqrt();
    println!("Heliotrope: 96s RMS={rms:.4} peak={peak:.4} main voice={vocal:.4} instrumental={plain:.4} timed {in_time} of {count}");
    println!(
        "analysis_us median={:.2} p95={:.2} p99={:.2}",
        percentile(&mut costs, 0.5),
        percentile(&mut costs, 0.95),
        percentile(&mut costs, 0.99)
    );
    assert!(rms > 0.067 && peak <= 0.91);
    assert!(vocal > plain + 0.19 && plain < 0.21);
    if let Ok(path) = std::env::var("STUDIO_MIX") {
        std::fs::write(path, bytemuck::cast_slice(&pcm)).unwrap();
    }
}

// Reproducible listening checks using different arrangements and changing
// metres. The score and its annotations never enter the engine.
const RETURNS: [(f64, f64); 4] = [(76., 60.), (92., 44.), (108., 76.), (124., 60.)];

#[test]
#[ignore = "Trace performance-level decisions through three complete compositions"]
fn arrangement_lab() {
    for (index, generate) in [
        (1, composition::afterimage as fn() -> Vec<[f32; 2]>),
        (2, composition::heliotrope::mix),
        (3, composition::glasshouse::mix),
    ] {
        let pcm = generate();
        let mut a = Analyzer::new(48000.);
        let mut prev = 0;
        let mut old = 0;
        let mut seen = vec![0u32];
        let mut ticks = 0;
        let mut beat = 0;
        let mut rounds = 0;
        let mut entry = 0.;
        let mut amps = 0.;
        let mut peak = 0.0_f32;
        let mut input = Vec::new();
        let mut us = Vec::new();
        let mut timing = BarStats::default();
        let mut returns = Vec::new();
        let mut previous = 0.;
        let mut phrases = Vec::new();
        let mut active = 0;
        let mut full_since = 0.;
        let mut last_cue = Cue::default();
        let mut q = 0.;
        for (i, block) in pcm.chunks_exact(HOP).enumerate() {
            let t = ((i + 1) * HOP) as f64 / 48000.;
            for &x in block.iter().flatten() {
                amps += f64::from(x * x);
                peak = peak.max(x.abs());
            }
            a.push(block, t);
            let m = &a.music;
            let r = m.rhythm;
            let j = m.journey;
            let h = m.harmony;
            let v = m.voice;
            let g = r.groove;
            us.push(m.meter.analysis_us as f64);
            assert!(j.current < WORLDS as u32 && j.next < WORLDS as u32);
            assert!(j.mix >= 0. && j.mix <= 1.);
            let cue = j.instrument.visible(1., j.mix);
            assert!((cue.amount - last_cue.amount).abs() < 0.021);
            if cue.amount == 1. {
                active += 1;
                if last_cue.amount < 1. {
                    assert_ne!(phrases.last(), Some(&cue.design));
                    phrases.push(cue.design);
                    full_since = t;
                    println!("scope={index} t={t:.3} {:?} over {}", cue.design, j.current);
                }
            } else if last_cue.amount == 1. {
                let held = t - full_since;
                println!("held={index} t={t:.3} {:?} for {held:.3}s", last_cue.design);
                // The final sound can die away at any point. No new
                // backdrop should cut an instrument down to a flash.
                if j.current != j.next {
                    let limit = if phrases.len() == 1 { 10. } else { 12. };
                    assert!(held + 0.03 >= limit, "Abbreviated entrance {held:.3}s");
                }
            }
            last_cue = cue;
            if g.boundary {
                beat += 1;
                if g.index == 0 {
                    rounds += 1;
                }
            }
            if let Some((scene, lag)) = j.recalled {
                println!(
                    "return at={t:.2} lag={lag:.2} from={} towards={scene}",
                    j.current
                );
                returns.push((t, lag));
            }
            if j.next != prev {
                let age = t - entry;
                println!("go={index} t={t:.3} to={} from={} elapsed={age:.2} bpm={:.1} lock={:.2} beat={}/{} phase={:.3} cycle={:.2} change={:.2} drop={:.2} lead={:.2} sing={:.2} bridge={:.0}",j.next,j.current,r.bpm,r.lock,g.index,g.beats,r.phase,g.certainty,h.change,r.dynamics.drop,v.lead,v.presence,j.bridge[0]);
                prev = j.next;
                entry = t;
            }
            if j.current != old {
                assert!(seen.iter().rev().take(2).all(|&k| k != j.current));
                seen.push(j.current);
                old = j.current;
                assert!(j.mix < 0.02);
                previous = 0.;
            }
            assert!(j.mix + 0.0001 >= previous);
            previous = j.mix;
            if index == 3 {
                timing.observe(t, 1., r);
            }
            if t >= 0.25 * ticks as f64 {
                let end = (i + 1) * HOP;
                let slice = &pcm[end.saturating_sub(12000)..end];
                let rms = (slice.iter().flatten().map(|x| x * x).sum::<f32>()
                    / (slice.len() * 2) as f32)
                    .sqrt();
                q = 0.903 * q + 0.097 * h.quality;
                println!("arr={index} t={t:.2} current={} next={} bpm={:.1} phase={:.3} lock={:.2} gp={} down={} cert={:.2} swing={:.2} sync={:.2} rms={:.3} power={:.2} level={:.2} swell={:.2} drop={:.2} low={:.2} body={:.2} air={:.2} kick={:.2} snare={:.2} hat={:.2} stereo={:.2} turn={:.2} tonal={:.2} quality={:.2} color={q:.2} tension={:.2} lead={:.2} voice={:.2} phrase={:.2} pitch={:.2} hue={:.2} drive={:.2} novelty={:.2} recall={:.2}",j.current,j.next,r.bpm,r.phase,r.lock,g.beats,g.index,g.certainty,g.swing,g.syncopation,rms,m.meter.energy,r.dynamics.level,r.dynamics.swell,r.dynamics.drop,r.sub,r.body,r.air,r.percussion[0],r.percussion[1],r.percussion[2],r.width,r.turn,h.tonal,h.quality,h.tension,v.lead,v.presence,v.phrase,j.pitch,j.climate[0],j.climate[1],j.climate[2],j.climate[3]);
                ticks += 1;
                if rms > 0.002 {
                    input.push(rms);
                }
            }
        }
        let mut keys = seen.clone();
        keys.sort_unstable();
        keys.dedup();
        let rms = (amps / (pcm.len() * 2) as f64).sqrt();
        println!("score={index} sec={} rms={rms:.4} peak={peak:.4} voiced={} beats={beat} bars={rounds} {} unique={} program={seen:?} us50={:.2} us99={:.2}",pcm.len()/48000,input.len(),timing.summary(),keys.len(),percentile(&mut us,0.5),percentile(&mut us,0.99));
        let share = (active * HOP) as f32 / pcm.len() as f32;
        println!("foreground={index} share={share:.3} phrases={phrases:?}");
        assert!((0.2..0.7).contains(&share));
        assert!(phrases.len() >= 3);
        assert!(rms > 0.056 && peak <= 0.941);
        if index == 3 {
            assert!(timing.lock * 10 > timing.count * 9);
            assert!(timing.aligned * 4 > timing.count * 3);
            for (start, lag) in RETURNS {
                assert!(
                    returns.iter().any(|&(when, gap)| when > start
                        && when < start + 5.2
                        && (f64::from(gap) - lag).abs() < 0.2),
                    "{returns:?}"
                );
            }
            if let Ok(path) = std::env::var("GLASSHOUSE_MIX") {
                std::fs::write(path, bytemuck::cast_slice(&pcm)).unwrap();
            }
        }
    }
}

/// Known steady windows in the third composition. Both signatures last
/// exactly two seconds per bar. Exclude the transitions from this count.
#[derive(Default)]
struct BarStats {
    count: usize,
    lock: usize,
    grouped: usize,
    reliable: usize,
    aligned: usize,
    position: usize,
}
impl BarStats {
    fn observe(&mut self, t: f64, speed: f64, r: crate::rhythm::Rhythm) {
        let trio = (20.0..31.).contains(&t) || (81.0..91.7).contains(&t);
        let four = (52.0..63.74).contains(&t) || (97.0..107.8).contains(&t);
        if !trio && !four {
            return;
        }
        let beats = if trio { 3 } else { 4 };
        let n = f64::from(beats);
        let bpm = 30. * n * speed;
        let g = r.groove;
        let in_bar = t.rem_euclid(2.) * n / 2.;
        let delta = f64::from(r.phase) + f64::from(g.index) - in_bar;
        let error = ((delta + 0.5 * n).rem_euclid(n) - 0.5 * n).abs();
        let good = g.beats == beats;
        let trust = g.certainty > 0.38;
        self.count += 1;
        self.lock += usize::from(r.lock > 0.5 && (f64::from(r.bpm) - bpm).abs() < 3.);
        self.grouped += usize::from(good && trust);
        self.reliable += usize::from(trust);
        self.aligned += usize::from(good && trust && error < 0.125);
        self.position += usize::from(good && error < 0.125);
    }
    fn summary(&self) -> String {
        if self.count == 0 {
            return String::new();
        }
        format!(
            "clock={}/{} grouped={}/{} aligned={}/{} onbar={}",
            self.lock,
            self.count,
            self.grouped,
            self.count,
            self.aligned,
            self.reliable,
            self.position
        )
    }
}

#[test]
#[ignore = "Resample a performance at different speeds and pitches, sample rates, offsets and levels"]
fn tempo_changes() {
    let pcm = composition::glasshouse::mix();
    let mut all = BarStats::default();
    let mut found = 0;
    let mut unexpected = 0;
    for (trial, speed) in [
        0.819, 0.88, 0.929, 0.973, 1., 1.044, 1.079, 1.129, 1.207, 1.31,
    ]
    .into_iter()
    .enumerate()
    {
        let rate = [44100., 48000., 96000., 48000.][trial % 4];
        let gain = 10f32.powf(-[0., 0.6, 1.2, 0.1, 1.8][trial % 5]);
        let mut a = Analyzer::new(rate as f32);
        let mut timing = BarStats::default();
        let skip = (trial * 24313 + 317) % 207799;
        let mut data = [[0f32; 2]; HOP];
        let mut i = 0;
        let mut hits = [false; RETURNS.len()];
        while (i + HOP) as f64 * speed / rate + (skip + 2) as f64 / 48000.
            < pcm.len() as f64 / 48000.
        {
            for sample in data.iter_mut() {
                let pos = skip as f64 + i as f64 * (48000. * speed / rate);
                let k = pos as usize;
                let frac = pos.fract() as f32;
                for (c, p) in sample.iter_mut().enumerate() {
                    *p = gain * (pcm[k][c] * (1. - frac) + pcm[k + 1][c] * frac);
                }
                i += 1;
            }
            let t = i as f64 / rate;
            a.push(&data, t);
            let pos = t * speed + skip as f64 / 48000.;
            if let Some((_, lag)) = a.music.journey.recalled {
                let offset = speed * f64::from(lag);
                let mut matched = false;
                for (k, (when, gap)) in RETURNS.into_iter().enumerate() {
                    if (offset - gap).abs() < 0.33 && pos >= when && pos < when + 6. && !hits[k] {
                        matched = true;
                        hits[k] = true;
                    }
                }
                println!("theme speed={speed} pos={pos:.2} offset={offset:.2} match={matched}");
                found += usize::from(matched);
                unexpected += usize::from(!matched);
            }
            timing.observe(pos, speed, a.music.rhythm);
            all.observe(pos, speed, a.music.rhythm);
        }
        assert!(timing.lock * 10 > timing.count * 9);
        println!(
            "speed={speed} rate={rate} gain={gain:.4} {}",
            timing.summary()
        );
    }
    println!(
        "speed=combined {} themes={found}/40 others={unexpected}",
        all.summary()
    );
    assert!(found >= 36 && unexpected <= 2);
    assert!(all.aligned * 100 > all.count * 62);
    assert!(all.aligned * 100 > all.reliable * 85);
    assert!(all.position * 100 > all.count * 80);
}

#[test]
#[ignore = "Measure initialization and the first completed offscreen Metal frame"]
fn first_light() {
    let start = Instant::now();
    let mut r = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let pipelines = start.elapsed().as_secs_f64();
    let (width, height) = (3420, 2146);
    let texture = r.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    r.draw(
        Frame {
            time: 0.,
            style,
            target: &target,
            width,
            height,
        },
        |_| {},
    );
    r.device.poll(wgpu::Maintain::Wait);
    let complete = start.elapsed().as_secs_f64();
    println!(
        "engine_ms={:.3} first_frame_ms={:.3} total_ms={:.3}",
        pipelines * 1000.,
        (complete - pipelines) * 1000.,
        complete * 1000.
    );
}

#[test]
#[ignore = "Continuity at whole, swung, bar and nested zoom cycle boundaries"]
fn clock_seams() {
    let start = option("FIRST", 0);
    let count = option("VARIANTS", WORLDS - start);
    check_seams((start..start + count).map(|id| (id, None)));
}

#[test]
#[ignore = "Specials crossing the beat and spectrum history boundaries"]
fn special_clock_seams() {
    // Sample both acts. The wall of sets, the press and the acrobat
    // change which parts of the spectrum they display as they unfold.
    check_seams(special_studies().flat_map(|kind| {
        [6.5, 19.].map(|age| {
            (
                0,
                Some(special::Cue {
                    age,
                    ..full_special(kind)
                }),
            )
        })
    }));
}

fn check_seams(shots: impl Iterator<Item = (usize, Option<special::Cue>)>) {
    // Same held musical snapshot on either side of each clock boundary.
    // A minute phase step must not jump to a completely different picture.
    let mut analyzer = Analyzer::new(48000.);
    for n in 0..674 {
        let input: [_; PER_FRAME] = std::array::from_fn(|j| score(n * PER_FRAME + j));
        analyzer.push(&input, (n + 1) as f64 / 60.);
    }
    let mut sample = analyzer.music;
    sample.journey.mix = 0.;
    sample.journey.instrument = held_instrument().unwrap_or_default();
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let (width, height) = (704, 440);
    let pixels = (width * height) as f64;
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut bad = vec![];
    for (id, special) in shots {
        sample.journey.special = special;
        let label = match special {
            Some(cue) => format!("special={:?} at {}s", cue.kind, cue.age),
            None => format!("scene={id}"),
        };
        sample.journey.current = id as u32;
        sample.journey.next = id as u32;
        let travel = sample.rhythm.travel;
        let mut seams: Vec<_> = [2., 4., 6., 8., 12., 16., 24., 32., 48., 384.]
            .into_iter()
            .map(|step| ("wheel", step))
            .collect();
        if id == 177 || id == 190 {
            seams.extend([("wheel", 64.), ("wheel", 128.)]);
        }
        if special.is_some() {
            seams = vec![("wheel", 384.)];
        }
        if special.is_some() || matches!(id, 23 | 46 | 100 | 113 | 114 | 205) {
            seams.push(("history", crate::analysis::ROWS as f32));
        }
        if id == 196 {
            // Cantor passes from a parent to its child on the near plane
            // and in reverse on the far one. Test both parities with the
            // beat clock held still, including the starting pose offset.
            let j = &sample.journey;
            let pose = ((j.appearance[0] + u32::from(j.first_shape[0])) % 96) as f32;
            for period in [7., 8.] {
                seams.push(("near", (period - 0.071 * pose) / 0.211));
                seams.push(("far", ((0.31 + period) / 0.71 - 0.071 * pose) / 0.211));
            }
        }
        let mut draw = |tick: f32, position: f32, cursor: Option<f32>| {
            sample.journey.movement.wheel = [tick, tick, tick, 1.];
            sample.rhythm.travel = position;
            renderer.draw(
                Frame {
                    time: 11.233,
                    style,
                    target: &target,
                    width,
                    height,
                },
                |s| {
                    s.update_from(&sample);
                    if let Some(row) = cursor {
                        // Cross the ring boundary with one real write.
                        // The same spectrum must remain on the same thread.
                        s.next = row as usize;
                        s.fraction = row.fract();
                        if s.next == 0 {
                            let last = crate::analysis::ROWS - 1;
                            s.history[last] = s.spectrum;
                            s.retained[last] = s.detail;
                            s.pitch_track[last + 1] = s.pitch_track[0];
                        }
                    }
                },
            );
            renderer.readback(&texture)
        };
        let mut largest = 0.0_f64;
        let mut worst = 0.0_f64;
        let mut at = 0.;
        for (axis, step) in seams {
            let epsilon = 0.000032;
            let (a, b) = if axis == "wheel" {
                let after = if step == 384. {
                    epsilon
                } else {
                    step + epsilon
                };
                (
                    draw(step - epsilon, travel, None),
                    draw(after, travel, None),
                )
            } else if axis == "history" {
                (
                    draw(0., travel, Some(step - epsilon)),
                    draw(0., travel, Some(epsilon)),
                )
            } else {
                (
                    draw(0., step - epsilon, None),
                    draw(0., step + epsilon, None),
                )
            };
            let (mut sum, mut jumps) = (0_u64, 0_u64);
            for (x, y) in a.chunks_exact(4).zip(b.chunks_exact(4)) {
                let peak = (0..3).map(|i| x[i].abs_diff(y[i])).max().unwrap();
                sum += peak as u64;
                jumps += u64::from(peak > 24);
            }
            let delta = sum as f64 / pixels;
            let rate = jumps as f64 / pixels;
            largest = largest.max(delta);
            if rate > worst {
                worst = rate;
                at = step;
            }
            if delta > 1. || rate > 0.004 {
                bad.push((label.clone(), axis, step, delta, rate));
            }
        }
        sample.rhythm.travel = travel;
        println!("{label} largest_mean_channel_step={largest:.3} jumps_over_24={worst:.6} at={at}");
    }
    assert!(bad.is_empty(), "phase discontinuities {bad:?}");
}

#[path = "listening.rs"]
mod listening;

/// Remove one set of derived controls while keeping the sound's direct
/// spectrum, history, camera clock, scene and all other players fixed. This
/// tests whether a detected accent can actually reach pixels in every scene.
/// It deliberately says nothing about auditory classification accuracy.
#[test]
#[ignore = "Controlled Metal comparisons across all scenes"]
fn musical_reach() {
    let first = option("FIRST", 0);
    let instrument = held_instrument();
    let count = option("VARIANTS", WORLDS - first);
    assert!(count > 0 && first + count <= WORLDS);
    let scenes: Vec<_> = (first..first + count).map(|id| (id, instrument)).collect();
    reach(&scenes, false);
}

#[test]
#[ignore = "Six musical controls on each isolated spectroscope"]
fn instrument_response() {
    let route = instrument_route().unwrap_or_else(|| Design::ALTERNATES.to_vec());
    let instruments: Vec<_> = route
        .into_iter()
        .map(|design| {
            assert_ne!(design, Design::Tide);
            (option("FIRST", 0), Some(full_instrument(design)))
        })
        .collect();
    reach(&instruments, true);
}

fn reach(subjects: &[(usize, Option<Cue>)], isolate: bool) {
    const LABELS: [&str; 6] = ["lead", "sub", "kick", "snare", "metal", "harmony"];
    let count = subjects.len();
    let lane = std::env::var("REACH").ok();
    if let Some(name) = &lane {
        assert!(
            LABELS.contains(&name.as_str()),
            "Unknown REACH lane: {name}"
        );
    }
    let mut samples = LABELS.map(|_| (0_f32, 0, Music::default()));
    let from = option("START_FRAME", 0);
    let until = option("END_FRAME", usize::MAX);
    let mut a = Analyzer::new(48000.);
    let pcm = composition::heliotrope::mix();
    for (i, block) in pcm.chunks_exact(PER_FRAME).enumerate() {
        a.push(block, (i + 1) as f64 / 60.);
        let m = &a.music;
        let r = m.rhythm;
        let v = m.voice;
        let h = m.harmony;
        if i < from || i >= until {
            continue;
        }
        let scores = [
            v.presence + v.phrase + 0.3 * v.inflection.emphasis,
            r.sub + 0.4 * m.journey.movement.pose[2].abs(),
            r.percussion[0] + 0.41 * r.kick,
            r.percussion[1] + 0.24 * r.snap,
            r.percussion[2] + 0.24 * r.glitter,
            h.quality.abs() + 0.52 * h.tonal + 0.3 * h.release,
        ];
        for ((best, frame, frozen), strength) in samples.iter_mut().zip(scores) {
            if strength > *best {
                *best = strength;
                *frame = i;
                frozen.update_from(m);
            }
        }
    }
    let (width, height) = (960, 600);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    renderer.visual.isolate_instrument = isolate;
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut draw = |frozen: &Music| {
        renderer.draw(
            Frame {
                time: 11.3,
                style,
                target: &target,
                width,
                height,
            },
            |m| m.update_from(frozen),
        );
        renderer.readback(&texture)
    };
    let mut missing = Vec::new();
    for (family, (value, frame, mut live)) in samples.into_iter().enumerate() {
        if lane.as_deref().is_some_and(|name| name != LABELS[family]) {
            continue;
        }
        if (2..=4).contains(&family) {
            let lane = family - 2;
            println!(
                "source life={:.3} age={:.4} velocity={:.4}",
                live.rhythm.life,
                live.journey.movement.marks[2 * lane][0],
                live.rhythm.percussion[lane]
            );
        }
        let mut mute = live.clone();
        let j = &mut mute.journey;
        let r = &mut mute.rhythm;
        match family {
            0 => {
                mute.voice = Default::default();
                mute.pitch_track.fill([0.; 4]);
                j.poise = [0.; 4];
            }
            1 => {
                r.sub = 0.;
                j.movement.pose[2] = 0.;
                j.movement.tone[..2].fill(0.);
            }
            2..=4 => {
                let lane = family - 2;
                r.percussion[lane] = 0.;
                j.movement.marks[2 * lane] = [8.; 4];
                j.movement.marks[2 * lane + 1] = [0.; 4];
                j.movement.side[lane] = [0.; 4];
                match lane {
                    0 => r.kick = 0.,
                    1 => r.snap = 0.,
                    _ => r.glitter = 0.,
                }
            }
            _ => {
                mute.harmony = Default::default();
                j.climate[0] = 0.;
            }
        }
        let mut changed = Vec::new();
        for &(id, instrument) in subjects {
            assert!(id < WORLDS);
            for m in [&mut live, &mut mute] {
                // A Special from the source performance would measure the
                // same full-screen picture for every subject in this pair.
                m.journey.special = None;
                if let Some(cue) = instrument {
                    m.journey.instrument = cue;
                }
                m.journey.current = id as u32;
                m.journey.next = id as u32;
                m.journey.mix = 0.;
            }
            let a = draw(&live);
            let b = draw(&mute);
            let pixels = a
                .chunks_exact(4)
                .zip(b.chunks_exact(4))
                .filter(|(a, b)| (0..3).any(|i| a[i].abs_diff(b[i]) >= 8))
                .count();
            changed.push((pixels, id));
            if isolate {
                let design = instrument.unwrap().design;
                println!("{design:?} {} pixels={pixels}", LABELS[family]);
                if pixels < 100 {
                    missing.push((design, LABELS[family], pixels));
                }
            }
        }
        changed.sort_unstable();
        let pct = |n: usize| changed[n].0 as f64 * 100. / (width * height) as f64;
        println!(
            "{} value={value:.3} frame={frame} min/median/max={:.3}/{:.3}/{:.3}% weakest={:?}",
            LABELS[family],
            pct(0),
            pct(count / 2),
            pct(count - 1),
            &changed[..6.min(count)]
        );
        assert!(value > 0.4 && (isolate || changed[0].0 >= 100));
    }
    assert!(missing.is_empty(), "Muted controls on {missing:?}");
}

// Keep the near end of a turning instrument visible beside a figure.
// These are moments of wide extension in two different scores. Allow
// stray sparks and glows to leave the screen, but not a broad cut edge.
#[test]
#[ignore = "Framing of the moving foreground beside a portrait"]
fn instrument_geometry_duets() {
    use Design::*;
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    renderer.visual.isolate_instrument = true;
    let mut check = |pcm: Vec<[f32; 2]>, width, height, variation, poses: &[(usize, Design)]| {
        let texture = renderer.offscreen(width, height);
        let target = texture.create_view(&Default::default());
        let mut a = Analyzer::new(48000.);
        let mut time = 0.;
        let mut shots = poses.iter();
        let mut next = shots.next();
        for (frame, block) in pcm.chunks_exact(PER_FRAME).enumerate() {
            a.push(block, (frame + 1) as f64 / FPS as f64);
            time += (0.23 + 0.96 * a.music.meter.energy) / FPS as f32;
            let Some(&(at, design)) = next else { break };
            if frame != at {
                continue;
            }
            renderer.visual.reset_feedback();
            renderer.draw(
                Frame {
                    time,
                    style: Style::default(),
                    target: &target,
                    width,
                    height,
                },
                |m| {
                    m.update_from(&a.music);
                    let j = &mut m.journey;
                    // Glasshouse can be in a Special at the Carillon pose.
                    // Measure the selected instrument against the empty stage.
                    j.special = None;
                    j.current = 14;
                    j.next = j.current;
                    j.descent = Default::default();
                    j.mix = 0.;
                    j.instrument = Cue {
                        design,
                        amount: 1.,
                        variation,
                        progress: 0.,
                    };
                },
            );
            let mut lit = 0;
            let mut rim = 0;
            for (i, pixel) in renderer.readback(&texture).chunks_exact(4).enumerate() {
                if pixel[..3].iter().any(|&c| c > 45) {
                    let (x, y) = (i as u32 % width, i as u32 / width);
                    lit += 1;
                    rim += u32::from(x == 0 || y == 0 || x + 1 == width || y + 1 == height);
                }
            }
            println!("{design:?} frame={at} size={width}x{height} lit={lit} border={rim}");
            assert!(lit > width * height / 100, "{design:?} missing");
            assert!(rim * 10 < width.min(height), "{design:?} cropped at {at}");
            next = shots.next();
        }
        assert!(next.is_none());
    };
    check(
        composition::glasshouse::mix(),
        448,
        252,
        39,
        &[
            (1807, Oscillon),
            (2282, Moire),
            (2643, Pinwheel),
            (5854, Carillon),
        ],
    );
    check(
        composition::heliotrope::mix(),
        224,
        400,
        53,
        &[
            (647, Cylinder),
            (1446, Pinwheel),
            (2041, Cursive),
            (4285, Nacre),
        ],
    );
}

#[test]
#[ignore = "3D geometry, closed contours, pole joins and particle history"]
fn instrument_geometry() {
    let mut analyzer = Analyzer::new(48000.);
    for n in 0..674 {
        let input: [_; PER_FRAME] = std::array::from_fn(|j| score(n * PER_FRAME + j));
        analyzer.push(&input, (n + 1) as f64 / 60.);
    }
    let mut sample = analyzer.music;
    sample.journey.mix = 0.;
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    renderer.visual.isolate_instrument = true;
    for (width, height, variation) in [(504, 216, 0), (216, 504, 1), (320, 320, 2), (384, 240, 95)]
    {
        let texture = renderer.offscreen(width, height);
        let target = texture.create_view(&Default::default());
        let mut draw = |music: &Music| {
            renderer.draw(
                Frame {
                    time: 11.24,
                    style: Style::default(),
                    target: &target,
                    width,
                    height,
                },
                |m| m.update_from(music),
            );
            renderer.visual.instrument_geometry(
                &renderer.device,
                &renderer.queue,
                music.journey.instrument.design,
            )
        };
        for design in Design::ALTERNATES {
            sample.journey.instrument = Cue {
                design,
                amount: 1.,
                variation,
                progress: 0.5,
            };
            if design == Design::Eversion {
                // The opposite meridian and latitude take the place
                // of every point. Check in both directions under live
                // deformation and at the double cover halfway through.
                let mut m = sample.clone();
                m.journey.instrument.progress = 0.;
                let before = draw(&m);
                m.journey.instrument.progress = 1.;
                let after = draw(&m);
                let mid = draw(&sample);
                let columns = 128;
                let rows = before.len() / columns;
                for (i, from) in before.iter().enumerate() {
                    let opposite = columns * (rows - 1 - i / columns) + (i + columns / 2) % columns;
                    for k in 0..3 {
                        assert!((from[k] - after[opposite][k]).abs() < 0.0001);
                        if variation % 2 == 1 {
                            assert!((mid[i][k] - mid[opposite][k]).abs() < 0.0001);
                        }
                    }
                }
                continue;
            }
            if design == Design::Cylinder && variation == 0 {
                // A note crosses the comb one track at a time. Twelve
                // frames later its pin has moved by one angular interval,
                // even if the audio ring has just wrapped back to zero.
                let mut m = Music::default();
                m.rhythm.life = 1.;
                m.meter.energy = 0.51;
                m.journey.instrument = sample.journey.instrument;
                m.next = crate::analysis::ROWS - 3;
                m.history[m.next - 10][64] = 1.;
                let before = draw(&m);
                m.next = (m.next + 12) % crate::analysis::ROWS;
                let after = draw(&m);
                let first = 32 + 1 + 57;
                let start = first + 28;
                for (group, pin) in [(&before, start), (&after, start + 57)] {
                    assert!(group[pin][11] > 0.025);
                    assert!(group[first..]
                        .iter()
                        .enumerate()
                        .all(|(i, p)| i + first == pin || p[11] < 0.00001));
                }
                assert!((before[start][11] - after[start + 57][11]).abs() < 1e-5);
                assert!((before[start][9] - after[start + 57][9]).abs() > 0.09);
            }
            if design == Design::Skyline && variation == 0 {
                // One note rises on both sides of the mirrored spectrum.
                // Nine frames later it must be one street farther away,
                // even across the end of the history buffer.
                let mut m = Music::default();
                m.rhythm.life = 1.;
                m.meter.energy = 0.51;
                m.journey.instrument = sample.journey.instrument;
                m.next = crate::analysis::ROWS - 3;
                let blank = draw(&m);
                m.history[m.next - 10][64] = 1.;
                let before = draw(&m);
                m.next = (m.next + 9) % crate::analysis::ROWS;
                let after = draw(&m);
                for (group, street) in [(before, 1), (after, 2)] {
                    let changed: Vec<_> = group
                        .iter()
                        .zip(&blank)
                        .enumerate()
                        .filter(|(_, (p, b))| p[9] > b[9] + 1e-5)
                        .map(|(i, _)| i)
                        .collect();
                    assert_eq!(changed, [33 * street + 8, 33 * street + 24]);
                }
            }
            if design != Design::Fountain {
                draw(&sample);
                continue;
            }
            // Each flying particle must keep its trajectory as the last
            // history slot becomes the newest and the clock wraps to zero.
            let mut edge = sample.clone();
            edge.next = crate::analysis::ROWS - 1;
            edge.fraction = 0.99999;
            let before = draw(&edge);
            edge.next = 0;
            edge.fraction = 0.;
            let after = draw(&edge);
            let lanes = crate::analysis::BANDS;
            for (a, b) in before[4 * lanes..].iter().zip(&after[5 * lanes..]) {
                for k in 0..3 {
                    assert!((a[k] - b[k]).abs() < 1e-4, "droplet jump {a:?} to {b:?}");
                }
            }
        }
    }
}

#[test]
#[ignore = "Pitch, stereo position and onset timing of each spectroscope"]
fn instrument_pitch() {
    // Inject just the current spectral data and stereo trace into a
    // single held pose. No percussive event, history, pan or camera
    // change can help the foreground pass this check.
    let analyze = |hz: f32, channels: [f32; 2]| {
        let mut analyzer = Analyzer::new(48000.);
        for k in 0..16 {
            let samples: [_; HOP] = std::array::from_fn(|i| {
                let v = (TAU * hz * (k * HOP + i) as f32 / 48000.).sin();
                channels.map(|gain| gain * v * 0.17)
            });
            analyzer.push(&samples, ((k + 1) * HOP) as f64 / 48000.);
        }
        analyzer.music
    };
    let quiet = analyze(0., [0.; 2]);
    let bass = analyze(110., [1., 1.]);
    let high = analyze(4700., [1., 1.]);
    let left = analyze(662., [1., 0.]);
    let right = analyze(662., [0., 1.]);
    // Probe the attack separately from the sustained notes above. Give
    // each frequency the same half second of silence. Stop at four hops,
    // the same 21.33 ms of audio as the live contour's onset test. This
    // is sample time, independent of the cost of drawing and readback.
    let attack = |hz: f32| {
        let mut a = Analyzer::new(48000.);
        for step in 1..=96 {
            a.push(&[[0.; 2]; HOP], (step * HOP) as f64 / 48000.);
        }
        std::array::from_fn::<_, 4, _>(|k| {
            let signal: [_; HOP] = std::array::from_fn(|i| {
                [0.31 * (TAU * hz * (k * HOP + i) as f32 / 48000.).sin(); 2]
            });
            a.push(&signal, ((97 + k) * HOP) as f64 / 48000.);
            a.music.clone()
        })
    };
    let silence = attack(0.);
    let probes = [44., 110., 440., 8000.].map(|hz| (hz, attack(hz)));
    let mut sample = quiet.clone();
    sample.rhythm.life = 1.;
    sample.meter.energy = 0.43;
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    renderer.visual.isolate_instrument = true;
    let (width, height) = (960, 600);
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let mut missed = Vec::new();
    let mut late = Vec::new();
    let route = instrument_route().unwrap_or_else(|| Design::ALTERNATES.to_vec());
    for design in route {
        sample.journey.instrument = full_instrument(design);
        let mut draw = |tone: &Music| {
            renderer.visual.reset_feedback();
            renderer.draw(
                Frame {
                    time: 1.,
                    style: Style::default(),
                    target: &target,
                    width,
                    height,
                },
                |m| {
                    m.update_from(&sample);
                    m.edge = tone.edge;
                    m.detail = tone.detail;
                    m.waveform = tone.waveform;
                },
            );
            renderer.readback(&texture)
        };
        let difference = |a: &[u8], b: &[u8]| {
            let mut count = 0;
            let mut x = 0.;
            for (i, (a, b)) in a.chunks_exact(4).zip(b.chunks_exact(4)).enumerate() {
                if (0..3).any(|k| a[k].abs_diff(b[k]) >= 8) {
                    count += 1;
                    x += (i as u32 % width) as f64 / width as f64;
                }
            }
            (count, x / count.max(1) as f64)
        };
        let base = draw(&quiet);
        let low = difference(&base, &draw(&bass));
        let top = difference(&base, &draw(&high));
        let pan = difference(&draw(&left), &draw(&right));
        println!("{design:?} bass={low:?} high={top:?} stereo={pan:?}");
        if low.0 < 24 || top.0 < 24 || pan.0 < 24 {
            missed.push(design);
        }
        let blank = draw(&silence[0]);
        assert!(blank == draw(&silence[3]), "drifting silence in {design:?}");
        for (hz, notes) in &probes {
            let mut pixels = [0; 4];
            for (k, note) in notes.iter().enumerate() {
                pixels[k] = difference(&blank, &draw(note)).0;
            }
            let first = pixels.iter().position(|&count| count >= 24);
            if first.is_none() {
                late.push((design, *hz, pixels));
            }
            let ms = first.map_or(f32::INFINITY, |k| (k + 1) as f32 * HOP as f32 / 48.);
            println!("{design:?} hz={hz} first_ms={ms:.3} pixels={pixels:?}");
        }
        if design == Design::Quicksilver {
            match sample.journey.instrument.variation % 3 {
                0 => assert!(low.1 + 0.3 < top.1),
                1 => assert!(low.1 > top.1 + 0.3),
                _ => {}
            }
        }
    }
    assert!(missed.is_empty(), "No immediate response on {missed:?}");
    assert!(late.is_empty(), "Late note attacks: {late:?}");
}

#[test]
#[ignore = "Offline comparison of early pressure against the full spectrum"]
fn attack_support() {
    // Compare a short attack now to the maximum later rise in a 32 ms
    // interval. Future samples are used only in this offline check.
    for (name, generator) in [
        (
            "afterimage",
            composition::afterimage as fn() -> Vec<[f32; 2]>,
        ),
        ("heliotrope", composition::heliotrope::mix),
        ("glasshouse", composition::glasshouse::mix),
    ] {
        let mut a = Analyzer::new(48000.);
        let pcm = generator();
        let samples: Vec<_> = pcm
            .chunks_exact(HOP)
            .enumerate()
            .map(|(i, block)| {
                a.push(block, ((i + 1) * HOP) as f64 / 48000.);
                (a.music.spectrum, a.music.edge)
            })
            .collect();
        for region in [0..37, 37..95, 95..128] {
            let mut selected = 0;
            let mut supported = 0;
            let mut near = 0;
            let mut absolute = [0_f64; 2];
            let mut squared = [0_f64; 2];
            let mut edges = [0; 2];
            let mut recovery = [0; 2];
            for window in samples.windows(8) {
                let m = &window[1];
                for k in region.clone() {
                    let burst = m.1[k] - m.0[k];
                    if burst > 0.07 && window[0].1[k] - window[0].0[k] <= 0.07 {
                        selected += 1;
                        let rise = window[2..]
                            .iter()
                            .map(|x| x.0[k] - m.0[k])
                            .fold(0_f32, f32::max);
                        supported += i32::from(rise > 0.04);
                        let hood = k.saturating_sub(2)..(k + 3).min(128);
                        near += i32::from(
                            hood.into_iter()
                                .any(|i| window[2..].iter().any(|x| x.0[i] - m.0[i] > 0.04)),
                        );
                    }
                    for (j, (u, v, w)) in [
                        (window[0].0[k], m.0[k], window[2].0[k]),
                        (window[0].1[k], m.1[k], window[2].1[k]),
                    ]
                    .into_iter()
                    .enumerate()
                    {
                        let error = (v - window[3].0[k]).abs() as f64;
                        absolute[j] += error;
                        squared[j] += error * error;
                        edges[j] += i32::from(v - u > 0.08);
                        recovery[j] += i32::from(v - u > 0.08 && v - w > 0.04);
                    }
                }
            }
            // Compare the same onset definition to both paths. Reject a
            // fast rim that shows a second peak or loses spectral identity.
            assert!(recovery[1] * 500 <= edges[1].max(1));
            if selected > 100 {
                assert!(near * 10 >= selected * 8, "weak support {name} {region:?}");
            }
            println!("{name} {region:?} bursts={selected} confirmed={supported} near={near} mae_ratio={:.4} squared_ratio={:.4} edges={edges:?} immediate_reversals={recovery:?}",absolute[1]/absolute[0],squared[1]/squared[0]);
        }
    }
}

/// Sample both ends of each directed transition. Hold the audio, frame
/// time and editions fixed. The new scene must meet the old one without
/// a visible cut when the shader pair is opened or retired.
#[test]
#[ignore = "Metal comparison across directed pairs of worlds"]
fn transition_endpoints() {
    let mut a = Analyzer::new(48000.);
    for n in 0..804 {
        let input: [_; PER_FRAME] = std::array::from_fn(|i| score(n * PER_FRAME + i));
        a.push(&input, (n + 1) as f64 / 60.);
    }
    let mut music = a.music;
    // Test the contour that actually performs the crossing. A foreground
    // carried over from the analysis lead-in could hide a bad endpoint.
    music.journey.instrument = held_instrument().unwrap_or_default();
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let (width, height) = (option("WIDTH", 624) as u32, option("HEIGHT", 390) as u32);
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let mut draw = |from: usize, to: usize, mix: f32| {
        let j = &mut music.journey;
        j.descent = Default::default();
        j.current = from as u32;
        j.next = to as u32;
        j.mix = mix;
        j.flight = crate::choreography::Flight::directed(j.current, j.next);
        j.appearance = [from as u32 % 3, to as u32 % 3];
        j.first_shape = [0; 2];
        j.bridge = [
            ((5 * from + to) % CROSSINGS) as f32,
            if from < to { 0.71 } else { -0.63 },
        ];
        renderer.draw(
            Frame {
                time: 12.079,
                style,
                width,
                height,
                target: &target,
            },
            |m| m.update_from(&music),
        );
        renderer.readback(&texture)
    };
    let reference: Vec<_> = (0..WORLDS).map(|id| draw(id, id, 0.)).collect();
    let first = option("FIRST", 0);
    let count = option("VARIANTS", WORLDS - first);
    let mut worst = Vec::new();
    let pairs = option("PAIRS", WORLDS - 1).min(WORLDS - 1);
    // A focused sweep can also cover arrivals from the rest of the
    // collection, without checking internal pairs twice.
    let scenes = first..first + count;
    let both = option("BIDIRECTIONAL", 0) == 1;
    for from in 0..WORLDS {
        for step in 1..=pairs {
            let to = (from + step) % WORLDS;
            if !scenes.contains(&from) && !(both && scenes.contains(&to)) {
                continue;
            }
            for (id, phase) in [(from, 0.0001), (to, 0.9999)] {
                let pixels = draw(from, to, phase);
                let mut diff = 0_u64;
                let mut strong = 0;
                for (a, b) in reference[id].chunks_exact(4).zip(pixels.chunks_exact(4)) {
                    let delta = [
                        a[0].abs_diff(b[0]),
                        a[1].abs_diff(b[1]),
                        a[2].abs_diff(b[2]),
                    ];
                    diff += delta[0] as u64 + delta[1] as u64 + delta[2] as u64;
                    strong += usize::from(delta.into_iter().max().unwrap() > 24);
                }
                let n = f64::from(width * height);
                worst.push((diff as f64 / (n * 3.), strong as f64 / n, from, to, id));
            }
        }
    }
    assert!(!worst.is_empty());
    worst.sort_by(|a, b| b.0.total_cmp(&a.0));
    let strongest = worst.iter().map(|v| v.1).fold(0., f64::max);
    println!(
        "{} endpoints at {width}x{height}, max mean {:.6} max area over 24 {:.6}",
        worst.len(),
        worst[0].0,
        strongest
    );
    for &(mean, area, from, to, id) in worst.iter().take(12) {
        println!("seam {from} to {to} near {id} mean={mean:.6} area={area:.7}");
    }
    assert!(worst[0].0 < 0.2 && strongest < 0.002);
}

/// Swap the channel of a burst, drum or sustained note. Light should follow the
/// listener's channels, even when the mesh curls back across the screen.
#[test]
#[ignore = "Metal stereo response in transitions and mirrored worlds"]
fn stereo_lighting() {
    let (width, height) = (672, 420);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let details = [0, 1].map(|side| {
        let mut a = Analyzer::new(48000.);
        // Same deterministic burst on either channel, including the treble.
        let burst: [_; 4096] = std::array::from_fn(|i| {
            let mut frame = [0.; 2];
            let h = (i as u32).wrapping_mul(2654435761);
            frame[side] = (((h ^ (h >> 16)) >> 8) as f32 / 8388608. - 1.) * 0.18;
            frame
        });
        a.push(&burst, burst.len() as f64 / 48000.);
        a.music.detail
    });
    let held = [0, 1].map(|side| {
        let mut a = Analyzer::new(48000.);
        let notes: Vec<_> = (0..24000)
            .map(|i| {
                let mut note = [0.; 2];
                note[side] = 0.21 * (TAU * 625. * i as f32 / 48000.).sin();
                note
            })
            .collect();
        a.push(&notes, 0.5);
        a.music
    });
    #[derive(Debug, Clone, Copy)]
    enum Sound {
        Burst,
        Held,
        Drum(usize, f32),
    }
    use Sound::*;
    let quiet = Analyzer::new(48000.).music;
    let mut check = |current, next, family: u32, edition, sound: Sound| {
        let light = [0, 1].map(|channel| {
            renderer.visual.reset_feedback();
            renderer.draw(
                Frame {
                    time: 7.31,
                    style,
                    target: &target,
                    width,
                    height,
                },
                |m| {
                    m.update_from(&quiet);
                    match sound {
                        Burst => m.detail = details[channel],
                        Drum(lane, age) => {
                            let stroke = &mut m.journey.movement;
                            stroke.marks[2 * lane][0] = age;
                            stroke.marks[2 * lane + 1][0] = 1.;
                            stroke.side[lane][0] = [-1., 1.][channel];
                            // A bright cymbal near 10.4 kHz on the log axis.
                            stroke.glint[0] = 0.913;
                        }
                        Held => {
                            // Keep the same levels and pose. Swap the stereo
                            // detail in the live edge and the receding rows.
                            m.edge = held[0].edge;
                            m.history.copy_from_slice(&held[0].history);
                            m.next = held[0].next;
                            m.fraction = held[0].fraction;
                            m.detail = held[channel].detail;
                            m.retained.copy_from_slice(&held[channel].retained);
                        }
                    }
                    m.rhythm.life = 1.;
                    m.journey.current = current;
                    m.journey.next = next;
                    m.journey.mix = if current == next { 0. } else { 0.51 };
                    m.journey.bridge = [family as f32, 0.67];
                    m.journey.appearance = [edition; 2];
                    m.journey.first_shape = [0; 2];
                },
            );
            let mut halves = [0u64; 2];
            for (i, pixel) in renderer.readback(&texture).chunks_exact(4).enumerate() {
                let side = 2 * (i % width as usize) / width as usize;
                halves[side] += pixel[..3].iter().map(|c| u64::from(*c)).sum::<u64>();
            }
            halves
        });
        let [left, right] = light;
        // Average at least 1/16 of an 8-bit step over each half. This leaves
        // room for quantization and rejects incidental changes to the wires.
        let minimum = u64::from(width * height) * 3 / 2 / 16;
        assert!(
            left[0] > right[0] + minimum && right[1] > left[1] + minimum,
            "lost stereo light in {current} to {next}, opening {family}, edition {edition}, {sound:?}: {light:?}"
        );
    };
    // Quasar and Lotus leave both sides of each opening visible.
    for family in 0..CROSSINGS as u32 {
        check(2, 4, family, 0, Burst);
    }
    // Leviathan changes direction on alternate visits. The bubble net
    // should still light up on the same side as the burst.
    for edition in 0..12 {
        check(36, 36, 0, edition, Burst);
    }
    // All three arch counts, in both directions, after the camera settles.
    for edition in 0..12 {
        check(12, 12, 0, edition, Drum(0, 0.252));
    }
    for edition in 0..3 {
        check(45, 45, 0, edition, Drum(2, 0.036));
    }
    for edition in 0..4 {
        // The heads swap depth and the whole coil can change handedness.
        check(29, 29, 0, edition, Burst);
        // A kick during camera recoil, a snare in the rolling tunnel
        // and a cymbal on two crossing fish.
        check(4, 4, 0, edition, Drum(0, 0.026));
        check(46, 46, 0, edition, Drum(1, 0.047));
        check(19, 19, 0, edition, Drum(2, 0.036));
        // Both treble ends can sit on the same side of the hummingbird
        // or the singer. A bright stroke must still answer either ear.
        check(13, 13, 0, edition, Drum(2, 0.041));
        check(14, 14, 0, edition, Drum(2, 0.041));
    }
    // Magnolia and Koi reverse the spectrum across the frame. Check the
    // stereo contrast of held notes through a full cycle of colours.
    for edition in 0..24 {
        check(10, 10, 0, edition, Held);
        check(19, 19, 0, edition, Held);
    }
}

#[test]
#[ignore = "Offscreen Hue packet to screen direction and gating"]
fn room_lighting() {
    let (width, height) = (640, 400);
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    // Compare only Hue cues. The idle audio worker otherwise starts
    // publishing silence after 80 ms, changing the supposedly frozen frame.
    let mut input = make_input(None);
    input.shared.quit.store(true, Ordering::Release);
    input.worker.take().unwrap().join().unwrap();
    let mut capture = |motion, cue| {
        let style = Style {
            motion,
            ..Style::default()
        };
        input.shared.accents.publish(cue);
        renderer.draw_latest(&input, 3., style, &target, width, height);
        renderer.readback(&texture)
    };
    let dark = gpu::RoomLight::default();
    let base = capture(1., dark);
    for (x, y) in [(-0.84, 0.), (0.84, 0.), (0., 0.84), (0., -0.84)] {
        let cue = gpu::RoomLight {
            color: [1., 0., 0., 0.7],
            focus: [x, y, 0., 0.],
            trail: [[x, y, 0., 0.]; 2],
            echo: [1., 0., 0., 0.24],
        };
        let lit = capture(1., cue);
        let mut sides = [0_u64; 2];
        let mut channels = [0_u64; 3];
        for (i, (a, b)) in base.chunks_exact(4).zip(lit.chunks_exact(4)).enumerate() {
            let u = (i as u32 % width) as f32 / width as f32 - 0.5;
            let v = 0.5 - (i as u32 / width) as f32 / height as f32;
            for c in 0..3 {
                channels[c] += b[c].saturating_sub(a[c]) as u64;
            }
            sides[usize::from(x * u + y * v > 0.)] += b[2].saturating_sub(a[2]) as u64;
        }
        // Refraction moves all channels, but the red lamp must dominate in BGRA.
        assert!(
            channels[2] > 3 * channels[0].max(channels[1]),
            "{channels:?}"
        );
        assert!(sides[1] > sides[0] * 3, "wrong side for {x},{y}: {sides:?}");
        assert!(capture(1., dark) == base, "light persisted after clearing");
        assert!(capture(0., cue) == capture(0., dark), "reduced motion");
    }
    // The same white lamp on the right should leave a violet trail only
    // on the side it arrived from. Check both directions on a frozen scene.
    let mut cue = gpu::RoomLight {
        color: [1., 1., 1., 0.8],
        focus: [0.78, 0., 0., 0.],
        echo: [1., 1., 1., 0.],
        ..Default::default()
    };
    let mut render_from = |y| {
        cue.trail = [[0.68, y * 0.5, 0., 0.], [0.5, y, 0., 0.]];
        capture(1., cue)
    };
    let up = render_from(0.8);
    let down = render_from(-0.8);
    for (i, (a, b)) in [(&up, &down), (&down, &up)].into_iter().enumerate() {
        let row = height as usize * [3, 7][i] / 10;
        let pixel = 4 * (row * width as usize + width as usize * 84 / 100);
        assert!(a[pixel] > b[pixel].saturating_add(50), "missing trail {i}");
    }
    cue.echo[3] = 0.5;
    let wave = capture(1., cue);
    let changed = wave
        .iter()
        .zip(&down)
        .filter(|(a, b)| a.abs_diff(**b) > 20)
        .count();
    assert!(changed > (width * height / 50) as usize, "missing wave");
}

#[test]
#[ignore = "GPU feedback, replay determinism and scene handoffs"]
fn currents_follow_only_submitted_frames() {
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let (width, height) = (640, 360);
    let texture = renderer.offscreen(width, height);
    let target = texture.create_view(&Default::default());
    let mut a = Analyzer::new(48000.);
    for n in 0..540 {
        let input: [_; PER_FRAME] = std::array::from_fn(|j| score(n * PER_FRAME + j));
        a.push(&input, (n + 1) as f64 / FPS as f64);
    }
    let mut m = a.music;
    m.journey = crate::choreography::Journey::opening(5);
    m.rhythm.phrase = 3.;
    let mut draw = |time, motion, m: &Music| {
        renderer.draw(
            Frame {
                time,
                width,
                height,
                target: &target,
                style: Style {
                    motion,
                    ..Style::default()
                },
            },
            |snapshot| snapshot.update_from(m),
        );
        renderer.readback(&texture)
    };
    // A silent first draw primes the brushes. Skipping them on the next
    // quiet frame must produce the same image, including after a replan.
    let mut quiet = m.clone();
    quiet.rhythm.life = 0.034;
    assert!(draw(4., 1., &quiet) == draw(4., 1., &quiet));
    // Use a still subject so the only difference at a fixed phase is its history.
    let still = draw(4., 1., &m);
    for i in 0..60 {
        draw(3. + i as f32 / 60., 1., &m);
    }
    let live = draw(4., 1., &m);
    let changed = live
        .chunks_exact(4)
        .zip(still.chunks_exact(4))
        .filter(|(a, b)| (0..3).any(|i| a[i].abs_diff(b[i]) > 8))
        .count();
    assert!(
        changed > (width * height / 100) as usize,
        "only {changed} pixels show a wake"
    );
    assert!(live == draw(4., 1., &m), "repeated frame advanced history");
    draw(4., 0., &m);
    assert!(still == draw(4., 1., &m), "reduced motion retained history");
    // A quiet frame can skip the brushes. On either side of a buffer
    // swap it must still break the trail, even across a tiny time step.
    for gap in 1..=2 {
        draw(3.92, 1., &m);
        draw(3.94, 1., &m);
        for i in 0..gap {
            draw(3.96 + 0.02 * i as f32, 1., &quiet);
        }
        assert!(
            still == draw(4., 1., &m),
            "retained light after {gap} quiet frames"
        );
    }
    let mut full = m.clone();
    for kind in Special::ALL {
        full.journey.special = Some(full_special(kind));
        draw(3.92, 1., &m);
        draw(3.94, 1., &m);
        let held = draw(3.96, 1., &full);
        assert!(still == draw(4., 1., &m), "old light survived {kind:?}");
        assert!(
            held == draw(4., 1., &full),
            "the display clock changed {kind:?}"
        );
        assert!(
            draw(4., 0., &m) == draw(4., 0., &full),
            "{kind:?} ignored Reduce Motion"
        );
    }
    // An interrupted performance can fade across an otherwise silent
    // scene. Check the actual half-exposures in both directions. At
    // reduced motion even a partial Special must be completely absent.
    let mut silent = Analyzer::new(48000.).music;
    silent.journey = crate::choreography::Journey::opening(5);
    let background = draw(4., 1., &silent);
    let reduced = draw(4., 0., &silent);
    for kind in Special::ALL {
        for fade in special::fades(full_special(kind), 1. / FPS as f32) {
            let cue = fade[fade.len() / 2];
            assert!((0.48..0.52).contains(&cue.amount));
            silent.journey.special = Some(cue);
            let mid = draw(4., 1., &silent);
            assert!(
                draw(4., 0., &silent) == reduced,
                "{kind:?} fade under Reduce Motion"
            );
            silent.journey.special = Some(special::Cue { amount: 1., ..cue });
            let foreground = draw(4., 1., &silent);
            let distance = |image: &[u8]| {
                mid.iter()
                    .zip(image)
                    .filter(|(a, b)| a.abs_diff(**b) > 8)
                    .count()
            };
            for image in [&background, &foreground] {
                assert!(
                    distance(image) > (width * height / 32) as usize,
                    "lost a layer of {kind:?} at {:.2}s",
                    cue.age
                );
            }
        }
    }
    silent.journey.special = None;
    assert!(
        draw(4., 1., &silent) == background,
        "stale Special after silence"
    );
    // A late scene change discards a speculative encoder. Both renders
    // must use the same history even if their predicted plans differ.
    let mut cross = m.clone();
    cross.journey.next = 72;
    cross.journey.mix = 0.42;
    let mut event = |prediction: &Music| {
        draw(1., 1., &m);
        draw(1., 1., prediction);
        draw(1.04, 1., &cross)
    };
    assert!(
        event(&m) == event(&cross),
        "speculative encoder advanced history"
    );
}

#[test]
#[ignore = "Automatic stereo wave feedback on a graphics adapter"]
fn stereo_wave_overlay() {
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let mut input = Analyzer::new(48000.);
    for n in 0..420 {
        let block: [_; PER_FRAME] = std::array::from_fn(|j| score(n * PER_FRAME + j));
        input.push(&block, (n + 1) as f64 / FPS as f64);
    }
    let mut m = input.music;
    m.journey = crate::choreography::Journey::opening(0);
    m.rhythm.phrase = 1.5;
    let mut draw = |m: &Music, time, style, (width, height), reference: bool| {
        // Start both takes with fresh feedback, even at the same timestamp.
        if renderer.visual.suppress_wave_overlay != reference {
            renderer.visual.reset_feedback();
            renderer.visual.suppress_wave_overlay = reference;
        }
        let texture = renderer.offscreen(width, height);
        renderer.draw(
            Frame {
                time,
                width,
                height,
                target: &texture.create_view(&Default::default()),
                style,
            },
            |latest| latest.update_from(m),
        );
        renderer.readback(&texture)
    };
    let changed = |a: &[u8], b: &[u8]| {
        a.chunks_exact(4)
            .zip(b.chunks_exact(4))
            .filter(|(a, b)| (0..3).any(|i| a[i].abs_diff(b[i]) > 8))
            .count()
    };
    let size = (480, 300);
    let style = Style::default();
    let scene = draw(&m, 1., style, size, true);
    let seed = draw(&m, 1., style, size, false);
    assert!(changed(&scene, &seed) > 500);

    // Replay the same half-second in Quasar at peak trail opacity. Check
    // accumulated trails, including the shadows around the central ring.
    let mut quasar = m.clone();
    quasar.journey = crate::choreography::Journey::opening(2);
    quasar.rhythm.phrase = 4.;
    let [scene, duet] = [true, false].map(|reference| {
        for i in 0..15 {
            draw(&quasar, 2. + i as f32 / 30., style, size, reference);
        }
        draw(&quasar, 2.5, style, size, reference)
    });
    assert!(changed(&scene, &duet) > 500, "lost the stereo trails");
    let mut shadows = 0;
    for (a, b) in scene.chunks_exact(4).zip(duet.chunks_exact(4)) {
        // BGRA readback. Allow two levels for rounding before and after
        // the native spectrum is drawn over both pictures.
        let luma = 0.2126 * a[2] as f32 + 0.7152 * a[1] as f32 + 0.0722 * a[0] as f32;
        shadows += usize::from(luma < 32.);
        let limit = (0.5 * luma).min(0.15 * 255.) + 2.;
        for i in 0..3 {
            let gain = b[i] as f32 - a[i] as f32;
            assert!((0.0..=limit).contains(&gain), "Duet changed {a:?} to {b:?}");
        }
    }
    assert!(shadows > 1000, "missing shadow coverage");

    // Rewinding must clear the previous scene's feedback.
    assert!(seed == draw(&m, 1., style, size, false));
    for i in 1..=24 {
        draw(&m, 1. + i as f32 / 60., style, size, false);
    }
    let trail = draw(&m, 1.4, style, size, false);
    assert!(changed(&seed, &trail) > 2000);
    assert!(trail == draw(&m, 1.4, style, size, false));

    let reduced = Style {
        motion: 0.,
        ..style
    };
    assert!(draw(&m, 1.4, reduced, size, false) == draw(&m, 1.4, reduced, size, true));
    let mut reversed = m.clone();
    for pair in &mut reversed.waveform {
        pair[1] *= -1.;
    }
    // The spectra, clock, beat and left channel are unchanged.
    let other = draw(&reversed, 1., style, size, false);
    assert!(changed(&seed, &other) > 0, "right channel had no effect");
    let tall = draw(&m, 1., style, (300, 480), false);
    assert!(tall
        .chunks_exact(4)
        .any(|p| p[..3].iter().any(|&v| v > 100)));
    assert!(seed == draw(&m, 1., style, size, false));
    m.rhythm.life = 0.;
    assert!(draw(&m, 1.1, style, size, false) == draw(&m, 1.1, style, size, true));
}
