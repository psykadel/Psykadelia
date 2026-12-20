//! Synthetic scores and in-memory light frames only. No bridge or credential store.
use super::super::{Action, Area, Worker};
use super::*;
use crate::{analysis::Analyzer, fixture, HOP};

const ID: &str = "12345678-90ab-cdef-1234-567890abcdef";
fn settings(level: Level) -> Settings {
    Settings {
        level,
        ..Default::default()
    }
}
fn room(level: Level) -> Room {
    let speakers = [(2, 0., 1.), (7, -1., 0.), (4, 1., 0.), (9, 0., -1.)];
    let channels = speakers.map(|(channel_id, x, y)| Channel {
        channel_id,
        position: Position { x, y, z: 0. },
    });
    Room::new(ID, &channels, level)
}
fn peaks(frame: &[u8]) -> [f32; 4] {
    std::array::from_fn(|i| {
        let start = 53 + 7 * i;
        frame[start..start + 6]
            .chunks_exact(2)
            .map(|x| u16::from_be_bytes([x[0], x[1]]) as f32 / 65535.)
            .fold(0., f32::max)
    })
}

#[test]
fn synthetic_music_drives_each_intensity_and_preserves_channel_ids() {
    let mut analyzer = Analyzer::new(48000.);
    let levels = [Level::Low, Level::Medium, Level::High];
    let mut rooms = levels.map(room);
    let mut energy = [0.; 3];
    let mut max_delta = [0_f32; 3];
    let mut previous = [[0_f32; 4]; 3];
    let mut samples = 0;
    for i in 1..=200 {
        while samples < i * 1200 {
            let block: [_; HOP] = std::array::from_fn(|j| fixture::signal((samples + j) as u64));
            samples += HOP;
            analyzer.push(&block, samples as f64 / 48000.);
        }
        let score = Score::from_music(&analyzer.music);
        for (k, room) in rooms.iter_mut().enumerate() {
            let frame = room.next(&score, settings(levels[k]), 0.025);
            assert_eq!(&frame[..9], b"HueStream");
            assert_eq!(&frame[9..16], &[2, 0, i as u8, 0, 0, 0, 0]);
            assert_eq!(&frame[16..52], ID.as_bytes());
            assert_eq!(frame.len(), 80);
            assert_eq!([frame[52], frame[59], frame[66], frame[73]], [2, 7, 4, 9]);
            let rgb = peaks(frame);
            for (value, old) in rgb.iter().zip(previous[k]) {
                assert!(*value <= [0.3501, 0.7001, 1.][k]);
                max_delta[k] = max_delta[k].max((value - old).abs());
                energy[k] += value;
            }
            previous[k] = rgb;
        }
    }
    assert!(energy[0] > 5. && energy[1] > energy[0] && energy[2] > energy[1]);
    assert!(max_delta[0] < 0.007 && max_delta[1] < 0.042 && max_delta[2] < 0.076);
}

#[test]
fn height_and_stereo_sweeps_follow_position_and_tempo() {
    for vertical in [false, true] {
        let channels = [0., -1., 1.].map(|p| Channel {
            channel_id: (p + 1.) as u8,
            position: if vertical {
                Position {
                    z: p,
                    ..Default::default()
                }
            } else {
                Position {
                    x: p,
                    ..Default::default()
                }
            },
        });
        for beat in [0.4, 0.65] {
            let mut score = Score::from_music(&Music::default());
            score.audible = true;
            score.pan = 0.9;
            score.drop = 1.;
            score.beat = beat;
            let mut lamps = Room::new(ID, &channels, Level::High);
            let mut peaks = [(0., 0.); 3];
            for i in 0..90 {
                lamps.next(&score, settings(Level::High), 0.025);
                for lamp in &lamps.lamps {
                    if lamp.rgb[2] > 0.9 && lamps.cue.color[3] > 0.95 {
                        let axis = usize::from(vertical);
                        let expected = 0.84 * (lamp.id as f32 - 1.);
                        assert!((lamps.cue.focus[axis] - expected).abs() < 0.1);
                        assert_eq!(lamps.cue.focus[3], if vertical { 1. } else { -1. });
                    }
                    let peak = &mut peaks[lamp.id as usize];
                    if lamp.rgb[2] > peak.0 {
                        *peak = (lamp.rgb[2], i as f32 * 0.025);
                    }
                }
            }
            // The sweep climbs from below, or starts at the louder right channel.
            if !vertical {
                peaks.reverse();
            }
            assert!(
                peaks.iter().all(|p| p.0 > 0.85),
                "beat={beat} vertical={vertical}: {peaks:?}"
            );
            for pair in peaks.windows(2) {
                assert!(
                    (pair[1].1 - pair[0].1 - beat).abs() < 0.08,
                    "beat={beat} vertical={vertical}: {peaks:?}"
                );
            }
        }
    }
}

