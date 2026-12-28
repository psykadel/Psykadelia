use super::*;
use gpu::{Frame, Style};
use renderer::Renderer;

fn percentile(a: &mut [f64], p: f64) -> f64 {
    a.sort_unstable_by(f64::total_cmp);
    a[((a.len() - 1) as f64 * p).round() as usize]
}

// Small enough for a software Vulkan device. Exercise the live input queue,
// analysis, rendering and padded texture readback without a display or speakers.
#[test]
#[ignore = "Requires a graphics adapter (software is fine)"]
fn offscreen_smoke() {
    let mut renderer = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let (w, h) = (321, 180);
    let texture = renderer.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    let input = make_input_at(None, 0);
    // Hold the animation clock fixed while changing the audio.
    let mut draw = || {
        let meter = renderer.draw_latest(&input, 0., style, &target, w, h);
        let pixels = renderer.readback(&texture);
        assert_eq!(pixels.len(), (w * h * 4) as usize);
        (meter, pixels)
    };
    let (_, quiet) = draw();
    const FRAMES: u32 = 4096;
    let end = FRAMES as f64 / 48000.;
    fixture::tide_fixture(&input, 0, FRAMES, end);
    let start = Instant::now();
    while tide_meter(&input).stamp < end {
        assert!(start.elapsed() < Duration::from_secs(5), "analysis stalled");
        thread::sleep(Duration::from_millis(1));
    }
    let (meter, active) = draw();
    assert_eq!(meter.frames, u64::from(FRAMES));
    assert_eq!(meter.dropped, 0);
    assert!(meter.left > 0.);
    assert!(active
        .chunks_exact(4)
        .any(|p| p[..3].iter().any(|&v| v > 64)));
    assert!(active != quiet, "renderer returned a frozen frame");
}

