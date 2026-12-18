//! A short analysis in parallel with the metrical pulse. Its five bands
//! are wide enough to measure a noise burst among sustained harmonics.
//! A cymbal can light the smallest details without shifting the bar.
use super::percussion::Tap;
use super::{follow, unit, Rhythm, Stereo};
use crate::analysis::HOP;
use rustfft::{Fft, FftPlanner};
use std::sync::Arc;

#[derive(Default, Clone, Copy)]
struct Range {
    first: usize,
    last: usize,
    gain: f32,
}
impl Range {
    fn new(a: f32, b: f32, rate: f32, size: usize) -> Self {
        let bin = |f: f32| ((f * size as f32 / rate).floor() as usize + 1).min(size / 2);
        let (first, last) = (bin(a), bin(b));
        let gain = 1. / ((last - first).max(1) as f32);
        Self { first, last, gain }
    }
    fn level(&self, spectrum: &[Stereo]) -> f32 {
        let mut mean = 0.;
        for i in self.first..self.last {
            // The square root before averaging limits the influence of a
            // single bright overtone. Opposite-phase stereo is preserved.
            let power = 0.5 * (spectrum[i].norm_sqr() + spectrum[spectrum.len() - i].norm_sqr());
            mean += power.sqrt().sqrt();
        }
        let level = mean * self.gain;
        level * level
    }

    fn pan(&self, spectrum: &[Stereo]) -> f32 {
        // Unpack the two real channels of the existing complex transform.
        // Sum magnitudes before squaring so one pitched overtone doesn't
        // drag an otherwise wideband stroke to the opposite speaker.
        let (mut left, mut right) = (0., 0.);
        for i in self.first..self.last {
            let x = spectrum[i];
            let mirror = spectrum[spectrum.len() - i].conj();
            left += (x + mirror).norm();
            right += (x - mirror).norm();
        }
        let (l, r) = (left * left, right * right);
        (r - l) / (r + l + 1e-12)
    }
}

pub(super) struct Detail {
    hz_per_bin: f32,
    window: Vec<f32>,
    trailing: Vec<Stereo>,
    fft: Arc<dyn Fft<f32>>,
    bins: Vec<Stereo>,
    scratch: Vec<Stereo>,
    range: [Range; 5],
    near: [f32; 4],
    peaks: [f32; 4],
    loudness: f32,
    crest: f32,
    bed: f32,
    last_crack: f32,
    taps: [Tap; 2],
}
impl Detail {
    pub fn new(rate: f32) -> Self {
        // At double/quad rates, overlap the previous hops. Retain about
        // 5 ms of resolution without ever waiting for a future sample.
        let size = HOP
            * if rate > 128000. {
                4
            } else if rate > 64000. {
                2
            } else {
                1
            };
        let fft = FftPlanner::new().plan_fft_forward(size);
        let scale = 1. / (0.375 * size as f32).sqrt();
        let window = (0..size)
            .map(|i| scale * 0.5 * (1. - (std::f32::consts::TAU * i as f32 / size as f32).cos()))
            .collect();
        Self {
            hz_per_bin: rate / size as f32,
            window,
            bins: vec![Stereo::default(); size],
            trailing: vec![Stereo::default(); size - HOP],
            scratch: vec![Stereo::default(); fft.get_inplace_scratch_len()],
            fft,
            range: [
                Range::new(1550., 3300., rate, size),
                Range::new(3300., 6200., rate, size),
                Range::new(6200., 8700., rate, size),
                Range::new(8700., 14500., rate, size),
                Range::new(14500., 19200., rate, size),
            ],
            near: [0.; 4],
            peaks: [0.; 4],
            loudness: 0.,
            crest: 0.,
            bed: 0.,
            last_crack: 0.,
            taps: Default::default(),
        }
    }

