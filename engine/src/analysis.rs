//! All timestamps are monotonic seconds. No device or window types cross this boundary.
use rustfft::{num_complex::Complex32 as C, Fft, FftPlanner};
use std::f32::consts::TAU;
use std::sync::Arc;

pub const BANDS: usize = 128;
pub const ROWS: usize = 240;
pub const HOP: usize = 256;
const N: usize = 2048;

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
#[derive(Clone)]
pub struct Music {
    pub meter: Meter,
    pub waveform: [f32; HOP],
    pub spectrum: [f32; BANDS],
    pub history: Box<[[f32; BANDS]]>,
    pub next: usize,
    pub fraction: f32,
}
impl Music {
    /// Both sides of the handoff own fixed-sized history storage. Reuse it
    /// so publishing or reading a snapshot never allocates under the lock.
    pub fn update_from(&mut self, source: &Self) {
        self.meter = source.meter;
        self.spectrum = source.spectrum;
        self.waveform = source.waveform;
        self.next = source.next;
        self.fraction = source.fraction;
        self.history.copy_from_slice(&source.history);
    }
}
impl Default for Music {
    fn default() -> Self {
        Self {
            meter: Meter::default(),
            waveform: [0.; HOP],
            spectrum: [0.; BANDS],
            history: vec![[0.; BANDS]; ROWS].into_boxed_slice(),
            next: 0,
            fraction: 0.,
        }
    }
}
pub struct Analyzer {
    pub music: Music,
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
fn smooth(old: f32, new: f32, dt: f32, attack: f32, release: f32) -> f32 {
    let tau = if new > old { attack } else { release };
    new + (old - new) * (-dt / tau).exp()
}
impl Analyzer {
    pub fn new(rate: f32) -> Self {
        let fft = FftPlanner::new().plan_fft_forward(N);
        Self {
            music: Music::default(),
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
                m.waveform[i + HOP - N] = (s.re + s.im) * 0.5;
            }
        }
        let a = &mut m.meter;
        a.frames += HOP as u64;
        a.stamp = stamp;
        a.left = smooth(a.left, (rms.re / HOP as f32).sqrt(), dt, 0.004, 0.085);
        a.right = smooth(a.right, (rms.im / HOP as f32).sqrt(), dt, 0.004, 0.085);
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
            for k in (lo.ceil() as usize)..=(hi as usize).min(N / 2) {
                value = value.max(self.power[k]);
            }
            *v = value * (1. + 3.5 * (i as f32 / BANDS as f32).powi(2));
            peak = peak.max(*v);
        }
        self.peak = smooth(self.peak, peak, dt, 0.015, 1.65);
        let mut flux = 0.;
        let mut groups = [0_f32; 3];
        for (i, &v) in raw.iter().enumerate() {
            let x = ((v - 0.00005).max(0.) / self.peak).min(1.4);
            let level = (1. + 7. * x).ln() / 8_f32.ln();
            flux += (level - self.previous[i]).max(0.);
            self.previous[i] = level;
            let b = &mut m.spectrum[i];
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
        m.fraction += dt * 60.;
        if m.fraction >= 1. {
            m.history[m.next] = m.spectrum;
            m.next = (m.next + 1) % ROWS;
            m.fraction -= 1.;
        }
        a.analysis_us = start.elapsed().as_secs_f32() * 1e6;
    }
}