#[test]
#[ignore = "Metal integration and wall-clock test"]
fn metal() {
    let seconds = std::env::var("SECONDS_TO_RUN")
        .unwrap_or("2".into())
        .parse::<f64>()
        .unwrap();
    let (w, h) = if cfg!(target_os = "linux") {
        (640, 360)
    } else if std::env::var("RETINA").as_deref() == Ok("1") {
        (3420, 2146)
    } else {
        (2880, 1864)
    };
    // Replay an early Special with the same seed used by the movie
    // renderer. A normal soak retains its deterministic opening.
    let seed = std::env::var("SHUFFLE_SEED")
        .map(|s| s.parse::<u64>().expect("SHUFFLE_SEED must be a u64"))
        .unwrap_or(0);
    let input = Arc::new(make_seeded_input(None, 0, seed));
    let mut r = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = r.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style::default();
    // Software drivers may compile on the first draw, before the timing run.
    #[cfg(target_os = "linux")]
    {
        r.draw_latest(&input, 0., style, &target, w, h);
        r.device.poll(wgpu::Maintain::Wait);
    }
    let mut render = Vec::new();
    let mut visits = Vec::new();
    let mut lag = Vec::new();
    let mut n = 0u64;
    let mut intervals = Vec::new();
    let mut prev = 0.;
    let mut last = 0;
    // Keep slow frame evidence until the end. Printing during a stall
    // would extend the very gap the test is trying to understand.
    let mut slow = Vec::with_capacity(128);
    let mut previous_frame = (0., 0., [0u32; 2]);
    let mut room = (std::env::var("HUE_PREVIEW").as_deref() == Ok("1")).then(hue::preview);
    let mut tick = 0;
    let start = Instant::now();
    let sender = input.clone();
    let producer = thread::spawn(move || {
        let mut samples = 0;
        while start.elapsed().as_secs_f64() < seconds {
            let end = (samples + 256) as f64 / 48000.;
            thread::sleep(Duration::from_secs_f64(end).saturating_sub(start.elapsed()));
            fixture::tide_fixture(&sender, samples, 256, end);
            samples += 256;
        }
    });
    while start.elapsed().as_secs_f64() < seconds {
        let t = start.elapsed().as_secs_f64();
        if n > 0 {
            let interval = (t - prev) * 1000.;
            intervals.push(interval);
            if interval > 25. || previous_frame.0 > 1000. / 60. {
                slow.push((n - 1, prev, interval, previous_frame));
            }
        }
        prev = t;
        if let Some(next) = &mut room {
            if (t * 40.) as u64 >= tick {
                let cue = next(&input.shared.music.lock().unwrap());
                input.shared.accents.publish(cue);
                tick = (t * 40.) as u64 + 1;
            }
        }
        let before = Instant::now();
        let meter = r.draw_latest(&input, t as f32, style, &target, w, h);
        let submitted = before.elapsed().as_secs_f64() * 1000.;
        r.device.poll(wgpu::Maintain::Wait);
        let elapsed = before.elapsed().as_secs_f64() * 1000.;
        render.push(elapsed);
        if let Some(cue) = r.displayed_special().filter(|c| c.amount > 0.) {
            visits.push((cue, elapsed));
        }
        previous_frame = (elapsed, submitted, r.displayed_scenes());
        lag.push((start.elapsed().as_secs_f64() - meter.stamp) * 1000.);
        n += 1;
        if t as u64 >= last + 30 || t + 0.017 >= seconds {
            println!("elapsed={t:.3} frames={n} drops={} render_ms_p50={:.3} p95={:.3} p99={:.3} lag_ms_p50={:.3} p95={:.3}",
            meter.dropped,percentile(&mut render,0.5),percentile(&mut render,0.95),percentile(&mut render,0.99),
            percentile(&mut lag,0.5),percentile(&mut lag,0.95));
            last = t as u64;
        }
        let deadline = Duration::from_secs_f64(n as f64 / 60.);
        if deadline > start.elapsed() {
            thread::sleep(deadline.saturating_sub(start.elapsed()));
        }
    }
    producer.join().unwrap();
    println!(
        "interval p50={:.3} p95={:.3} p99={:.3} max={:.3} ms, over 25 ms={}",
        percentile(&mut intervals, 0.5),
        percentile(&mut intervals, 0.95),
        percentile(&mut intervals, 0.99),
        percentile(&mut intervals, 1.),
        intervals.iter().filter(|&&x| x > 25.).count()
    );
    println!(
        "render >16.67ms={} lag_ms_p99={:.3}",
        render.iter().filter(|&&ms| ms > 1000. / 60.).count(),
        percentile(&mut lag, 0.99)
    );
    // Keep times from both fades separate from the fully covered frames.
    // Report after the producer stops, outside the measured interval.
    for kind in choreography::special::Special::ALL {
        for covered in [false, true] {
            let mut times: Vec<_> = visits
                .iter()
                .filter(|(c, _)| c.kind == kind && (c.amount >= 1.) == covered)
                .map(|(_, elapsed)| *elapsed)
                .collect();
            if !times.is_empty() {
                let label = if covered { "hold" } else { "fade" };
                println!(
                    "special={kind:?} {label} frames={} median_ms={:.3} p95={:.3} over25={}",
                    times.len(),
                    percentile(&mut times, 0.5),
                    percentile(&mut times, 0.95),
                    times.iter().filter(|&&t| t > 25.).count()
                );
            }
        }
    }
    // "Wait" includes the CPU thread's scheduling time while awaiting
    // completion. It is deliberately not presented as pure GPU execution.
    for (frame, t, gap, (total, submit, [a, b])) in slow {
        println!("slow frame={frame} t={t:.4} pair={a},{b} interval={gap:.3} submit={submit:.3} wait={:.3} outside={:.3} ms",
            total - submit, gap - total);
    }
    assert!(tide_meter(&input).dropped == 0);
    let bytes = r.readback(&texture);
    assert!(bytes.chunks_exact(4).any(|p| p[1] > 150));
    if let Ok(path) = std::env::var("FRAME_PATH") {
        std::fs::write(path, bytes).unwrap();
    }
    println!(
        "done {:.3}s {} frames, final meter {:?}",
        start.elapsed().as_secs_f64(),
        n,
        tide_meter(&input).frames
    );
}

