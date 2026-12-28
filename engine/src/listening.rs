//! Serial listening tests. The director only sees the effects of the samples
//! on the analyzer. The fixture order, offsets and musical form stay here.
use super::{composition, Analyzer, CROSSINGS, FPS, HOP, PER_FRAME, WORLDS};
use crate::choreography::special::Special;
use crate::choreography::spectroscope::Design;

const RATE: usize = 48_000;
const STEP: f64 = HOP as f64 / RATE as f64;

#[derive(Default)]
struct Show {
    order: Vec<usize>,
    poses: Vec<u8>,
    starts: Vec<f64>,
    gateways: [usize; CROSSINGS],
    crossings: Vec<usize>,
    timings: Vec<f64>,
    grid: usize,
    down: usize,
    onsets: usize,
    echoes: usize,
    instruments: Vec<Design>,
    specials: Vec<Special>,
    opaque: bool,
    full_specials: usize,
    full_since: Option<f64>,
    holds: Vec<f64>,
    silences: usize,
}
impl Show {
    fn listen(&mut self, a: &Analyzer, song: usize, t: f64) {
        let m = &a.music;
        let j = m.journey;
        let r = m.rhythm;
        let g = r.groove;
        let id = j.next as usize;
        self.timings.push(m.meter.analysis_us as f64);
        self.echoes += usize::from(j.recalled.is_some());
        // Silence can interrupt a reveal. Observe the actual full-screen
        // arrivals separately from the turns scheduled by the conductor.
        let opaque = j.special.is_some_and(|piece| piece.amount == 1.);
        self.full_specials += usize::from(opaque && !self.opaque);
        self.opaque = opaque;
        // Count only fully visible instruments. Slow entrances and exits
        // should never inflate the measured time a design stays on screen.
        let cue = j.instrument.visible(1., j.mix);
        if cue.amount == 1. {
            if self.full_since.is_none() {
                self.full_since = Some(t);
                assert_ne!(self.instruments.last(), Some(&cue.design));
                self.instruments.push(cue.design);
            }
            assert_eq!(self.instruments.last(), Some(&cue.design));
        } else if let Some(start) = self.full_since.take() {
            let duration = t - start;
            if r.life < 0.035 {
                self.silences += 1;
            } else {
                self.holds.push(duration);
                let limit = if self.instruments.len() == 1 {
                    10.
                } else {
                    12.
                };
                assert!(
                    duration + 2. * STEP >= limit,
                    "brief visit {:?} from {start:.3} to {t:.3} on scene {id}",
                    self.instruments.last()
                );
            }
        }
        if self.order.last() == Some(&id) {
            assert_eq!(self.poses.last(), Some(&j.first_shape[1]));
            if j.current == j.next {
                assert_eq!(j.first_shape[0], j.first_shape[1]);
            }
            return;
        }
        let gate = j.bridge[0] as usize;
        let near = self.order.iter().rev().position(|k| *k == id);
        if !self.order.is_empty() {
            // At a crossing we have seen the opening and every departing
            // scene, but the destination has not yet had its turn. Check
            // the share against those visits and fully arrived designs.
            let size = Special::ALL.len();
            if let Some(piece) = j.special {
                let n = self.specials.len();
                let start = n - n % size;
                assert!(!self.specials[start..].contains(&piece.kind));
                if size > 1 {
                    assert_ne!(self.specials.last(), Some(&piece.kind));
                }
                self.specials.push(piece.kind);
            }
            let turns = self.order.len() + self.instruments.len() + self.specials.len();
            let regular = WORLDS + Design::ALTERNATES.len();
            let share = 0.2 * size.min(regular) as f64 / regular as f64;
            let expected = share * turns as f64;
            assert!(
                (self.specials.len() as f64 - expected).abs() < 1.,
                "after {turns} turns at {t:.2}s, expected {expected:.2} Specials, saw {:?}",
                self.specials
            );
            self.gateways[gate] += 1;
            assert!(self.crossings.iter().rev().take(3).all(|&id| id != gate));
            self.crossings.push(gate);
            let on = g.boundary && r.lock > 0.52;
            let bar = on && g.certainty > 0.38 && g.index == 0;
            self.grid += usize::from(on);
            self.down += usize::from(bar);
            self.onsets += usize::from(r.strikes.iter().any(|x| *x > 0.));
            assert!(near.is_none_or(|k| k >= WORLDS / 2));
            assert_eq!(j.appearance[1] as usize, self.order.len() / WORLDS);
            assert_eq!(
                j.appearance[1] as usize,
                self.order.iter().filter(|&&k| k == id).count()
            );
        }
        if let Some(i) = self.order.iter().position(|&k| k == id) {
            assert_eq!(self.poses[i], j.first_shape[1], "reprise of {id}");
        }
        self.poses.push(j.first_shape[1]);
        self.starts.push(t);
        self.order.push(id);
        println!("play={} t={t:.3} id={id} pass={} gate={gate} ago={} recall={:.2} drive={:.2} sing={:.2} hue={:.2} space={:.2} low={:.2} bpm={:.1} beat={}/{} lock={:.2}",song+1,j.appearance[1],near.map_or(0, |n|n+1),j.climate[3],j.climate[1],m.voice.presence,j.climate[0],r.width,r.sub,r.bpm,g.index,g.beats,r.lock);
    }
    fn summary(mut self) {
        let count = Design::ALTERNATES.len();
        let visits = self.specials.len();
        let turns = self.order.len() + self.instruments.len() + visits;
        println!(
            "specials={visits} full={} turns={turns} share={:.3}% order={:?}",
            self.full_specials,
            100. * visits as f64 / turns as f64,
            self.specials
        );
        assert!(self.full_specials <= visits);
        assert!(self.instruments.len() > count);
        for round in self.instruments.chunks(count) {
            for (n, design) in round.iter().enumerate() {
                assert!(!round[..n].contains(design), "early repeat of {design:?}");
            }
        }
        self.holds.sort_by(f64::total_cmp);
        let n = self.holds.len();
        println!(
            "instruments={} full_rounds={} silence_exits={} hold_s_min={:.2} median={:.2} max={:.2}",
            self.instruments.len(), self.instruments.len() / count, self.silences,
            self.holds[0], self.holds[n / 2], self.holds[n - 1]
        );
        let mut seen = [0; WORLDS];
        let mut shapes = [0; 5];
        let mut distinct = 0;
        let mut coverage = 0;
        for (i, &id) in self.order.iter().enumerate() {
            seen[id] += 1;
            if seen[id] == 1 {
                distinct += 1;
                shapes[self.poses[i] as usize] += 1;
                if distinct == WORLDS {
                    coverage = i + 1;
                }
            }
            if (i + 1) % 12 == 0 || i + 1 == WORLDS {
                println!(
                    "after={} time_s={:.1} distinct={distinct} total={WORLDS}",
                    i + 1,
                    self.starts[i]
                );
            }
        }
        // Check variety over four tracks at the longer scene cadence.
        const WINDOW: f64 = 384.;
        let mut windows = Vec::new();
        let mut max_exposures = 0;
        for (i, t) in self.starts.iter().enumerate() {
            if t + WINDOW > *self.starts.last().unwrap() {
                break;
            }
            let mut counts = [0; WORLDS];
            for k in i..self.order.len() {
                if self.starts[k] >= t + WINDOW {
                    break;
                }
                counts[self.order[k]] += 1;
            }
            max_exposures = max_exposures.max(*counts.iter().max().unwrap());
            windows.push(counts.iter().filter(|&&n| n > 0).count());
        }
        let mut spans: Vec<_> = self.starts.windows(2).map(|s| s[1] - s[0]).collect();
        let mean = spans.iter().sum::<f64>() / spans.len() as f64;
        println!("cues={} total={distinct} covered_at={coverage} bar={} beat={} played={} recalls={} gates={:?} per{WINDOW}s_min={} max_repeats={} gap_s_mean={mean:.2} gap_s_p50={:.2} gap_s_p95={:.2} analysis_us_p99={:.1}", self.order.len(),self.down,self.grid,self.onsets,self.echoes,self.gateways,windows.iter().min().unwrap(),max_exposures, super::percentile(&mut spans,0.5),super::percentile(&mut spans,0.95),super::percentile(&mut self.timings,0.99));
        // The same arrangements previously averaged 17 s between cues.
        assert!((29.0..=39.0).contains(&mean), "mean scene interval {mean}");
        println!("visits={seen:?}");
        println!("entrances={shapes:?}");
        assert!(shapes.iter().all(|&n| n > 0));
        assert!(distinct == WORLDS && self.gateways.iter().all(|&n| n > 0));
        assert_eq!(coverage, WORLDS, "a scene repeated before the tour ended");
        assert!(self.order.len() > WORLDS, "missing the first reprise");
        assert!(max_exposures <= 2 && windows.iter().all(|&v| v >= 7));
    }
}

