//! A second, slower lens on the same samples for tonal detail.
//!
//! The main spectrum always runs at the device rate. Here an anti-aliased
//! integer decimator keeps a similar 60 ms lookback at 44.1, 48, 96 and
//! 192 kHz. Its passband only needs the lower partials. All scratch memory
//! is allocated when the device format changes, outside the audio callback.
//! Two windows share one decimated stream. The longer one resolves close
//! notes in chords. It never delays the live spectrum or the voice tracker.
use rustfft::{num_complex::Complex32 as C, Fft, FftPlanner};
use std::f32::consts::{PI, TAU};
use std::sync::Arc;

const MAX_PEAKS: usize = 144;

#[derive(Clone, Copy, Default, Debug)]
pub struct Peak {
    pub hz: f32,
    /// Peak amplitude across the two channels, phase-independent.
    pub level: f32,
    /// Coherent part of this partial, reduced for wide/reverberant sound.
    pub center: f32,
    /// Prominence relative to the nearby floor, not absolute loudness.
    pub clarity: f32,
    /// Left to right power balance.
    pub pan: f32,
}

pub struct Peaks {
    peaks: [Peak; MAX_PEAKS],
    len: usize,
    pub loudest: f32,
    pub center: f32,
    pub level: f32,
}
impl Default for Peaks {
    fn default() -> Self {
        Self {
            peaks: [Peak::default(); MAX_PEAKS],
            len: 0,
            loudest: 0.,
            center: 0.,
            level: 0.,
        }
    }
}
impl Peaks {
    pub fn tones(&self) -> &[Peak] {
        &self.peaks[..self.len]
    }
}

struct Decimator {
    ratio: usize,
    coeff: Box<[f32]>,
    history: Box<[C]>,
    write: usize,
    phase: usize,
}
impl Decimator {
    fn new(ratio: usize) -> Self {
        let radius = ratio * 6;
        // Windowed sinc. At 48 kHz this costs 49 real taps at 12 kHz.
        let mut coeff = Vec::with_capacity(2 * radius + 1);
        let cutoff = 0.411 / ratio as f32;
        for i in 0..2 * radius + 1 {
            let t = i as f32 - radius as f32;
            let a = TAU * cutoff * t;
            let w = 0.42
                + 0.5 * (PI * t / radius as f32).cos()
                + 0.08 * (TAU * t / radius as f32).cos();
            coeff.push(if i == radius { 1. } else { w * a.sin() / a });
        }
        let sum = coeff.iter().sum::<f32>();
        for c in &mut coeff {
            *c /= sum;
        }
        Self {
            ratio,
            history: vec![C::default(); coeff.len() * 2].into_boxed_slice(),
            coeff: coeff.into_boxed_slice(),
            write: 0,
            phase: 0,
        }
    }
    #[inline]
    fn next(&mut self, sample: C) -> Option<C> {
        if self.ratio == 1 {
            return Some(sample);
        }
        let n = self.coeff.len();
        self.history[self.write] = sample;
        self.history[self.write + n] = sample;
        self.write += 1;
        if self.write == n {
            self.write = 0;
        }
        self.phase += 1;
        if self.phase < self.ratio {
            return None;
        }
        self.phase = 0;
        let mut sum = C::default();
        for (s, &c) in self.history[self.write..self.write + n]
            .iter()
            .zip(&self.coeff)
        {
            sum.re += s.re * c;
            sum.im += s.im * c;
        }
        Some(sum)
    }
}

pub struct Partials {
    decimator: Decimator,
    lead: Window<1024>,
    chords: Window<4096>,
}

impl Partials {
    pub fn new(rate: f32) -> Self {
        let ratio = (rate / 12000.).round().max(1.) as usize;
        let rate = rate / ratio as f32;
        Self {
            decimator: Decimator::new(ratio),
            lead: Window::new(rate, 0.060, 0.010, 64., 4600.),
            chords: Window::new(rate, 0.204, 0.024, 29., 2480.),
        }
    }
    pub fn push(
        &mut self,
        input: &[C],
        mut lead: impl FnMut(&Peaks, f32),
        mut chords: impl FnMut(&Peaks, f32),
    ) {
        for &x in input {
            if let Some(frame) = self.decimator.next(x) {
                let pair = C::new((frame.re + frame.im) * 0.5, (frame.im - frame.re) * 0.5);
                self.lead.next(pair, &mut lead);
                self.chords.next(pair, &mut chords);
            }
        }
    }
}

struct Window<const N: usize> {
    first: usize,
    end: usize,
    samples: Box<[C; N]>,
    bins: Box<[C; N]>,
    amplitude: Box<[f32]>,
    window: Box<[f32]>,
    scratch: Vec<C>,
    fft: Arc<dyn Fft<f32>>,
    write: usize,
    hop: usize,
    since: usize,
    rate: f32,
    peaks: Peaks,
}

impl<const N: usize> Window<N> {
    fn new(rate: f32, seconds: f32, step: f32, low: f32, high: f32) -> Self {
        debug_assert!(N.is_power_of_two());
        let length = ((rate * seconds).round() as usize).min(N);
        let hz = rate / N as f32;
        let fft = FftPlanner::new().plan_fft_forward(N);
        Self {
            first: (low / hz).floor().max(2.) as usize,
            end: ((high / hz).ceil() as usize).min(N / 2 - 5),
            samples: Box::new([C::default(); N]),
            bins: Box::new([C::default(); N]),
            amplitude: vec![0.; N / 2 + 1].into_boxed_slice(),
            window: (0..length)
                .map(|i| 0.5 - 0.5 * (TAU * i as f32 / length as f32).cos())
                .collect(),
            scratch: vec![C::default(); fft.get_inplace_scratch_len()],
            fft,
            write: 0,
            hop: ((rate * step).round() as usize).max(1),
            since: 0,
            rate,
            peaks: Peaks::default(),
        }
    }
    #[inline]
    fn next(&mut self, frame: C, visit: &mut impl FnMut(&Peaks, f32)) {
        self.samples[self.write] = frame;
        self.write = (self.write + 1) & (N - 1);
        self.since += 1;
        if self.since >= self.hop {
            self.since = 0;
            self.spectrum();
            visit(&self.peaks, self.hop as f32 / self.rate);
        }
    }