#[test]
fn partial_tail_publishes_latest_hop() {
    // A 60 Hz producer at 48 kHz submits 3 full hops plus a 32-frame tail.
    // Enqueue the entire burst before the worker starts so the test is deterministic.
    let shared = Arc::new(Shared {
        wake: None,
        queue: ArrayQueue::new(32),
        quit: AtomicBool::new(false),
        dropped: AtomicU64::new(0),
        music: Mutex::new(Music::default()),
        accents: Default::default(),
    });
    for end in [256, 512, 768, 800] {
        assert!(shared
            .queue
            .push(Block {
                frames: [[0.2; 2]; HOP],
                len: if end == 800 { 32 } else { HOP },
                rate: 48000,
                end: end as f64 / 48000.
            })
            .is_ok());
    }
    let s = shared.clone();
    let input = Input {
        shared,
        worker: Some(thread::spawn(move || analyze(s, 0, 0))),
    };
    let now = Instant::now();
    while tide_meter(&input).frames == 0 && now.elapsed() < Duration::from_millis(50) {
        thread::sleep(Duration::from_millis(1));
    }
    let m = tide_meter(&input);
    assert_eq!(m.frames, 768);
    assert!((m.stamp - 0.016).abs() < 1e-7);
}

fn tone(hz: f32, rate: f32, seconds: f32) -> Analyzer {
    let mut a = Analyzer::new(rate);
    for k in 0..(rate * seconds / HOP as f32) as usize {
        let frames: [_; HOP] = std::array::from_fn(|i| {
            let sample = (std::f32::consts::TAU * hz * (k * HOP + i) as f32 / rate).sin();
            [sample * 0.5, -sample * 0.25]
        });
        a.push(&frames, ((k + 1) * HOP) as f64 / rate as f64);
    }
    a
}
#[test]
fn tone_bands_and_stereo() {
    for rate in [44100., 48000., 96000.] {
        for hz in [70., 940., 7200., 13000.] {
            let a = tone(hz, rate, 0.5);
            let (i, _) = a
                .music
                .spectrum
                .iter()
                .enumerate()
                .max_by(|(_, x), (_, y)| x.total_cmp(y))
                .unwrap();
            let measured = analysis::frequency(i as f32 + 0.5);
            assert!(
                (measured - hz).abs() < rate / 2048. + hz * 0.06,
                "{hz} @ {rate} measured {measured}"
            );
            assert!((a.music.meter.left / a.music.meter.right - 2.).abs() < 0.01);
            assert!(a.music.waveform.iter().flatten().any(|s| s.abs() > 0.08));
        }
    }
}
#[test]
fn anti_phase_does_not_cancel() {
    let mut a = Analyzer::new(48000.);
    let block: [_; HOP] = std::array::from_fn(|i| {
        let x = (i as f32 * std::f32::consts::TAU / 32.).sin();
        [x, -x]
    });
    for n in 0..30 {
        a.push(&block, n as f64);
    }
    assert!(a.music.meter.mid > 0.8);
}
#[test]
fn transient_and_quiet_decay() {
    let mut a = Analyzer::new(48000.);
    for n in 0..20 {
        a.push(&[[0.; 2]; HOP], n as f64);
    }
    assert_eq!(a.music.meter.onset, 0.);
    let mut impulse = [[0.; 2]; HOP];
    impulse[128] = [1., 1.];
    a.push(&impulse, 1.);
    for i in 0..4 {
        a.push(&[[0.; 2]; HOP], 1. + i as f64);
    }
    assert!(a.music.meter.onset > 0.4);
    for n in 0..1200 {
        a.push(&[[0.; 2]; HOP], n as f64);
    }
    assert!(a.music.meter.onset < 1e-4 && a.music.meter.energy < 1e-4);
    assert!(a
        .music
        .history
        .iter()
        .flatten()
        .all(|v| v.is_finite() && *v < 1e-4));
}
#[test]
fn four_second_history_wraps() {
    let a = tone(1200., 48000., 4.25);
    assert!((13..=15).contains(&a.music.next));
    assert!(a
        .music
        .history
        .iter()
        .all(|row| row.iter().any(|v| *v > 0.6)));
}
#[test]
fn reopening_the_input_and_changing_rate_keep_the_opening() {
    let picture = |input: &Input| {
        let j = input.shared.music.lock().unwrap().journey;
        assert_eq!((j.next, j.mix), (j.current, 0.));
        j.current
    };
    let first = picture(&make_input(None));
    assert_eq!(picture(&make_input(None)), first);

    let other = (first + 1) % choreography::WORLDS as u32;
    let input = make_input_at(None, other);
    assert_eq!(picture(&input), other);
    for (step, rate) in [44100, 48000, 96000].into_iter().enumerate() {
        let end = (step + 1) * HOP;
        input.push(&[[0.1; 2]; HOP], rate, end as f64 / rate as f64);
        let until = Instant::now() + Duration::from_secs(2);
        while tide_meter(&input).frames < end as u64 {
            assert!(Instant::now() < until, "no snapshot at {rate} Hz");
            thread::yield_now();
        }
        assert_eq!(picture(&input), other);
    }
}

