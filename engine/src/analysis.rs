//! All timestamps are monotonic seconds. No device or window types cross this boundary.
use crate::choreography::{Conductor, Journey};
use crate::harmony::{HarmonicTracker, Harmony};
use crate::partials::Partials;
use crate::rhythm::{Listener, Rhythm};
use crate::voice::{VocalTracker, Voice};
use rustfft::{num_complex::Complex32 as C, Fft, FftPlanner};
use std::f32::consts::TAU;
use std::ops::Range;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;

#[path = "attack.rs"]
mod attack;

pub const BANDS: usize = 128;
pub const ROWS: usize = 240;
pub const HOP: usize = 256;
pub const SCOPE: usize = 256;
const N: usize = 2048;

/// Spatial and transient information for a single log-frequency interval.
/// The level itself is kept at full precision in Music::spectrum.
#[derive(Clone, Copy, Debug, Default)]
pub struct Band {
    /// Left to right, with zero in the middle.
    pub pan: f32,
    /// Energy in the difference signal. Zero is mono, one is inverse phase.
    pub side: f32,
    pub accent: f32,
    pub broad: f32,
}

impl Band {
    // The history is only needed at 60 Hz. Each sample consumes one word,
    // decoded in the material shader using unpack4x8unorm.
    fn pack(self) -> u32 {
        let byte = |v: f32| (v * 255. + 0.5) as u8;
        u32::from_le_bytes([
            byte(self.pan * 0.5 + 0.5),
            byte(self.side),
            byte(self.accent),
            byte(self.broad),
        ])
    }
}

#[derive(Clone, Copy, Default)]
#[repr(C)]
pub struct Meter {
    pub stamp: f64,
    pub frames: u64,
    pub dropped: u64,
    pub left: f32,
    pub right: f32,
    pub bass: f32,
    pub mid: f32,
    pub treble: f32,
    pub onset: f32,
    pub energy: f32,
    pub analysis_us: f32,
}

/// A ring index alone cannot distinguish an idle stream from one or more
/// complete laps. A new analyzer (including a rate change) starts a new ring.
#[derive(Clone, Copy, Default)]
pub(crate) struct HistoryStamp {
    stream: u64,
    rows: u64,
}

impl HistoryStamp {
    fn new() -> Self {
        static NEXT: AtomicU64 = AtomicU64::new(1);
        Self {
            stream: NEXT.fetch_add(1, Ordering::Relaxed),
            rows: 0,
        }
    }

    pub(crate) fn changes_since(self, previous: Self) -> [Range<usize>; 2] {
        let count = self.rows.wrapping_sub(previous.rows);
        if self.stream == 0 || self.stream != previous.stream || count >= ROWS as u64 {
            return [0..ROWS, 0..0];
        }
        let start = (previous.rows % ROWS as u64) as usize;
        let end = start + count as usize;
        [start..end.min(ROWS), 0..end.saturating_sub(ROWS)]
    }
}

#[derive(Clone)]
pub struct Music {
    pub meter: Meter,
    pub rhythm: Rhythm,
    pub journey: Journey,
    pub voice: Voice,
    pub harmony: Harmony,
    pub upper: [f32; 12],
    pub waveform: [[f32; 2]; SCOPE],
    pub spectrum: [f32; BANDS],
    /// Full spectrum plus new energy that has not reached the main window yet.
    pub edge: [f32; BANDS],
    pub history: Box<[[f32; BANDS]]>,
    pub bands: [Band; BANDS],
    pub detail: [u32; BANDS],
    pub retained: Box<[[u32; BANDS]]>,
    /// Row 0 is the current lead. Rows 1..=ROWS match the spectrum history.
    pub pitch_track: Box<[[f32; 4]]>,
    pub next: usize,
    pub fraction: f32,
    pub(crate) stamp: HistoryStamp,
}
impl Music {
    fn copy_current(&mut self, source: &Self) {
        self.meter = source.meter;
        self.rhythm = source.rhythm;
        self.journey = source.journey;
        self.voice = source.voice;
        self.harmony = source.harmony;
        self.upper = source.upper;
        self.spectrum = source.spectrum;
        self.edge = source.edge;
        self.bands = source.bands;
        self.detail = source.detail;
        self.waveform = source.waveform;
        self.next = source.next;
        self.fraction = source.fraction;
    }