fn pieces() -> [Vec<[f32; 2]>; 3] {
    [
        composition::afterimage(),
        composition::heliotrope::mix(),
        composition::glasshouse::mix(),
    ]
}

#[test]
#[ignore = "Uninterrupted score changes and pauses through the first reprise"]
fn long_set() {
    let pieces = pieces();
    let mut player = Analyzer::new(RATE as f32);
    let mut show = Show::default();
    let mut ticks = 0;
    // Each nine-track set produces about 30 scene cues. Budget three per
    // track so the test still reaches a reprise as the catalogue grows.
    // Only change the samples. Never restart analysis between tracks.
    let set = [0, 1, 2, 1, 0, 2, 2, 0, 1];
    let sets = (WORLDS + 1).div_ceil(3 * set.len()).max(2);
    for (i, song) in set.into_iter().enumerate().cycle().take(sets * set.len()) {
        let pcm = &pieces[song];
        let speed = [1.0, 1.0, 1.0, 0.913, 1.13, 0.939, 1.121, 1., 1.][i];
        let gain = [1.0, 1., 1., 0.117, 0.33, 0.57, 0.073, 0.79, 0.46][i];
        let pause = if i == 2 || i == 6 { 6 * RATE } else { 0 };
        let limit = (((pcm.len() - 2) as f64 / speed) as usize).saturating_sub(HOP);
        for pos in (0..limit + pause).step_by(HOP) {
            let block: [_; HOP] = std::array::from_fn(|k| {
                if pos + k >= limit {
                    return [0.; 2];
                }
                let x = (pos + k) as f64 * speed;
                let a = pcm[x as usize];
                let b = pcm[x as usize + 1];
                std::array::from_fn(|c| {
                    let j = if i > 5 { 1 - c } else { c };
                    gain * (a[j] + (b[j] - a[j]) * x.fract() as f32)
                })
            });
            ticks += 1;
            let t = ticks as f64 * STEP;
            player.push(&block, t);
            show.listen(&player, song, t);
        }
    }
    println!("duration={:.3}s", ticks as f64 * STEP);
    show.summary();
}