#[test]
fn bass_moves_from_screen_to_back_and_stereo_tracks_position() {
    let mut m = crate::Music::default();
    m.meter.left = 0.3;
    let mut score = Score::from_music(&m);
    let mut lamps = room(Level::High);
    for _ in 0..80 {
        lamps.next(&score, settings(Level::High), 0.025);
    }
    score.journey.movement.marks[1][0] = 1.;
    let mut arrivals = [0; 4];
    let mut highest = [0.; 4];
    for i in 0..26 {
        score.journey.movement.marks[0][0] = i as f32 * 0.025;
        let values = peaks(lamps.next(&score, settings(Level::High), 0.025));
        for j in 0..4 {
            if values[j] > highest[j] {
                highest[j] = values[j];
                arrivals[j] = i;
            }
        }
    }
    assert!(arrivals[0] < arrivals[1] && arrivals[1] < arrivals[3]);
    score.pan = 1.;
    score.journey.movement.marks[1][0] = 0.;
    for _ in 0..100 {
        lamps.next(&score, settings(Level::Medium), 0.025);
    }
    let right = peaks(lamps.next(&score, settings(Level::Medium), 0.025));
    assert!(right[2] > right[1]);
    score.pan = -1.;
    for _ in 0..100 {
        lamps.next(&score, settings(Level::Medium), 0.025);
    }
    let left = peaks(lamps.next(&score, settings(Level::Medium), 0.025));
    assert!(left[1] > left[2]);
}

#[test]
fn changing_intensity_blends_and_silence_releases_after_thirty_seconds() {
    let mut score = Score::from_music(&crate::Music::default());
    score.audible = true;
    score.energy = 1.;
    let mut lamps = room(Level::High);
    for _ in 0..100 {
        lamps.next(&score, settings(Level::High), 0.025);
    }
    let old = peaks(lamps.next(&score, settings(Level::High), 0.025));
    let next = peaks(lamps.next(&score, settings(Level::Low), 0.025));
    assert!((old[0] - next[0]).abs() < 0.03);
    score.audible = false;
    for _ in 0..1198 {
        lamps.next(&score, settings(Level::Low), 0.025);
    }
    assert!(!lamps.finished());
    let dim = peaks(lamps.next(&score, settings(Level::Low), 0.025));
    assert!(dim.iter().all(|v| *v > 0. && *v < 0.05));
    lamps.next(&score, settings(Level::Low), 0.05);
    assert!(lamps.finished());
}

#[test]
fn picker_keeps_off_first_and_sorts_areas_even_after_a_selection() {
    let mut worker = Worker::default();
    worker.prefs = serde_json::from_value(serde_json::json!({"bridge":"old","area":ID})).unwrap();
    for (id, name) in [(ID, "Theater"), ("b", "Bedroom"), ("a", "attic")] {
        worker.areas.push(
            serde_json::from_value(serde_json::json!({
                "id": id, "metadata": {"name": name}, "status": "inactive", "channels": []
            }))
            .unwrap(),
        );
    }
    let view = worker.menu(true);
    assert_eq!(view.rows[0].text, "Off");
    assert!(matches!(view.rows[0].action, Some(Action::Off)));
    for (row, (name, id)) in
        view.rows[1..4]
            .iter()
            .zip([("attic", "a"), ("Bedroom", "b"), ("Theater", ID)])
    {
        assert_eq!(row.text, name);
        assert!(matches!(&row.action, Some(Action::Start(area)) if area == id));
    }
    assert!(view.rows[4].action.is_none());
}