    /// Arbitrary snapshots can edit any row, even without advancing the head.
    pub fn update_from(&mut self, source: &Self) {
        self.copy_current(source);
        self.history.copy_from_slice(&source.history);
        self.retained.copy_from_slice(&source.retained);
        self.pitch_track.copy_from_slice(&source.pitch_track);
        self.stamp = HistoryStamp::default();
    }

    /// Only the analyzer and its published snapshots have append-only history.
    /// Neither handoff needs to allocate or recopy untouched rows under the lock.
    pub(crate) fn update_live_from(&mut self, source: &Self) {
        self.copy_current(source);
        self.pitch_track[0] = source.pitch_track[0];
        for rows in source.stamp.changes_since(self.stamp) {
            if rows.is_empty() {
                continue;
            }
            self.history[rows.clone()].copy_from_slice(&source.history[rows.clone()]);
            self.retained[rows.clone()].copy_from_slice(&source.retained[rows.clone()]);
            let pitch = rows.start + 1..rows.end + 1;
            self.pitch_track[pitch.clone()].copy_from_slice(&source.pitch_track[pitch]);
        }
        self.stamp = source.stamp;
    }
}
impl Default for Music {
    fn default() -> Self {
        Self {
            meter: Meter::default(),
            rhythm: Rhythm::default(),
            journey: Journey::default(),
            voice: Voice::default(),
            harmony: Harmony::default(),
            upper: [0.; 12],
            waveform: [[0.; 2]; SCOPE],
            spectrum: [0.; BANDS],
            edge: [0.; BANDS],
            history: vec![[0.; BANDS]; ROWS].into_boxed_slice(),
            bands: [Band::default(); BANDS],
            detail: [Band::default().pack(); BANDS],
            pitch_track: vec![[0.; 4]; ROWS + 1].into_boxed_slice(),
            retained: vec![[Band::default().pack(); BANDS]; ROWS].into_boxed_slice(),
            next: 0,
            fraction: 0.,
            stamp: HistoryStamp::default(),
        }
    }
}
pub struct Analyzer {
    pub music: Music,
    listener: Listener,
    attack: Option<attack::Attack>,
    conductor: Conductor,
    partials: Partials,
    voice: VocalTracker,
    harmony: HarmonicTracker,
    fft: Arc<dyn Fft<f32>>,
    scratch: Vec<C>,
    samples: [C; N],
    window: [f32; N],
    bins: [C; N],
    power: [f32; N / 2 + 1],
    edges: [f32; BANDS + 1],
    previous: [f32; BANDS],
    rate: f32,
    pos: usize,
    floor: f32,
    since: f32,
    peak: f32,
}
pub fn frequency(i: f32) -> f32 {
    32.0 * (18000.0_f32 / 32.0).powf(i / BANDS as f32)
}

// A stereo oscilloscope. Trigger both pens from the louder channel so
// opposite polarities and small time differences survive alignment. Look
// back at most one bass period, entirely inside the existing FFT window.
fn scope(samples: &[C; N], head: usize, rate: f32, meter: &Meter, out: &mut [[f32; 2]; SCOPE]) {
    let peak = meter.left.max(meter.right);
    if peak < 0.0001 {
        out.fill([0.; 2]);
        return;
    }
    let at = |i: usize| samples[(head + i) % N];
    let channel = |z: C| {
        if meter.left >= meter.right {
            z.re
        } else {
            z.im
        }
    };
    let span = (rate * 0.009).min((N / 2) as f32);
    let last = N - 2 - span.ceil() as usize;
    let first = last.saturating_sub((0.021 * rate) as usize);
    let mut start = last as f32;
    let mut armed = false;
    for i in (first..last).rev() {
        let (a, b) = (channel(at(i)), channel(at(i + 1)));
        armed |= b > 0.45 * peak;
        if armed && a <= 0. && b > 0. {
            start = i as f32 - a / (b - a);
            break;
        }
        if b < -0.45 * peak {
            armed = false;
        }
    }
    let gain = 1. / (0.008 + 1.42 * peak);
    for (i, pair) in out.iter_mut().enumerate() {
        let t = start + span * (i as f32 / (SCOPE - 1) as f32);
        let k = t as usize;
        let z = (at(k) + (at(k + 1) - at(k)) * t.fract()) * gain;
        *pair = [z.re, z.im].map(|x| x / (1. + x.abs()));
    }
}

