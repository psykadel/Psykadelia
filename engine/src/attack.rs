//! Catch new spectral energy near the leading edge of the full Hann window.
//! A short transform has less pitch resolution. Use only its rising energy
//! on the live rim, never for a sustained note, tempo, tuning or scene choice.
use super::{frequency, Arc, Fft, FftPlanner, BANDS, C, HOP, N, TAU};

pub(super) struct Attack {
    fft: Arc<dyn Fft<f32>>,
    scratch: Vec<C>,
    frame: Vec<C>,
    window: Vec<f32>,
    level: Vec<f32>,
    edges: [f32; BANDS + 1],
    baseline: Vec<C>,
    burst: [f32; BANDS],
    previous: [f32; BANDS],
    retain: f32,
    release: f32,
    limit: f32,
}

impl Attack {
    pub fn new(rate: f32) -> Self {
        let size = if rate <= 64000. { 512 } else { 1024 };
        let fft = FftPlanner::new().plan_fft_forward(size);
        let dt = HOP as f32 / rate;
        Self {
            scratch: vec![C::default(); fft.get_inplace_scratch_len()],
            fft,
            frame: vec![C::default(); size],
            level: vec![0.; size / 2 + 1],
            window: (0..size)
                .map(|i| 0.5 - 0.5 * (TAU * i as f32 / size as f32).cos())
                .collect(),
            edges: std::array::from_fn(|i| frequency(i as f32) * size as f32 / rate),
            baseline: vec![C::default(); size / 2 + 1],
            burst: [0.; BANDS],
            previous: [0.; BANDS],
            retain: (-dt / 0.126).exp(),
            release: 1. - (-dt / 0.013).exp(),
            limit: 6.29 * dt,
        }
    }