#[test]
fn picker_remembers_lighting_and_ignores_a_legacy_area() {
    let initial = Worker::default();
    assert_eq!(initial.lighting().spatial, Spatial::Low);
    assert!(initial.lighting().level == Level::Medium);
    let mut worker = Worker {
        prefs: serde_json::from_value(serde_json::json!({
            "bridge": "001788fffe123456", "area": ID
        }))
        .unwrap(),
        ..Default::default()
    };
    let area: Area = serde_json::from_value(serde_json::json!({
        "id":ID,"metadata":{"name":"Theater"},"status":"inactive",
        "channels":[{"channel_id":2,"position":{"x":0.0,"y":1.0,"z":0.1}}]
    }))
    .unwrap();
    assert!(area.usable());
    worker.areas.push(area);
    let view = worker.menu(true);
    assert!(view.rows[0].checked && !view.active);
    assert_eq!(view.rows[1].text, "Theater");
    assert!(view
        .rows
        .iter()
        .any(|r| r.checked && r.text == "Intensity · Medium"));
    let choices: Vec<_> = view
        .rows
        .iter()
        .filter(|r| r.text.starts_with("Spatial Accents"))
        .map(|r| r.text.as_str())
        .collect();
    assert_eq!(
        choices,
        [
            "Spatial Accents Off",
            "Spatial Accents Low",
            "Spatial Accents Medium",
            "Spatial Accents High",
            "Spatial Accents Always"
        ]
    );
    assert!(!view.rows.iter().any(|r| r.text.starts_with("Frequency")));
    assert!(view
        .rows
        .iter()
        .any(|r| r.checked && r.text == "Spatial Accents Low"));
    for name in [
        "Intensity · High",
        "Spatial Accents Medium",
        "Cap Brightness (25%)",
        "Spatial Accents Off",
        "Spatial Accents Always",
    ] {
        let menu = worker.menu(true);
        let row = menu.rows.iter().find(|r| r.text == name).unwrap();
        assert!(!row.checked);
        let Some(Action::Lighting(next)) = row.action else {
            panic!()
        };
        worker.set_lighting(next);
        let updated = worker.menu(false);
        assert_eq!(
            updated
                .rows
                .iter()
                .filter(|r| r.checked && r.text.starts_with("Spatial Accents"))
                .count(),
            1
        );
        assert!(updated.rows.iter().any(|r| r.checked && r.text == name));
    }
    let saved = serde_json::to_value(&worker.prefs).unwrap();
    assert_eq!(saved["bridge"], "001788fffe123456");
    assert_eq!(saved["cap_brightness"], true);
    assert!(saved.get("area").is_none());
    assert!(!worker.prefs.can_resume());
    assert!(worker.lighting().level == Level::High);
    assert_eq!(worker.lighting().spatial, Spatial::Always);
    let reopened = Worker {
        prefs: serde_json::from_value(saved).unwrap(),
        ..Default::default()
    };
    assert!(reopened.lighting().cap_brightness);
    assert_eq!(reopened.lighting(), worker.lighting());
    assert!(!reopened.menu(true).active);
    assert!(!serde_json::to_string(&view).unwrap().contains(ID));
}

#[tokio::test]
async fn successful_selection_and_each_setting_survive_quit_but_off_cancels_resume() {
    use super::super::Preferences;
    use std::ffi::{c_char, CStr};
    static SAVED: std::sync::Mutex<Vec<u8>> = std::sync::Mutex::new(Vec::new());
    extern "C" fn record(raw: *const c_char) {
        *SAVED.lock().unwrap() = unsafe { CStr::from_ptr(raw) }.to_bytes().to_vec();
    }
    let read = || serde_json::from_slice::<Preferences>(&SAVED.lock().unwrap()).unwrap();
    let input = crate::Input::start();
    let mut worker = Worker {
        save_prefs: Some(record),
        ..Default::default()
    };
    let bridge = "001788fffe123456";
    worker.remember_area(bridge, ID.into()).await.unwrap();
    assert!(read().can_resume());
    for name in [
        "Intensity · Low",
        "Spatial Accents Always",
        "Cap Brightness (25%)",
    ] {
        let menu = worker.menu(false);
        let row = menu.rows.iter().find(|row| row.text == name).unwrap();
        worker
            .act(&input.shared, row.action.clone().unwrap())
            .await
            .unwrap();
        assert_eq!(read().lighting, worker.lighting());
    }
    // A failed switch, sleep and teardown must not behave like clicking Off.
    assert!(worker
        .act(&input.shared, Action::Start("missing".into()))
        .await
        .is_err());
    worker.act(&input.shared, Action::Suspend).await.unwrap();
    drop(worker);
    let mut worker = Worker {
        prefs: read(),
        save_prefs: Some(record),
        ..Default::default()
    };
    assert!(worker.prefs.can_resume());
    assert_eq!(worker.prefs.bridge, bridge);
    assert_eq!(worker.prefs.resume_area, ID);
    let area = |id: &str, name: &str| {
        serde_json::from_value(serde_json::json!({
            "id": id, "metadata": {"name": name}, "status": "inactive",
            "channels": [{"channel_id": 1}]
        }))
        .unwrap()
    };
    // The original name now belongs to another room. Only follow the ID.
    worker
        .areas
        .push(area("12345678-90ab-cdef-1234-567890abcdea", "Theater"));
    assert!(worker.resume_action().is_none());
    worker.areas.push(area(ID, "Renamed"));
    assert!(matches!(worker.resume_action(), Some(Action::Start(id)) if id == ID));
    let settings = Settings {
        level: Level::Low,
        spatial: Spatial::Always,
        cap_brightness: true,
    };
    assert_eq!(worker.lighting(), settings);
    worker.act(&input.shared, Action::Off).await.unwrap();
    assert!(!read().can_resume());
    assert!(worker.resume_action().is_none());
    assert_eq!(read().lighting, settings);
}