#[test]
fn changing_rate_keeps_a_transition_in_motion() {
    let mut a = Analyzer::new(48000.);
    for k in 0..(48000 * 24 / HOP) {
        let frames: [_; HOP] = std::array::from_fn(|i| {
            let t = (k * HOP + i) as f32 / 48000.;
            let pulse = 0.32 * (-6. * (t % 0.5)).exp();
            [pulse * (std::f32::consts::TAU * 110. * t).sin(); 2]
        });
        a.push(&frames, ((k + 1) * HOP) as f64 / 48000.);
        if a.music.journey.mix > 0.3 {
            break;
        }
    }
    let before = a.music.journey;
    let travel = a.music.rhythm.travel;
    assert_ne!(before.current, before.next);
    assert!(before.mix > 0.);
    a.change_rate(44100.);
    a.push(&[[0.; 2]; HOP], a.music.meter.stamp + HOP as f64 / 44100.);
    let after = a.music.journey;
    assert_eq!((after.current, after.next), (before.current, before.next));
    assert!(after.mix > before.mix);
    assert!(a.music.rhythm.travel >= travel);
}

#[test]
fn reject_bad_rate_and_oversize_packet() {
    let input = unsafe { Box::from_raw(tide_input()) };
    unsafe {
        tide_push(&input, std::ptr::null(), 256, 0, 0.);
        tide_push(&input, std::ptr::null(), 257, 48000, 0.);
    }
    assert_eq!(tide_meter(&input).frames, 0);
}

#[test]
fn actual_kicks_launch_rings_and_missing_kicks_stay_empty() {
    use std::f32::consts::TAU;
    // Deliberately push and pull the timing, then omit beats once there
    // is a clear pulse. The clock may continue but no ring should launch.
    let swing_ms = [0, 5, -7, 2, -2, 8, -4, 1];
    for rate in [44100usize, 48000, 96000] {
        let mut analyzer = Analyzer::new(rate as f32);
        let mut starts = Vec::new();
        let mut input = vec![[0.; 2]; 17 * rate];
        for beat in 0..32 {
            if matches!(beat, 12 | 15 | 22 | 26) {
                continue;
            }
            let offset = 250 + beat as i32 * 500 + swing_ms[beat % 8];
            let start = offset as usize * rate / 1000;
            starts.push(start);
            for (i, frame) in input[start..start + rate / 3].iter_mut().enumerate() {
                let t = i as f32 / rate as f32;
                let x = (TAU * (43. * t + 1.26 * (1. - (-45. * t).exp()))).sin();
                let kick = x * 0.53 * (-19. * t).exp();
                *frame = [kick, kick * 0.83];
            }
        }
        let mut rings = Vec::new();
        let mut locked_during_rest = false;
        for (i, hop) in input.chunks_exact(HOP).enumerate() {
            let end = (i + 1) * HOP;
            analyzer.push(hop, end as f64 / rate as f64);
            let m = &analyzer.music;
            if m.journey.ripples[0] == 0. {
                rings.push(end);
            }
            if end >= 63 * rate / 10 && end < 66 * rate / 10 {
                locked_during_rest |= m.rhythm.lock > 0.5;
            }
        }
        assert!(locked_during_rest);
        assert_eq!(rings.len(), starts.len(), "rate {rate}, launches {rings:?}");
        let mut latest = 0;
        for (start, end) in starts.iter().zip(&rings) {
            assert!(end >= start, "predicted an unheard hit");
            latest = latest.max(end - start);
        }
        println!(
            "rate {rate} actual hits {} ring launches {} max input {:.2} ms",
            starts.len(),
            rings.len(),
            latest as f64 * 1000. / rate as f64
        );
        assert!(latest * 1000 < 18 * rate);
    }
}

