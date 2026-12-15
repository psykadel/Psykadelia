use super::*;
use gpu::{Frame, Style};
use renderer::Renderer;

fn percentile(a: &mut [f64], p: f64) -> f64 {
    a.sort_unstable_by(f64::total_cmp);
    a[((a.len() - 1) as f64 * p).round() as usize]
}
#[test]
#[ignore = "Metal integration and wall-clock test"]
fn metal() {
    let seconds = std::env::var("SECONDS_TO_RUN")
        .unwrap_or("2".into())
        .parse::<f64>()
        .unwrap();
    let (w, h) = if std::env::var("RETINA").as_deref() == Ok("1") {
        (3420, 2146)
    } else {
        (2880, 1864)
    };
    let input = Arc::new(unsafe { Box::from_raw(tide_input()) });
    let mut r = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
    let texture = r.offscreen(w, h);
    let target = texture.create_view(&Default::default());
    let style = Style {
        motion: 1.,
        curl: 1.,
        hue: 0.,
        bloom: 1.,
        trails: 1.,
    };
    let mut render = Vec::new();
    let mut lag = Vec::new();
    let mut n = 0u64;
    let mut intervals = Vec::new();
    let mut prev = 0.;
    let mut last = 0;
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
            intervals.push((t - prev) * 1000.);
        }
        prev = t;
        let before = Instant::now();
        let meter = r.draw_latest(&input, t as f32, style, &target, w, h);
        r.device.poll(wgpu::Maintain::Wait);
        render.push(before.elapsed().as_secs_f64() * 1000.);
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
        worker: Some(thread::spawn(move || analyze(s))),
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
            assert!(a.music.waveform.iter().any(|s| s.abs() > 0.08));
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
fn reject_bad_rate_and_oversize_packet() {
    let input = unsafe { Box::from_raw(tide_input()) };
    unsafe {
        tide_push(&input, std::ptr::null(), 256, 0, 0.);
        tide_push(&input, std::ptr::null(), 257, 48000, 0.);
    }
    assert_eq!(tide_meter(&input).frames, 0);
}

#[path = "studio.rs"]
mod studio;