#[cfg(target_os = "macos")]
#[test]
fn automatic_open_skips_unconfigured_off_and_legacy_settings() {
    use super::super::ffi::tide_hue_open;
    use std::ffi::{c_char, CString};
    extern "C" fn unused(_: *const c_char) {}
    let input = crate::Input::start();
    for json in [
        None,
        Some("{}"),
        Some(r#"{"bridge":"001788fffe123456","cap_brightness":true}"#),
        Some(r#"{"bridge":"001788fffe123456","area":"12345678-90ab-cdef-1234-567890abcdef"}"#),
        Some(r#"{"bridge":"001788fffe123456","resume_area":"invalid"}"#),
    ] {
        let raw = json.map(|s| CString::new(s).unwrap());
        let ptr = raw.as_ref().map_or(std::ptr::null(), |s| s.as_ptr());
        assert!(unsafe { tide_hue_open(&input, ptr, 1, unused) }.is_null());
    }
}

#[cfg(target_os = "macos")]
#[test]
fn mac_imports_hue_settings_once_and_keeps_credentials_out_of_defaults() {
    use super::super::{Preferences, VAULT};
    use std::ffi::{c_char, CStr};
    static WRITES: std::sync::Mutex<Vec<Vec<u8>>> = std::sync::Mutex::new(Vec::new());
    extern "C" fn record(raw: *const c_char) {
        let json = unsafe { CStr::from_ptr(raw) }.to_bytes().to_vec();
        WRITES.lock().unwrap().push(json);
    }
    let denied = Preferences::restore(None, Some(record), || Err(VAULT));
    assert!(matches!(denied, Err(VAULT)));
    assert!(WRITES.lock().unwrap().is_empty());

    let prefs = Preferences::restore(None, Some(record), || {
        Ok(Some(
            serde_json::from_value(serde_json::json!({
                "bridge":"old", "area":ID, "cap_brightness":true,
                "username":"ignore", "clientkey":"ignore"
            }))
            .unwrap(),
        ))
    })
    .unwrap();
    assert!(prefs.lighting.cap_brightness);
    let saved = WRITES.lock().unwrap().pop().unwrap();
    assert_eq!(
        serde_json::from_slice::<serde_json::Value>(&saved).unwrap(),
        serde_json::json!({"bridge":"old","level":"Medium","spatial":"Low","cap_brightness":true})
    );
    let reopened = Preferences::restore(
        Some(serde_json::from_slice(&saved).unwrap()),
        Some(record),
        || panic!("reopening Hue must skip the old keychain settings"),
    )
    .unwrap();
    assert!(WRITES.lock().unwrap().is_empty());
    let mut worker = Worker {
        prefs: reopened,
        save_prefs: Some(record),
        ..Default::default()
    };
    let settings = Settings {
        cap_brightness: false,
        ..worker.lighting()
    };
    tokio::runtime::Builder::new_current_thread()
        .build()
        .unwrap()
        .block_on(worker.act(&crate::Input::start().shared, Action::Lighting(settings)))
        .unwrap();
    let saved = WRITES.lock().unwrap().pop().unwrap();
    assert_eq!(
        serde_json::from_slice::<serde_json::Value>(&saved).unwrap(),
        serde_json::json!({"bridge":"old","level":"Medium","spatial":"Low","cap_brightness":false})
    );
}

#[test]
fn synthetic_song_has_sparse_medium_accents_and_an_overlapping_white_orbit() {
    let mut analyzer = Analyzer::new(48000.);
    let mut samples = 0;
    let mut lamps = room(Level::Medium);
    let mut plain = room(Level::Medium);
    let medium = Settings {
        spatial: Spatial::Medium,
        ..Default::default()
    };
    let off = Settings {
        spatial: Spatial::Off,
        ..Default::default()
    };
    let mut onsets = vec![];
    let mut previous = -2.;
    let mut orbit = vec![];
    let mut overlap = false;
    // Sixty-plus kicks with a quieter passage and one strong return at 12s.
    for i in 1..=40 * 36 {
        while samples < i * 1200 {
            let block: [_; HOP] = std::array::from_fn(|j| {
                let t = (samples + j) as u64;
                let gain = if (9..12).contains(&(t / 48000)) {
                    0.12
                } else {
                    1.0
                };
                fixture::signal(t).map(|v| v * gain)
            });
            samples += HOP;
            analyzer.push(&block, samples as f64 / 48000.);
        }
        let score = Score::from_music(&analyzer.music);
        lamps.next(&score, medium, 0.025);
        plain.next(&score, off, 0.025);
        assert_eq!(plain.cue, Default::default());
        let time = i as f32 * 0.025;
        if (8. ..12.).contains(&time) || (20. ..27.).contains(&time) {
            assert_eq!(lamps.cue, Default::default(), "idle at {time}");
        }
        let changed = lamps.lamps.iter().zip(&plain.lamps).any(|(l, r)| {
            l.rgb
                .into_iter()
                .zip(r.rgb)
                .any(|(a, b)| (a - b).abs() > 0.05)
        });
        if changed {
            if time - previous > 1. {
                onsets.push(time);
            }
            previous = time;
        }
        if time < 8. {
            let mut bright = 0;
            for lamp in &lamps.lamps {
                let white = lamp.rgb.into_iter().fold(1., f32::min);
                if white > 0.55 && orbit.last() != Some(&lamp.id) {
                    orbit.push(lamp.id);
                }
                if white > 0.18 {
                    bright += 1;
                }
            }
            overlap |= bright == 2;
        }
    }
    assert_eq!(onsets.len(), 3, "{onsets:?}");
    assert!((2.0..3.0).contains(&onsets[0]));
    assert!((12.0..12.3).contains(&onsets[1]));
    assert!(onsets[2] >= 28.0);
    assert_eq!(orbit, [2, 4, 9, 7, 2]); // front, right, back, left, front
    assert!(overlap);
}

#[test]
fn spatial_frequency_controls_repeat_spacing_independently_of_intensity() {
    // One eligible musical event per second, sampled at an exact binary interval.
    // Count passes from the actual black frames sent to the selected channels.
    for (spatial, bass_gap, peak_gap) in [
        (Spatial::Low, 32, 18),
        (Spatial::Medium, 16, 9),
        (Spatial::High, 8, 5),
    ] {
        for level in [Level::Low, Level::Medium, Level::High] {
            for is_peak in [false, true] {
                let mut lamps = room(level);
                let opts = Settings {
                    spatial,
                    ..settings(level)
                };
                let mut score = Score::from_music(&Music::default());
                score.audible = true;
                score.energy = 0.85;
                score.bass = 0.9;
                let mut black = false;
                let mut passes = vec![];
                for tick in 0..68 * 32 {
                    let second = tick / 32;
                    let cue = second >= 3 && tick % 32 == 0;
                    score.drop = if is_peak && cue { 0.9 } else { 0. };
                    score.journey.movement.marks[1][0] = if !is_peak && cue { 1. } else { 0. };
                    let dark = peaks(lamps.next(&score, opts, 1. / 32.)) == [0.; 4];
                    if dark && !black {
                        passes.push(second);
                    }
                    black = dark;
                }
                let gap = if is_peak { peak_gap } else { bass_gap };
                assert_eq!(passes, (3..68).step_by(gap).collect::<Vec<_>>());
            }
        }
    }
}

#[test]
fn an_already_lit_area_goes_black_then_only_the_moving_pool_is_lit() {
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.energy = 1.;
    let mut lamps = room(Level::Medium);
    let opts = Settings {
        cap_brightness: true,
        ..Default::default()
    };
    for _ in 0..80 {
        lamps.next(&score, opts, 0.025);
    }
    let before = peaks(lamps.next(&score, opts, 0.025));
    assert!(before.iter().all(|v| *v > 0.2 && *v <= 0.25));
    score.drop = 1.;
    let mut frames = vec![];
    for _ in 0..180 {
        frames.push(peaks(lamps.next(&score, opts, 0.025)));
    }
    let dark = frames.iter().position(|values| *values == [0.; 4]).unwrap();
    assert!((1..=8).contains(&dark));
    assert_eq!(frames[dark + 1], [0.; 4]);
    let first = frames[dark..].iter().find(|v| v[0] > 0.2).unwrap();
    assert_eq!(first[3], 0.); // Back wall fully dark when the front lamp lights up.
    let back = frames[dark..].iter().find(|v| v[3] > 0.2).unwrap();
    assert_eq!(back[0], 0.);
    assert!(frames.iter().flatten().all(|v| *v <= 0.25));
    assert_eq!(frames.last(), Some(&before));
}

#[test]
fn cap_limits_the_next_packet_and_all_spatial_highlights() {
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.energy = 1.;
    score.drop = 1.;
    let mut lamps = room(Level::High);
    let mut high = settings(Level::High);
    for _ in 0..20 {
        lamps.next(&score, high, 0.025);
    }
    assert!(peaks(lamps.next(&score, high, 0.025))[0] > 0.8);
    high.cap_brightness = true;
    let mut highest = [0_f32; 4];
    // Follow the highlight through a full four-beat orbit back to the front.
    for _ in 0..80 {
        let values = peaks(lamps.next(&score, high, 0.025));
        for (max, value) in highest.iter_mut().zip(values) {
            assert!(value <= 0.25);
            *max = max.max(value);
        }
    }
    assert!(highest.iter().all(|peak| *peak > 0.24));
    high.cap_brightness = false;
    let released = peaks(lamps.next(&score, high, 0.025))[0];
    assert!(released > 0.25 && released <= 0.325);
}

#[test]
fn always_crossfades_individual_lamps_through_tied_rows_and_changes_palette() {
    let channels = [7, 3, 5, 9, 0, 4, 2, 8, 1, 6].map(|id| Channel {
        channel_id: id,
        position: Position {
            x: if id % 2 == 0 { -1. } else { 1. },
            y: 1. - (id / 2) as f32 * 0.5,
            z: 0.,
        },
    });
    let mut lamps = Room::new(ID, &channels, Level::High);
    let opts = Settings {
        spatial: Spatial::Always,
        cap_brightness: true,
        ..settings(Level::High)
    };
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.level = 1.;
    let mut depth_order = vec![];
    let mut colors = [false; 3];
    for i in 0..=480 {
        score.phase = Some((i % 20) as f32 / 20.);
        lamps.next(&score, opts, 0.025);
        if i < 20 {
            continue;
        }
        let mut lit = vec![];
        for lamp in &lamps.lamps {
            let peak = lamp.rgb.into_iter().fold(0., f32::max);
            assert!(peak <= 0.25);
            if peak > 0.001 {
                lit.push(lamp);
            }
        }
        assert!((1..=2).contains(&lit.len()), "tick {i}, lit {}", lit.len());
        if i % 10 != 0 {
            continue;
        }
        assert_eq!(lit.len(), 1, "tick {i}");
        let lamp = lit[0];
        assert!(
            lamp.rgb.iter().any(|&v| v > 0.24),
            "tick {i}: {:?}",
            lamp.rgb
        );
        if i <= 120 {
            assert!(lamp.rgb.iter().all(|&v| v > 0.24));
        } else if i <= 220 {
            depth_order.push(lamp.id);
            assert!(lamp.rgb.iter().any(|&v| v < 0.12));
            for (present, v) in colors.iter_mut().zip(lamp.rgb) {
                *present |= v > 0.24;
            }
        }
    }
    assert_eq!(depth_order, [0, 1, 3, 2, 4, 5, 7, 6, 8, 9]);
    assert_eq!(colors, [true; 3]);
    score.audible = false;
    for _ in 0..40 {
        lamps.next(&score, opts, 0.025);
    }
    assert!(lamps.lamps.iter().all(|lamp| lamp.rgb == [0.; 3]));
}

#[test]
fn chase_runs_three_complete_laps_with_one_channel_per_packet() {
    // Shuffled bridge IDs in clockwise order from the screen. At 120 BPM a
    // lap takes two beats, or five 25 ms frames for each of these eight lamps.
    let channels = [3, 0, 5, 2, 7, 4, 6, 1].map(|id| {
        let angle = std::f32::consts::TAU * id as f32 / 8.;
        Channel {
            channel_id: id,
            position: Position {
                x: angle.sin(),
                y: angle.cos(),
                z: 0.,
            },
        }
    });
    // Always reaches the chase on beat 9.5, then reverses 19 beats later.
    // In High the third drop is at 12s and the chase lands on the next beat.
    for (spatial, capped, start, direction) in [
        (Spatial::Always, false, 190, 1),
        (Spatial::Always, true, 570, -1),
        (Spatial::High, true, 500, 1),
    ] {
        let mut lamps = Room::new(ID, &channels, Level::Medium);
        let opts = Settings {
            spatial,
            cap_brightness: capped,
            ..Default::default()
        };
        let mut score = Score::from_music(&Music::default());
        score.audible = true;
        score.level = 1.;
        score.energy = 1.;
        for tick in 0..=start + 125 {
            score.phase = Some((tick % 20) as f32 / 20.);
            score.drop = if tick % 240 == 0 { 1. } else { 0. };
            let frame = lamps.next(&score, opts, 0.025);
            if tick < start {
                continue;
            }
            let mut lit = frame[52..]
                .chunks_exact(7)
                .filter(|c| c[1..].iter().any(|&b| b != 0));
            if tick == start + 125 {
                // The normal crossfade or ambient field resumes after lap three.
                assert!(lit.count() >= 2);
            } else if tick <= start + 120 {
                let lamp = lit.next().expect("no blackout between turns");
                assert!(lit.next().is_none(), "overlap at tick {tick}");
                let step = (tick - start + 2) / 5;
                assert_eq!(lamp[0], ((direction * step + 24) % 8) as u8, "tick {tick}");
                let peak = lamp[1..]
                    .chunks_exact(2)
                    .map(|v| u16::from_be_bytes([v[0], v[1]]))
                    .max()
                    .unwrap();
                assert!(peak > 12000);
                assert!(!capped || peak <= 16383);
                let angle = std::f32::consts::TAU * lamp[0] as f32 / 8.;
                let rgb: [f32; 3] = std::array::from_fn(|i| {
                    u16::from_be_bytes([lamp[1 + 2 * i], lamp[2 + 2 * i]]) as f32 / 65535.
                });
                let cue = lamps.cue;
                assert_eq!(cue.focus[2..], [0., 0.]);
                assert!((cue.focus[0] - 0.84 * angle.sin()).abs() < 0.0001);
                assert!((cue.focus[1] - 0.84 * angle.cos()).abs() < 0.0001);
                for (c, sent) in cue.color.iter().zip(rgb) {
                    assert!((c * cue.color[3].powi(2) - sent).abs() < 1. / 65535.);
                }
            }
        }
    }
}

#[test]
fn switching_to_always_without_a_drop_sweeps_even_unpositioned_channels() {
    let channels = [8, 2, 6].map(|channel_id| Channel {
        channel_id,
        position: Position::default(),
    });
    let mut lamps = Room::new(ID, &channels, Level::Medium);
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.level = 1.;
    let mut opts = Settings {
        cap_brightness: true,
        ..Default::default()
    };
    let mut order = vec![];
    for tick in 0..160 {
        score.phase = Some((tick % 20) as f32 / 20.);
        opts.spatial = match tick {
            0..40 => Spatial::Off,
            40..110 => Spatial::Always,
            _ => Spatial::Low,
        };
        lamps.next(&score, opts, 0.025);
        if tick == 39 || tick == 159 {
            assert!(lamps.lamps.iter().all(|l| l.rgb != [0.; 3]));
        }
        if (60..110).contains(&tick) && tick % 20 == 0 {
            for lamp in &lamps.lamps {
                if lamp.rgb[0] > 0.20 {
                    order.push(lamp.id);
                } else {
                    assert!(lamp.rgb.iter().all(|&value| value < 0.001));
                }
            }
        }
    }
    assert_eq!(order, [2, 6, 8]);
}

#[test]
fn synthetic_recording_peaks_line_up_with_the_played_kicks() {
    // Measure the encoded lamp values against known note times, through the
    // entire analyzer. No tempo or phase information is supplied to the room.
    for bpm in [90., 120., 150.] {
        let mut analyzer = Analyzer::new(48000.);
        let mut rooms = [false, true].map(|cap_brightness| {
            let settings = Settings {
                spatial: Spatial::Always,
                cap_brightness,
                ..Default::default()
            };
            (room(Level::Medium), settings, Vec::new())
        });
        let mut sample = 0;
        for frame in 1..=480 {
            // Only complete blocks already played at this frame are available.
            while sample + HOP <= frame * 1200 {
                let block: [_; HOP] = std::array::from_fn(|j| {
                    fixture::signal(((sample + j) as f32 * bpm / 120.) as u64)
                });
                sample += HOP;
                analyzer.push(&block, sample as f64 / 48000.);
            }
            let score = Score::from_music(&analyzer.music);
            for (lamps, opts, signal) in &mut rooms {
                let output = lamps.next(&score, *opts, 0.025);
                signal.push(peaks(output).into_iter().fold(0., f32::max));
            }
        }
        for (_, opts, signal) in rooms {
            let mut offsets = vec![];
            for beat in 1.. {
                let at = beat as f32 * 60. / bpm;
                if at < 4. {
                    continue;
                }
                if at > 11.8 {
                    break;
                }
                let center = (at * 40.).round() as usize - 1;
                let peak = (center - 6..=center + 6)
                    .max_by(|&a, &b| signal[a].total_cmp(&signal[b]))
                    .unwrap();
                offsets.push(((peak + 1) as f32 * 0.025 - at).abs());
            }
            let worst = offsets.iter().copied().fold(0., f32::max);
            let mean = offsets.iter().sum::<f32>() / offsets.len() as f32;
            println!(
                "{bpm} BPM (cap {}): mean {:.1}ms, worst {:.1}ms",
                opts.cap_brightness,
                mean * 1000.,
                worst * 1000.
            );
            assert!(mean < 0.030 && worst < 0.060, "{offsets:?}");
        }
    }
}

#[test]
fn moving_highlight_stays_on_the_grid_through_a_tempo_change() {
    let mut lamps = room(Level::Medium);
    let opts = Settings {
        cap_brightness: true,
        spatial: Spatial::Always,
        ..Default::default()
    };
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.level = 1.;
    // Start between beats. Accelerate in the middle of the white orbit.
    let mut beat = 0.33_f32;
    let mut arrivals = 0;
    let mut max_error = 0_f32;
    for i in 0..240 {
        let dt = [0.022, 0.028, 0.025][i % 3];
        score.beat = if i < 60 { 0.625 } else { 0.40 };
        beat += dt / score.beat;
        score.phase = Some(beat.fract());
        let peak = peaks(lamps.next(&score, opts, dt))
            .into_iter()
            .fold(0., f32::max);
        if beat > 0.95 && (beat - beat.round()).abs() <= 0.033 {
            assert!(peak > 0.21, "beat={beat} peak={peak}");
            arrivals += 1;
        }
        if peak > 0.224 {
            max_error = max_error.max((beat - beat.round()).abs() * score.beat);
        }
    }
    assert!(arrivals >= 10);
    assert!(max_error <= 0.027, "peak was {max_error}s off beat");
}

#[test]
fn front_to_back_wave_and_live_return_to_original_colors() {
    let channels = [0., -1., 1.].map(|y| Channel {
        channel_id: (y + 1.) as u8,
        position: Position {
            y,
            ..Default::default()
        },
    });
    let mut lamps = Room::new(ID, &channels, Level::High);
    let mut plain = Room::new(ID, &channels, Level::High);
    let mut score = Score::from_music(&Music::default());
    score.audible = true;
    score.swell = 0.7;
    score.level = 0.9;
    let mut lit = settings(Level::High);
    let off = Settings {
        spatial: Spatial::Off,
        ..lit
    };
    let mut order = vec![];
    for i in 0..180 {
        if i == 60 {
            lit = off;
        }
        lamps.next(&score, lit, 0.025);
        plain.next(&score, off, 0.025);
        if i >= 60 {
            assert_eq!(lamps.cue, Default::default());
        } else if i > 20 {
            assert!(lamps.cue.focus[2] > 0.);
        }
        for lamp in &lamps.lamps {
            if lamp.rgb[0] > 0.8 && order.last() != Some(&lamp.id) {
                order.push(lamp.id);
            }
        }
    }
    assert_eq!(order, [2, 1, 0]);
    for (lamp, original) in lamps.lamps.iter().zip(&plain.lamps) {
        for (a, b) in lamp.rgb.into_iter().zip(original.rgb) {
            assert!((a - b).abs() < 0.001);
        }
    }
}

#[test]
fn chase_trail_follows_the_packet_without_delaying_or_relighting_it() {
    let lamp = |x, color| crate::gpu::RoomLight {
        focus: [x, 0., 0., 0.],
        color,
        ..Default::default()
    };
    let left = lamp(-0.8, [1., 0., 0., 0.8]);
    let right = lamp(0.8, [0., 0., 1., 0.5]);
    let start = with_trail(left, Default::default(), 0.025, 0.95);
    assert_eq!(start.trail, [left.focus; 2]);
    let next = with_trail(right, start, 0.025, 0.);
    assert_eq!(next.focus, right.focus);
    assert_eq!(next.color, right.color);
    assert!(left.focus[0] < next.trail[1][0]);
    assert!(next.trail[1][0] < next.trail[0][0] && next.trail[0][0] < right.focus[0]);
    assert!(next.echo[0] > next.echo[2]);
    assert_eq!(next.echo[3], 0.);
    let mut settled = next;
    for _ in 0..40 {
        settled = with_trail(right, settled, 0.025, 0.);
    }
    assert!((settled.trail[1][0] - right.focus[0]).abs() < 0.005);
    let reverse = with_trail(left, settled, 0.025, 0.1);
    assert!(reverse.trail[1][0] > reverse.trail[0][0]);
    assert_eq!(with_trail(left, settled, 0.15, 0.95), start);
    assert_eq!(
        with_trail(Default::default(), next, 0.025, 0.1),
        Default::default()
    );
}

#[test]
fn room_light_requires_a_live_lit_packet() {
    let feed = super::super::AccentFeed::default();
    let mut lamps = room(Level::High);
    let mut score = Score::from_music(&Music::default());
    let opts = Settings {
        spatial: Spatial::Always,
        ..settings(Level::High)
    };
    score.audible = true;
    score.level = 1.;
    for i in 0..=20 {
        lamps.next(&score, opts, 0.025);
        if i == 0 {
            assert_eq!(lamps.cue, Default::default());
        }
    }
    assert!(lamps.cue.color[3] > 0.);
    assert_eq!(feed.latest(), Default::default());
    feed.publish(lamps.cue);
    assert_eq!(feed.latest(), lamps.cue);
    feed.0.lock().unwrap().as_mut().unwrap().0 -= std::time::Duration::from_millis(150);
    assert_eq!(feed.latest(), Default::default());
    feed.publish(lamps.cue);
    score.audible = false;
    lamps.next(&score, opts, 0.025);
    feed.publish(lamps.cue);
    assert_eq!(feed.latest(), Default::default());
}