#[test]
fn callback_boundaries_preserve_rhythm_and_scene_timing() {
    // Feed identical samples in complete hops and irregular partial blocks.
    // Include multiple beat boundaries and at least one scene transition.
    let mut even = Analyzer::new(48000.);
    let mut uneven = Analyzer::new(48000.);
    let mut changed = false;
    let mut n = 0;
    for _ in 0..240 {
        let frames: [_; 4096] = std::array::from_fn(|i| {
            let t = ((n + i) % 24000) as f32 / 48000.;
            let low = (std::f32::consts::TAU * 52. * t).sin() * (-9. * t).exp();
            [0.45 * low, -0.36 * low]
        });
        for (i, hop) in frames.chunks_exact(HOP).enumerate() {
            even.push(hop, (n + (i + 1) * HOP) as f64 / 48000.);
        }
        let mut pos = 0;
        for len in [127, 33, 250, 13, 256, 79].into_iter().cycle() {
            let end = (pos + len).min(frames.len());
            uneven.push(&frames[pos..end], (n + end) as f64 / 48000.);
            pos = end;
            if pos == frames.len() {
                break;
            }
        }
        n += frames.len();
        let (a, b) = (&even.music, &uneven.music);
        assert_eq!(a.meter.stamp, b.meter.stamp);
        assert_eq!(a.spectrum, b.spectrum);
        assert_eq!(a.edge, b.edge);
        assert_eq!(a.rhythm.sub, b.rhythm.sub);
        assert_eq!(a.rhythm.bpm, b.rhythm.bpm);
        assert_eq!(a.rhythm.phase, b.rhythm.phase);
        assert_eq!(a.rhythm.pattern, b.rhythm.pattern);
        assert_eq!(a.journey.ripples, b.journey.ripples);
        assert_eq!(a.journey.current, b.journey.current);
        assert_eq!(a.journey.next, b.journey.next);
        assert_eq!(a.journey.mix, b.journey.mix);
        changed |= a.journey.next != a.journey.current;
    }
    assert!(changed && even.music.rhythm.lock > 0.5);
}

#[path = "studio.rs"]
mod studio;

#[test]
fn spatial_spectrum_preserves_separated_instruments() {
    use std::f32::consts::TAU;
    for rate in [44100., 48000., 96000.] {
        let mut a = Analyzer::new(rate);
        let frequency = [215., 1840., 6600., 12300.];
        for i in 0..(rate as usize / HOP) {
            let samples: [_; HOP] = std::array::from_fn(|j| {
                let phase = TAU * (i * HOP + j) as f32 / rate;
                let [left, right, mid, side] = frequency.map(|f: f32| (phase * f).sin() * 0.18);
                [left + mid + side, right + mid - side]
            });
            a.push(&samples, ((i + 1) * HOP) as f64 / rate as f64);
        }
        for (i, f) in frequency.iter().enumerate() {
            let k = (0..analysis::BANDS)
                .min_by(|&a, &b| {
                    (analysis::frequency(a as f32 + 0.5) - f)
                        .abs()
                        .total_cmp(&(analysis::frequency(b as f32 + 0.5) - f).abs())
                })
                .unwrap();
            let b = a.music.bands[k];
            println!("rate {rate} tone {f} pan {:.3} side {:.3}", b.pan, b.side);
            let expected = [(-1., 0.5), (1., 0.5), (0., 0.), (0., 1.)][i];
            assert!((b.pan - expected.0).abs() < 0.084);
            assert!((b.side - expected.1).abs() < 0.084);
            assert!(b.broad > 0.025 && b.accent < 0.16);
            let last = (a.music.next + analysis::ROWS - 1) % analysis::ROWS;
            let packed = a.music.retained[last][k].to_le_bytes();
            assert!((packed[0] as f32 / 127.5 - 1. - b.pan).abs() < 0.03);
        }
    }
}