#[test]
#[ignore = "First full phrase for every starting scene on each synthetic score"]
fn opening_instruments() {
    let mut all = [0usize; Design::ALTERNATES.len()];
    for (score, pcm) in pieces().into_iter().enumerate() {
        let mut counts = [0usize; Design::ALTERNATES.len()];
        for opening in 0..WORLDS {
            let mut a = Analyzer::new(RATE as f32);
            a.music.journey = crate::choreography::Journey::opening(opening as u32);
            let debut = pcm
                .chunks_exact(PER_FRAME)
                .take(5 * FPS)
                .enumerate()
                .find_map(|(i, block)| {
                    a.push(block, (i + 1) as f64 / FPS as f64);
                    let j = a.music.journey;
                    let cue = j.instrument.visible(1., j.mix);
                    (cue.amount == 1.).then_some(cue.design)
                });
            let design = debut
                .unwrap_or_else(|| panic!("no opening for score {} scene {opening}", score + 1));
            counts[design as usize - 1] += 1;
            all[design as usize - 1] += 1;
        }
        let unique = counts.iter().filter(|&&n| n > 0).count();
        let most = *counts.iter().max().unwrap();
        println!(
            "score={} different={unique} most={most} in {WORLDS}",
            score + 1
        );
        assert!(unique * 4 >= counts.len() * 3);
        assert!(most * 6 < WORLDS);
    }
    assert!(all.iter().all(|&n| n > 0), "unused opening: {all:?}");
}