fn smooth(old: f32, new: f32, dt: f32, attack: f32, release: f32) -> f32 {
    let tau = if new > old { attack } else { release };
    new + (old - new) * (-dt / tau).exp()
}
impl Analyzer {
    pub fn new(rate: f32) -> Self {
        let fft = FftPlanner::new().plan_fft_forward(N);
        Self {
            music: Music {
                stamp: HistoryStamp::new(),
                ..Music::default()
            },
            listener: Listener::new(rate),
            // At quad rates the main transform already spans at most 16 ms.
            attack: (rate <= 128000.).then(|| attack::Attack::new(rate)),
            conductor: Conductor::default(),
            partials: Partials::new(rate),
            voice: VocalTracker::default(),
            harmony: HarmonicTracker::default(),
            scratch: vec![C::default(); fft.get_inplace_scratch_len()],
            fft,
            samples: [C::default(); N],
            window: std::array::from_fn(|i| 0.5 - 0.5 * (TAU * i as f32 / N as f32).cos()),
            bins: [C::default(); N],
            power: [0.; N / 2 + 1],
            edges: std::array::from_fn(|i| frequency(i as f32) * N as f32 / rate),
            previous: [0.; BANDS],
            rate,
            pos: 0,
            floor: 0.,
            since: 1.,
            peak: 0.12,
        }
    }
    pub(crate) fn set_shuffle_seed(&mut self, seed: u64) {
        self.conductor.shuffle_seed = seed;
    }

    pub(crate) fn change_rate(&mut self, rate: f32) {
        // Only the filters and sample history depend on the device format.
        // Keep the tour, even if the device changed halfway through a fold.
        let mut fresh = Self::new(rate);
        fresh.music.meter.frames = self.music.meter.frames;
        fresh.music.journey = self.music.journey;
        fresh.listener.resume_motion(&self.listener);
        std::mem::swap(&mut fresh.conductor, &mut self.conductor);
        *self = fresh;
    }

    pub fn push(&mut self, stereo: &[[f32; 2]], end: f64) -> bool {
        let mut changed = false;
        for (i, &[l, r]) in stereo.iter().enumerate() {
            self.samples[self.pos] = C::new(l, r);
            self.pos = (self.pos + 1) % N;
            if self.pos % HOP == 0 {
                self.analyze(end - (stereo.len() - 1 - i) as f64 / self.rate as f64);
                changed = true;
            }
        }
        changed
    }