    pub fn advance(&mut self, samples: &[C; N], pos: usize, scale: f32, edge: &mut [f32; BANDS]) {
        let size = self.frame.len();
        for (i, x) in self.frame.iter_mut().enumerate() {
            *x = samples[(pos + N - size + i) % N] * self.window[i];
        }
        self.fft
            .process_with_scratch(&mut self.frame, &mut self.scratch);
        // Separate sum and difference before detecting growth. A quiet
        // stereo note can arrive in the shadow of a centered instrument.
        let bins = &self.frame;
        for (i, (y, prev)) in self.level.iter_mut().zip(&mut self.baseline).enumerate() {
            let z = bins[i];
            let mirror = bins[(size - i) % size].conj();
            let l = z + mirror;
            let r = (z - mirror) * C::new(0., -1.);
            let mid = (l + r).norm() / size as f32;
            let side = (l - r).norm() / size as f32;
            let a = (mid - 1.25 * prev.re).max(0.);
            let b = (side - 1.25 * prev.im).max(0.);
            prev.re = mid.max(prev.re * self.retain);
            prev.im = side.max(prev.im * self.retain);
            *y = (a * a + b * b).sqrt();
        }
        for (i, live) in edge.iter_mut().enumerate() {
            let lo = self.edges[i];
            let hi = self.edges[i + 1];
            let center = (lo + hi) * 0.5;
            let k = center as usize;
            if k >= size / 2 {
                break;
            }
            let mut v = self.level[k] + center.fract() * (self.level[k + 1] - self.level[k]);
            for j in (lo.ceil() as usize)..=(hi as usize).min(size / 2) {
                v = v.max(self.level[j]);
            }
            let register = i as f32 / BANDS as f32;
            let extra = (v - 0.00012).max(0.) * (1. + 3.5 * register * register);
            // Reject the broad side lobes of a partial cycle. A cymbal's
            // energy is spread across many bins, so use a softer floor there.
            let crest = if extra > 0. {
                let air = ((register - 0.61) / 0.218).clamp(0., 1.);
                let mut main = v.max((0.15 - 0.114 * air) * scale);
                for &neighbour in &self.level[k.saturating_sub(8)..=(k + 9).min(size / 2)] {
                    main = main.max(neighbour);
                }
                let focus = v / main;
                let x = (focus.powi(4) * extra / scale - 0.006).clamp(0., 1.4);
                let early = (0.48 - 0.063 * register) * (1. + 7. * x).ln() / 8_f32.ln();
                early / (1. + 1.16 * early)
            } else {
                0.
            };
            // Remove the extra displacement as the full window catches up.
            // Limit the combined descent in audio time so a short accent
            // cannot disappear and re-appear as two successive attacks.
            let delta = *live - self.previous[i];
            self.previous[i] = *live;
            let limit = (self.limit + delta.min(0.)).max(0.);
            let fall = (self.burst[i] * self.release).min(limit);
            let pending = self.burst[i] - fall - delta.max(0.);
            let burst = crest.max(pending).min((1.19 - *live).max(0.));
            self.burst[i] = burst;
            *live += burst;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::{frequency, Analyzer, BANDS, HOP, TAU};

    #[test]
    fn steady_tones_do_not_keep_firing() {
        let mut worst = (0., 0., 0., 0);
        for rate in [44100., 48000., 96000., 192000.] {
            for hz in [29., 44., 90., 110., 220., 440., 8000.] {
                let mut analyzer = Analyzer::new(rate);
                for n in 0..(0.37 * rate / HOP as f32) as usize {
                    let block: [_; HOP] = std::array::from_fn(|i| {
                        let x = 0.24 * (TAU * hz * (n * HOP + i) as f32 / rate).sin();
                        [x, -x]
                    });
                    analyzer.push(&block, (n + 1) as f64 * HOP as f64 / rate as f64);
                    let m = &analyzer.music;
                    if n * HOP > (rate * 0.19) as usize {
                        for (i, (fast, full)) in m.edge.iter().zip(&m.spectrum).enumerate() {
                            if fast - full > worst.0 {
                                worst = (fast - full, rate, hz, i);
                            }
                        }
                    }
                }
            }
        }
        println!("steady worst={worst:?}");
        assert!(worst.0 < 0.015, "steady state repeated onset {worst:?}");
    }

    #[test]
    #[ignore = "Paired attack response on pitched and layered synthetic input"]
    fn layered_attacks() {
        for rate in [44100., 48000., 96000., 192000.] {
            // Same tone in the clear, in stereo over a centered chord
            // and on the same channel as that chord. Vary its alignment
            // by 8 samples across the entire analysis hop.
            for (mode, polarity) in [("alone", -1.), ("side", -1.), ("center", 1.)] {
                let layered = mode != "alone";
                for hz in [44., 110., 440., 1200., 8000.] {
                    let band = (0..BANDS)
                        .min_by(|x, y| {
                            let gap = |i: &usize| (frequency(*i as f32 + 0.5) - hz).abs();
                            gap(x).total_cmp(&gap(y))
                        })
                        .unwrap();
                    let mut times = [vec![], vec![]];
                    let mut peak = [0_f32; 2];
                    let mut miss = [0; 2];
                    let mut outside = 0_f32;
                    let mut spot = (0., 0.);
                    for offset in (0..HOP).step_by(8) {
                        let mut a = Analyzer::new(rate);
                        let onset = (rate * 0.146) as usize + offset;
                        let mut initial = None;
                        let mut first = [None; 2];
                        for n in 0..(onset + (rate * 0.052) as usize) / HOP {
                            let signal: [_; HOP] = std::array::from_fn(|i| {
                                let sample = n * HOP + i;
                                let t = sample as f32 / rate;
                                let sec = sample.saturating_sub(onset) as f32 / rate;
                                let back = if layered {
                                    0.156 * (TAU * 76. * t).sin()
                                        + 0.091 * (TAU * 329.6 * t).sin()
                                        + 0.043 * (TAU * 1640. * t).sin()
                                } else {
                                    0.
                                };
                                let tone =
                                    (TAU * hz * sec).sin() * if layered { 0.062 } else { 0.31 };
                                [back + tone, back + polarity * tone]
                            });
                            let end = (n + 1) * HOP;
                            a.push(&signal, end as f64 / rate as f64);
                            let m = &a.music;
                            if end <= onset {
                                initial = Some([m.spectrum, m.edge]);
                                continue;
                            }
                            let dt = (end - onset) as f32 * 1000. / rate;
                            for (j, x) in [&m.spectrum, &m.edge].iter().enumerate() {
                                let v = x[band] - initial.as_ref().unwrap()[j][band];
                                if v >= 0.075 && first[j].is_none() {
                                    first[j] = Some(dt);
                                }
                                peak[j] = peak[j].max(v);
                            }
                            for i in 0..BANDS {
                                if (frequency(i as f32 + 0.5) - hz).abs() > 300.0_f32.max(hz * 0.29)
                                {
                                    if m.edge[i] - m.spectrum[i] > outside {
                                        outside = m.edge[i] - m.spectrum[i];
                                        spot = (frequency(i as f32 + 0.5), dt);
                                    }
                                }
                            }
                        }
                        for i in 0..2 {
                            if let Some(t) = first[i] {
                                times[i].push(t);
                            } else {
                                miss[i] += 1;
                            }
                        }
                    }
                    assert!(miss[1] <= miss[0], "missing fast onset {rate} {mode} {hz}");
                    if !layered {
                        assert_eq!(miss, [0, 0]);
                        assert!(outside < 0.07, "unrelated band lifted {rate} {hz} {spot:?}");
                    }
                    let pairs = times.map(|mut x| {
                        x.sort_by(f32::total_cmp);
                        if x.is_empty() {
                            [0.; 2]
                        } else {
                            [x[x.len() / 2], x[x.len() * 95 / 100]]
                        }
                    });
                    if rate == 48000. && !layered {
                        assert!(pairs[1][0] + 1. < pairs[0][0], "slow attack {hz}");
                    }
                    println!("rate={rate} bed={layered} hz={hz} miss={miss:?} peak={peak:.2?} outside={outside:.3} times={pairs:.2?} spot={spot:.1?} mode={mode}");
                }
            }
        }
    }
}