#[test]
#[ignore = "Repeated performances of the same passage"]
fn same_song_different_openings() {
    use crate::choreography::Journey;
    use std::collections::HashSet;

    let music = composition::afterimage();
    let passage = &music[28 * RATE..88 * RATE];
    let listen = |id| {
        let mut a = Analyzer::new(RATE as f32);
        a.music.journey = Journey::opening(id);
        let mut cues = Vec::new();
        let mut previous = id;
        // Repeat the same minute to cover at least three widely spaced cues.
        let minute = passage.chunks_exact(HOP);
        for (i, block) in minute.clone().chain(minute).enumerate() {
            a.push(block, (i + 1) as f64 * STEP);
            let j = a.music.journey;
            if j.next != previous {
                assert_ne!(j.next, j.current);
                cues.push((i, j.next));
                previous = j.next;
            }
        }
        cues
    };
    let reference = listen(0);
    assert!(reference.len() >= 3);
    assert_eq!(reference, listen(0));
    let mut second_scenes = HashSet::new();
    let mut sequences = HashSet::new();
    for n in 0..16 {
        let cues = listen((n * WORLDS / 16) as u32);
        // The roll of the opening may break ties. It must never move
        // the first musical cue, or change how the audio is interpreted.
        assert_eq!(cues[0].0, reference[0].0);
        second_scenes.insert(cues[0].1);
        sequences.insert(cues.into_iter().map(|(_, id)| id).collect::<Vec<_>>());
    }
    println!(
        "same passage: {} second scenes, {} sequences after the opening",
        second_scenes.len(),
        sequences.len()
    );
    assert!(second_scenes.len() >= 4 && sequences.len() >= 12);
}

#[test]
#[ignore = "Open during sixty different passages"]
fn sixty_starts() {
    let mut distribution = [0u32; WORLDS];
    let mut spans = Vec::new();
    for (index, pcm) in pieces().into_iter().enumerate() {
        let mut count = [0u32; WORLDS];
        for take in 0..20 {
            let skip = (pcm.len() - RATE * 24) * take / 19;
            let mut a = Analyzer::new(RATE as f32);
            for (i, block) in pcm[skip..].chunks_exact(HOP).enumerate() {
                let t = (i + 1) as f64 * STEP;
                a.push(block, t);
                let j = a.music.journey;
                if j.next != j.current {
                    count[j.next as usize] += 1;
                    distribution[j.next as usize] += 1;
                    spans.push(t);
                    break;
                }
            }
        }
        println!(
            "score={} unique={} starts={count:?}",
            index + 1,
            count.iter().filter(|&&c| c > 0).count()
        );
    }
    println!(
        "openings={} unique={} top={} p50={:.2} p95={:.2} starts={distribution:?}",
        spans.len(),
        distribution.iter().filter(|&&c| c > 0).count(),
        distribution.iter().max().unwrap(),
        super::percentile(&mut spans, 0.5),
        super::percentile(&mut spans, 0.95)
    );
    assert_eq!(spans.len(), 60);
    assert!(distribution.iter().filter(|&&c| c > 0).count() >= 18);
    assert!(*distribution.iter().max().unwrap() <= 12);
}