    // X = FFT(left + i*right). Recombine a pair of mirrored bins to
    // recover each channel. Do this only at the peak of each log band.
    fn spatial(bins: &[C; N], k: usize) -> (f32, f32) {
        let pos = bins[k];
        let mirror = bins[N - k].conj();
        let left = pos + mirror;
        let right = (pos - mirror) * C::new(0., -1.);
        let l = left.norm_sqr();
        let r = right.norm_sqr();
        let norm = 1. / (l + r + 0.0004);
        ((r - l) * norm, (left - right).norm_sqr() * 0.5 * norm)
    }
    fn analyze(&mut self, stamp: f64) {
        let start = std::time::Instant::now();
        let dt = HOP as f32 / self.rate;
        let m = &mut self.music;
        let mut rms = C::default();
        for i in 0..N {
            let s = self.samples[(i + self.pos) % N];
            self.bins[i] = s * self.window[i];
            if i >= N - HOP {
                rms += C::new(s.re * s.re, s.im * s.im);
            }
        }
        let a = &mut m.meter;
        a.frames += HOP as u64;
        a.stamp = stamp;
        a.left = smooth(a.left, (rms.re / HOP as f32).sqrt(), dt, 0.004, 0.085);
        a.right = smooth(a.right, (rms.im / HOP as f32).sqrt(), dt, 0.004, 0.085);
        scope(&self.samples, self.pos, self.rate, a, &mut m.waveform);
        // Pack L and R into one complex FFT. Average powers of mirrored bins
        // so even phase-inverted stereo remains visible.
        self.fft
            .process_with_scratch(&mut self.bins, &mut self.scratch);
        for i in 1..=N / 2 {
            self.power[i] = (0.5 * (self.bins[i].norm_sqr() + self.bins[N - i].norm_sqr())).sqrt()
                * 4.
                / N as f32;
        }
        let mut raw = [0.; BANDS];
        let mut loudest = [0; BANDS];
        let mut peak = 0.025_f32;
        for (i, v) in raw.iter_mut().enumerate() {
            let lo = self.edges[i];
            let hi = self.edges[i + 1];
            let mid = 0.5 * (lo + hi);
            if mid >= (N / 2) as f32 {
                continue;
            }
            let j = mid as usize;
            let mut value = self.power[j] + mid.fract() * (self.power[j + 1] - self.power[j]);
            let mut bin = (mid.round() as usize).clamp(1, N / 2);
            for k in (lo.ceil() as usize)..=(hi as usize).min(N / 2) {
                if self.power[k] > value {
                    value = self.power[k];
                    bin = k;
                }
            }
            loudest[i] = bin;
            *v = value * (1. + 3.5 * (i as f32 / BANDS as f32).powi(2));
            peak = peak.max(*v);
        }
        self.peak = smooth(self.peak, peak, dt, 0.015, 1.65);
        let mut flux = 0.;
        let mut groups = [0_f32; 3];
        let side_blend = 1. - (-dt / 0.038).exp();
        let tail = (-dt / 0.067).exp();
        for (i, &v) in raw.iter().enumerate() {
            let x = ((v - 0.00005).max(0.) / self.peak).min(1.4);
            let level = (1. + 7. * x).ln() / 8_f32.ln();
            flux += (level - self.previous[i]).max(0.);
            self.previous[i] = level;
            let b = &mut m.spectrum[i];
            let detail = &mut m.bands[i];
            let (pan, side) = Self::spatial(&self.bins, loudest[i].max(1));
            let weight = (level * 9.).min(1.);
            detail.pan += side_blend * (pan * weight - detail.pan);
            detail.side += side_blend * (side * weight - detail.side);
            detail.accent = (detail.accent * tail).max(((level - *b) * 2.15).min(1.));
            *b = smooth(*b, level, dt, 0.009, 0.128);
            let group = if i < 37 {
                0
            } else if i < 95 {
                1
            } else {
                2
            };
            groups[group] = groups[group].max(*b);
        }
        // Two box sums produce a broad triangular envelope. Clamp the ends
        // so a sub-bass fundamental retains its weight nearest the seam.
        let mut prefix = [0.; BANDS + 1];
        for (i, &level) in m.spectrum.iter().enumerate() {
            prefix[i + 1] = prefix[i] + level;
        }
        let mut averaged = [0.; BANDS + 1];
        for i in 0..BANDS {
            let lo = i.saturating_sub(3);
            let hi = (i + 4).min(BANDS);
            averaged[i + 1] = averaged[i] + (prefix[hi] - prefix[lo]) / (hi - lo) as f32;
        }
        for (i, band) in m.bands.iter_mut().enumerate() {
            let lo = i.saturating_sub(3);
            let hi = (i + 4).min(BANDS);
            band.broad = (averaged[hi] - averaged[lo]) / (hi - lo) as f32;
            m.detail[i] = band.pack();
        }
        [a.bass, a.mid, a.treble] = groups;
        self.since += dt;
        a.onset *= (-dt / 0.16).exp();
        // Refine the same attack as it reaches the center of the Hann window.
        // Keep the refractory interval anchored at the first detected hop.
        if self.since < 0.026 {
            a.onset = a.onset.max((flux * 0.4).min(1.));
        } else if self.since > 0.095 && flux > self.floor * 2.1 + 0.35 {
            a.onset = (flux * 0.4).min(1.);
            self.since = 0.;
        }
        self.floor = smooth(self.floor, flux, dt, 0.08, 0.22);
        let rms_norm = ((a.left + a.right) * 4.0).min(1.);
        let fullness = m.spectrum.iter().sum::<f32>() / BANDS as f32;
        a.energy = smooth(
            a.energy,
            (0.48 * rms_norm + 1.5 * fullness).min(1.),
            dt,
            0.11,
            0.48,
        );
        // pos always lands on a HOP boundary, so this slice cannot straddle the wrap.
        let end = if self.pos == 0 { N } else { self.pos };
        self.listener.step(
            &self.samples[end - HOP..end],
            &m.spectrum,
            &m.harmony,
            dt,
            &mut m.rhythm,
        );
        let block = &self.samples[end - HOP..end];
        // High, diffuse consonant noise near a centered lead is distinct
        // from a bright, hard-panned cymbal. Use the unsmoothed spectrum.
        let mut hiss = 0.;
        for (i, &bin) in self.previous.iter().enumerate().take(120).skip(93) {
            let b = m.bands[i];
            hiss += bin * (1. - b.side).max(0.) * (1. - b.pan.abs()).max(0.);
        }
        let air = (hiss / 3.1).min(1.) * (1. - 0.68 * m.rhythm.glitter);
        self.partials.push(
            block,
            |tones, delta| {
                self.voice.step(tones, air, delta, &mut m.voice);
                crate::harmony::upper_notes(tones, delta, &mut m.upper);
                m.pitch_track[0] = m.voice.contour();
            },
            |tones, delta| self.harmony.step(tones, delta, &mut m.harmony),
        );
        self.harmony.glide(dt, &mut m.harmony);
        m.fraction += dt * 60.;
        if m.fraction >= 1. {
            m.history[m.next] = m.spectrum;
            m.retained[m.next] = m.detail;
            m.pitch_track[m.next + 1] = m.pitch_track[0];
            m.next = (m.next + 1) % ROWS;
            m.stamp.rows += 1;
            m.fraction -= 1.;
        }
        self.conductor.step(
            &m.rhythm,
            &m.spectrum,
            &m.voice,
            &m.harmony,
            dt,
            &mut m.journey,
        );
        m.edge = m.spectrum;
        if let Some(attack) = &mut self.attack {
            let scale = self
                .peak
                .max(1.07 * ((rms.re + rms.im) / HOP as f32).sqrt());
            attack.advance(&self.samples, self.pos, scale, &mut m.edge);
        }
        a.analysis_us = start.elapsed().as_secs_f32() * 1e6;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn history_changes_track_laps_wraps_and_input_switches() {
        let first = HistoryStamp::new();
        let at = |n: usize| HistoryStamp {
            rows: n as u64,
            ..first
        };
        let full = [0..ROWS, 0..0];
        assert_eq!(at(1).changes_since(first), [0..1, 0..0]);
        assert_eq!(at(9).changes_since(at(9)), [9..9, 0..0]);
        assert_eq!(
            at(ROWS + 3).changes_since(at(ROWS - 1)),
            [ROWS - 1..ROWS, 0..3]
        );
        assert_eq!(at(ROWS + 7).changes_since(at(7)), full);
        assert_eq!(at(ROWS * 3 + 9).changes_since(at(7)), full);
        assert_eq!(at(3).changes_since(at(4)), full);
        assert_eq!(first.changes_since(HistoryStamp::new()), full);
        assert_eq!(
            HistoryStamp::default().changes_since(Default::default()),
            full
        );
    }

    #[test]
    fn published_history_matches_full_snapshots_after_stalls_and_restarts() {
        let mut a = Analyzer::new(48000.);
        let mut shared = Music::default();
        let mut latest = Music::default();
        let check = |dst: &Music, src: &Music| {
            assert_eq!(dst.next, src.next);
            assert_eq!(dst.fraction, src.fraction);
            assert_eq!(dst.meter.stamp, src.meter.stamp);
            assert_eq!(dst.spectrum, src.spectrum);
            assert_eq!(dst.edge, src.edge);
            assert_eq!(dst.waveform, src.waveform);
            assert_eq!(dst.detail, src.detail);
            assert_eq!(dst.history, src.history);
            assert_eq!(dst.retained, src.retained);
            assert_eq!(dst.pitch_track, src.pitch_track);
        };
        for hop in 0..1700 {
            let samples: [_; HOP] = std::array::from_fn(|i| {
                let phase = (hop * HOP + i) as f32 * 0.037;
                [phase.sin(), 0.5 * phase.cos()]
            });
            a.push(&samples, (hop + 1) as f64 * HOP as f64 / 48000.);
            if hop % 2 == 0 {
                shared.update_live_from(&a.music);
                check(&shared, &a.music);
            }
            // Let the renderer miss a whole lap, then read some rows twice.
            if !(400..1220).contains(&hop) {
                latest.update_live_from(&shared);
                check(&latest, &shared);
            }
        }
        a.change_rate(96000.);
        shared.update_live_from(&a.music);
        latest.update_live_from(&shared);
        check(&latest, &a.music);
        let mut custom = a.music.clone();
        custom.history[42][32] = 0.37;
        latest.update_from(&custom);
        check(&latest, &custom);
        a.music.pitch_track[0][0] = 1.;
        shared.update_live_from(&a.music);
        latest.update_live_from(&shared);
        check(&latest, &a.music);
    }
}

#[cfg(test)]
mod scope_tests {
    use super::*;