    fn spectrum(&mut self) {
        let len = self.window.len();
        let start = self.write + N - len;
        for (i, &w) in self.window.iter().enumerate() {
            self.bins[i] = self.samples[(start + i) & (N - 1)] * w;
        }
        self.bins[len..].fill(C::default());
        self.fft
            .process_with_scratch(&mut self.bins[..], &mut self.scratch);
        let hz = self.rate / N as f32;
        let scale = 2. / len as f32;
        let (first, end) = (self.first, self.end);
        let peaks = &mut self.peaks;
        peaks.len = 0;
        peaks.loudest = 0.;
        peaks.level = 0.;
        peaks.center = 0.;
        let mut center_energy = 0.;
        let mut all_energy = 0.;
        let a = &mut self.amplitude;
        for (i, v) in a.iter_mut().enumerate().take(end + 5).skip(1) {
            let pos = self.bins[i];
            let neg = self.bins[N - i].conj();
            let power = 2. * (pos.norm_sqr() + neg.norm_sqr());
            *v = power.sqrt() * scale;
            // Keep kicks and bass drones from setting the entire lead gate.
            if i as f32 * hz > 155. {
                all_energy += power;
                center_energy += (pos + neg).norm_sqr();
                peaks.loudest = peaks.loudest.max(*v);
            }
        }
        let gain = scale * (len as f32 / (1.5 * N as f32)).sqrt();
        peaks.level = all_energy.sqrt() * gain;
        peaks.center = center_energy.sqrt() * gain;
        let floor = (peaks.loudest * 0.008).max(0.000013);
        for i in first..=end {
            if a[i] <= floor || a[i] < a[i - 1] || a[i] <= a[i + 1] {
                continue;
            }
            // Quadratic interpolation of log magnitudes reduces the bias of
            // a pitched partial that falls between two bins.
            let l = a[i - 1].max(1e-10).ln();
            let c = a[i].ln();
            let r = a[i + 1].max(1e-10).ln();
            let offset = (0.5 * (l - r) / (l + r - 2. * c).min(-1e-6)).clamp(-0.5, 0.5);
            let level = a[i] * (-0.25 * (l - r) * offset).exp();
            let pos = self.bins[i];
            let neg = self.bins[N - i].conj();
            let mid = pos + neg;
            let side = (pos - neg) * C::new(0., -1.);
            let norm = 1. / (mid.norm_sqr() + side.norm_sqr() + 1e-13);
            let pan = 2. * (mid.re * side.re + mid.im * side.im) * norm;
            let center = mid.norm_sqr() * norm;
            let left = a[i.saturating_sub(4)].min(a[i.saturating_sub(3)]);
            let right = a[i + 4].min(a[i + 3]);
            let clarity = (1. - 0.5 * (left + right) / level).clamp(0., 1.);
            if clarity < 0.14 {
                continue;
            }
            peaks.peaks[peaks.len] = Peak {
                hz: (i as f32 + offset) * hz,
                level,
                center,
                clarity,
                pan,
            };
            peaks.len += 1;
            if peaks.len == MAX_PEAKS {
                break;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn listen(rate: f32, hz: f32, stereo: [f32; 2]) -> Peaks {
        let mut filter = Partials::new(rate);
        let mut out = Peaks::default();
        for block in 0..(rate * 0.18 / 256.).ceil() as usize {
            let x: [C; 256] = std::array::from_fn(|i| {
                let tone = (TAU * hz * (i + block * 256) as f32 / rate).sin();
                C::new(stereo[0] * tone, stereo[1] * tone)
            });
            filter.push(
                &x,
                |p, _| {
                    out.len = p.len;
                    out.peaks = p.peaks;
                    out.level = p.level;
                    out.center = p.center;
                },
                |_, _| {},
            );
        }
        out
    }
    #[test]
    fn absolute_pitch_and_spatial_detail_across_devices() {
        for rate in [
            8000., 16000., 22050., 44100., 48000., 88200., 96000., 192000., 384000.,
        ] {
            for hz in [92.4, 220.43, 497.71, 1322.5] {
                let peaks = listen(rate, hz, [0.10, 0.20]);
                let p = peaks
                    .tones()
                    .iter()
                    .max_by(|a, b| a.level.total_cmp(&b.level))
                    .unwrap();
                assert!((p.hz - hz).abs() < 0.85, "{rate} {hz} {p:?}");
                assert!((p.pan - 0.6).abs() < 0.02 && (p.center - 0.9).abs() < 0.02);
                assert!((0.151..0.166).contains(&p.level), "{rate} {hz} {p:?}");
                assert!(p.clarity > 0.92, "{rate} {hz} {p:?}");
            }
        }
    }
    #[test]
    fn reject_aliases_and_keep_out_of_phase_tones() {
        for rate in [44100., 48000., 96000., 192000.] {
            let a = listen(rate, 440., [0.30, -0.30]);
            assert!((a.level - 0.30).abs() < 0.005 && a.center < 0.0001);
            let decimated = rate / (rate / 12000.).round();
            let b = listen(rate, decimated - 670., [0.2, 0.2]);
            assert!(b.level < 0.0005, "{rate} {}", b.level);
        }
    }
}