    pub fn step(&mut self, block: &[Stereo], dt: f32, rms: f32, r: &mut Rhythm) {
        // A narrow-band device may lack the upper reference altogether.
        // Preserve its existing time-domain onsets in that case.
        if self.range[0..4].iter().any(|k| k.last - k.first < 3) {
            return;
        }
        for ((bin, x), w) in self
            .bins
            .iter_mut()
            .zip(self.trailing.iter().chain(block))
            .zip(&self.window)
        {
            *bin = *x * *w;
        }
        if !self.trailing.is_empty() {
            self.trailing.copy_within(HOP.., 0);
            let start = self.trailing.len() - HOP;
            self.trailing[start..].copy_from_slice(block);
        }
        self.fft
            .process_with_scratch(&mut self.bins, &mut self.scratch);
        let [a, b, c, d, e] = self.range.map(|k| k.level(&self.bins));
        let [a0, b0, c0, d0] = self.near;
        let [m, h, air] = [b - b0, c - c0, d - d0];
        self.crest = rms.max(self.crest * (-dt / 0.019).exp());
        let level = self.loudness.max(0.73 * self.crest).max(0.00027);
        let floor = 8e-6;
        let body = 0.46 * b + 0.54 * c;
        let snap = 0.46 * m + 0.54 * h;
        let upper = 0.326 * c + 0.674 * d;
        let bite = upper - 1.43 * (0.326 * c0 + 0.674 * d0);
        // A snare needs a steep leading edge, energy in the body as
        // well as the tip, and a sufficiently flat spectral slope.
        // The top reference might be missing in a compressed mix.
        let edge = snap / (0.126 * level + 0.246 * self.peaks[0] + floor);
        let tip = air / (0.039 * level + 0.112 * self.peaks[1] + floor);
        let ratio = (0.64 * m + 0.36 * h) / (0.615 * d + 0.079 * c0 + floor);
        let open = h / (0.184 * level + 0.367 * self.peaks[2] + floor);
        let spread = (b - b0 * 0.51) / (0.437 * d + floor);
        let spatial = unit(3.81 * ((r.placement[2] - r.placement[0]).abs() - 0.074));
        let snare = edge
            .min(ratio)
            .max(open.min(spread))
            .min(tip)
            .min((0.72 * a + 0.28 * b) / (0.489 * d.max(e * 0.93) + floor));
        // Fire a clear leading edge immediately. A weaker hit split between
        // two analysis windows can also earn a stroke from the part already
        // heard. There is no wait for the next hop or for the beat clock.
        let overlap = snare.min(self.last_crack).max(0.);
        self.last_crack = snare;
        let mut snare = snare.max(overlap * 1.39);
        // A soft stroke in a roll can sit far below the loudest backbeat.
        // While the last stroke is audible, listen for a fresh rise above
        // the local tail in all three bands. A bright hat alone won't do.
        if (0.055..0.19).contains(&self.taps[0].age) {
            let roll = (m / (0.12 * level + 0.18 * b0 + floor))
                .min(h / (0.052 * level + 0.107 * c0 + floor))
                .min(air / (0.019 * level + 0.126 * d0 + floor))
                .min((0.7 * a + 0.3 * b) / (0.77 * d + floor));
            snare = snare.max(roll);
        }

        // A soft high-frequency tap can be masked by other instruments.
        // Accept it if the transient tilts high, cuts through in level,
        // sits away from the bass, or rises above an established bed.
        // A single broadband crack can have a bright accent of its own.
        let hi = bite / (0.009 * level + 0.025 * self.peaks[3] + floor);
        let color = (0.35 * upper + 0.65 * e.max(d * 0.73))
            / (0.929 * ((b - b0 * 0.092).max(0.) + (a - a0 * 0.22).max(0.)) + floor);
        let bright = upper / (floor + 0.155 * level);
        let diffuse = unit((self.bed - 0.096) * 19.);
        let ambient = ((a + b) / (level + floor)).min(0.37);
        follow(&mut self.bed, ambient, dt, 0.145, 0.187);
        let separation = spatial.max(0.75 * diffuse) * upper / (floor + 0.012 * level);
        let high = hi.min(color.max(bright).max(separation));
        let accents = [(snare, body, 0.081), (high, upper, 0.056)];
        for (i, (value, amplitude, gap)) in accents.into_iter().enumerate() {
            let tap = &mut self.taps[i];
            r.strikes[i + 1] = tap.tick(unit(0.61 * value), amplitude, 0.61, dt, gap, 0.);
            r.percussion[i + 1] = tap.peak;
            // Refine only during the attack, as long as the mark can move.
            // The crack and the shimmer can have different stereo origins.
            // Keep the broad estimate if the recording lacks that band.
            if tap.age < 0.033 {
                let (band, signal, bed) = if i == 0 { (1, b, a.max(c)) } else { (3, d, c) };
                let focus = unit(3.5 * (signal / (bed + floor) - 0.08));
                let pan = &mut r.placement[i + 1];
                *pan += focus * (self.range[band].pan(&self.bins) - *pan);
            }
        }
        // The treble wave starts at the brightness of this actual strike.
        // Read only on an onset. Updating a travelling wave's centre during
        // its decay would drag it toward the *next* note.
        if r.strikes[2] > 0. {
            let mut mass = 0.;
            let mut energy = 0.;
            for k in self.range[2].first..self.range[3].last {
                let p = self.bins[k].norm_sqr() + self.bins[self.bins.len() - k].norm_sqr();
                mass += p;
                energy += p * k as f32;
            }
            let hz = self.hz_per_bin * energy / mass.max(1e-12);
            r.glint = (hz.max(6200.) / 32.).ln() / (18000_f32 / 32.).ln();
        }
        for (prev, value) in self.near.iter_mut().zip([a, b, c, d]) {
            follow(prev, value, dt, 0.016, 0.019);
        }
        for (p, x) in self.peaks.iter_mut().zip([body, d, c, upper]) {
            *p = x.max(*p * (-dt / 3.5).exp());
        }
        follow(&mut self.loudness, rms, dt, 0.133, 0.261);
    }
}