    #[test]
    fn shared_trigger_keeps_phase_and_pitch_across_sample_rates_and_wraps() {
        let mut reference = None;
        for rate in [8000., 44100., 48000., 96000.] {
            let mut a = Analyzer::new(rate);
            for hop in 0..24 {
                let samples: [_; HOP] = std::array::from_fn(|i| {
                    let phase = (hop * HOP + i) as f32 * TAU * 250. / rate;
                    [0.15 * phase.cos(), 0.32 * phase.sin()]
                });
                a.push(&samples, (hop + 1) as f64 * HOP as f64 / rate as f64);
                if hop < 16 {
                    continue;
                }
                let trace = a.music.waveform;
                assert!(trace[0][0] > 0.25 && trace[0][1].abs() < 0.001);
                assert!(trace[16][1] > 0.33);
                let first = reference.get_or_insert(trace);
                for (x, y) in trace.iter().flatten().zip(first.iter().flatten()) {
                    assert!((x - y).abs() < 0.04, "unstable trace at {rate} Hz");
                }
            }
        }
    }

    #[test]
    fn inverse_polarity_survives_and_silence_clears_both_channels() {
        let mut a = Analyzer::new(48000.);
        let input: [_; HOP] = std::array::from_fn(|i| {
            let x = 0.4 * (TAU * i as f32 / 64.).sin();
            [x, -x]
        });
        for i in 1..=20 {
            a.push(&input, i as f64 * HOP as f64 / 48000.);
        }
        assert!(a.music.waveform.iter().any(|v| v[0] > 0.45));
        for [l, r] in a.music.waveform {
            assert_eq!(l, -r);
        }
        a.push(&[[0., 0.]; N], 0.15);
        assert_eq!(a.music.waveform, [[0.; 2]; SCOPE]);
        a.change_rate(384000.);
        a.push(&input, 0.151);
        assert!(a
            .music
            .waveform
            .iter()
            .flatten()
            .all(|x| x.is_finite() && x.abs() <= 1.));
    }
}