// Published hit positions in the three full arrangements. Exclude the
// unmetered intros, suspensions and drum solos without a snare/tambourine.
// The detector gets the whole mix, never these reference schedules.
fn arrangement_grid(piece: usize) -> (Vec<(usize, usize)>, [Vec<usize>; 3]) {
    let mut windows = Vec::new();
    let mut marks: [Vec<usize>; 3] = Default::default();
    let mut bar = |start: usize,
                   sixteenth: usize,
                   kick: &[usize],
                   crack: &[usize],
                   bright: &[usize],
                   swing: usize| {
        windows.push((start, start + sixteenth * 16));
        for (lane, line) in [kick, crack, bright].into_iter().enumerate() {
            for &pos in line {
                let delay = if pos % 2 == 1 && lane == 2 { swing } else { 0 };
                marks[lane].push(start + sixteenth * pos + delay);
            }
        }
    };
    for i in 0..48 {
        let start = i * 2 * RATE;
        match piece {
            0 if matches!(i,4..=11|16..=31|34..=43) => {
                let heavy = matches!(i,8..=11|16..=23|34..=43);
                let half = (24..32).contains(&i);
                let mut low = match (half, i % 2) {
                    (true, 0) => vec![0, 7],
                    (true, _) => vec![0, 6, 11],
                    _ => vec![0, 4, 8, 12],
                };
                if i % 8 == 7 {
                    low.push(14);
                }
                let snare: &[usize] = if half { &[8] } else { &[4, 12] };
                let air: Vec<_> = (0..16)
                    .filter(|n| n % 2 == 0 || (heavy && n % 8 != 3))
                    .collect();
                bar(start, 6000, &low, snare, &air, 430);
            }
            1 if matches!(i,6..=20|24..=31) => {
                let heavy = matches!(i,10..=17|24..=31);
                let low: &[usize] = if heavy {
                    &[0, 4, 8, 12]
                } else if i % 2 == 0 {
                    &[0, 6, 10]
                } else {
                    &[0, 5, 8, 14]
                };
                let air: Vec<_> = (0..16)
                    .filter(|n| n % 2 == 0 || heavy || *n == 11)
                    .collect();
                bar(i * 128000, 8000, low, &[4, 12], &air, 948);
            }
            2 if i < 8 => {
                for section in [32, 48, 92, 108] {
                    if i == 7 && section == 32 {
                        continue;
                    }
                    let all = section == 48 || section == 92;
                    let low: &[usize] = if all { &[0, 4, 8, 12] } else { &[0, 8] };
                    let air: Vec<_> = (0..16).filter(|n| section != 32 || n % 2 == 0).collect();
                    bar(section * RATE + start, 6000, low, &[4, 12], &air, 0);
                }
            }
            _ => (),
        }
    }
    for lane in &mut marks {
        lane.sort_unstable();
    }
    (windows, marks)
}

#[test]
#[ignore = "Verify hand-marked backbeats inside the full wordless mixes"]
fn mixed_accents() {
    for (piece, pcm) in pieces().into_iter().enumerate() {
        let (windows, grid) = arrangement_grid(piece);
        // Measure the actual visual launches against the kick track too.
        // A successful metrical estimate need not move the picture.
        let mut stats: [Vec<usize>; 4] = Default::default();
        let mut analyzer = Analyzer::new(RATE as f32);
        for (i, chunk) in pcm.chunks_exact(HOP).enumerate() {
            let sample = (i + 1) * HOP;
            analyzer.push(chunk, sample as f64 / RATE as f64);
            if !windows.iter().any(|&(a, b)| sample > a && sample <= b) {
                continue;
            }
            for (out, strength) in stats.iter_mut().zip(analyzer.music.rhythm.strikes) {
                if strength > 0. {
                    out.push(sample);
                }
            }
            if analyzer.music.journey.movement.marks[0][0] == 0. {
                stats[3].push(sample);
            }
        }
        for (lane, expected) in grid.iter().chain([&grid[0]]).enumerate() {
            let mut missed = Vec::new();
            let mut timings = Vec::new();
            let hits = &stats[lane];
            for &at in expected {
                if let Some(&sample) = hits.iter().find(|&&s| s > at && s - at <= RATE / 25) {
                    timings.push((sample - at) as f64 * 1000. / RATE as f64);
                } else {
                    missed.push(at as f64 / RATE as f64);
                }
            }
            let extra: Vec<_> = hits
                .iter()
                .filter(|&&s| !expected.iter().any(|&at| s > at && s - at <= RATE / 25))
                .map(|&n| n as f64 / RATE as f64)
                .collect();
            let total = expected.len();
            let found = timings.len();
            assert!(!timings.is_empty());
            println!("piece={} lane={lane} marked={total} matched={found} missed={} extra={} recall={:.3} precision={:.3} onset_samples_ms_p50={:.2} p95={:.2}",piece+1,missed.len(),extra.len(),found as f32/total as f32,found as f32/hits.len().max(1) as f32,super::percentile(&mut timings,0.5),super::percentile(&mut timings,0.95));
            println!("misses={missed:.3?} extras={extra:.3?}");
            // Real bass-note attacks also launch waves. Bound the extra
            // launches while keeping nearly every marked drum audible in motion.
            assert!(found * 100 >= [89, 84, 78, 97][lane] * total);
            assert!(found * 100 >= [0, 84, 91, 60][lane] * hits.len());
            assert!(super::percentile(&mut timings, 0.95) < [22., 15., 13., 22.][lane]);
        }
    }
}
