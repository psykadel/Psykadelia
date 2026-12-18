//! Convert the selected endpoint's native WASAPI mix to timestamped stereo hops.
//! All storage is allocated on stream setup or on the stack.
use tide::HOP;
use windows::Win32::Media::{Audio::*, KernelStreaming::*, Multimedia::*};

pub struct Format {
    pub rate: u32,
    pub stride: usize,
    bytes: usize,
    float: bool,
    weights: Vec<[f32; 2]>,
}

impl Format {
    /// The pointer is a complete GetMixFormat allocation, including cbSize.
    pub unsafe fn read(ptr: *const WAVEFORMATEX) -> Option<Self> {
        let f = ptr.as_ref()?;
        let rate = f.nSamplesPerSec;
        let channels = usize::from(f.nChannels);
        let bytes = usize::from(f.wBitsPerSample / 8);
        if !(8000..=384000).contains(&rate)
            || !(1..=32).contains(&channels)
            || f.wBitsPerSample % 8 != 0
            || usize::from(f.nBlockAlign) != bytes * channels
        {
            return None;
        }
        let (float, mut mask) = match u32::from(f.wFormatTag) {
            WAVE_FORMAT_IEEE_FLOAT => (true, 0),
            WAVE_FORMAT_PCM => (false, 0),
            WAVE_FORMAT_EXTENSIBLE if f.cbSize >= 22 => {
                let ext = *ptr.cast::<WAVEFORMATEXTENSIBLE>();
                let kind = ext.SubFormat;
                if kind != KSDATAFORMAT_SUBTYPE_PCM && kind != KSDATAFORMAT_SUBTYPE_IEEE_FLOAT {
                    return None;
                }
                (kind == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT, ext.dwChannelMask)
            }
            _ => return None,
        };
        if !matches!((float, bytes), (true, 4 | 8) | (false, 1..=4)) {
            return None;
        }
        if mask.count_ones() as usize != channels {
            mask = 0;
        }
        let weights = (0..channels)
            .map(|i| {
                let speaker = if mask == 0 {
                    i
                } else {
                    let bit = mask.trailing_zeros();
                    mask &= mask - 1;
                    bit as usize
                };
                // WAVEFORMATEXTENSIBLE channels are ordered by speaker mask bit.
                if channels == 1 {
                    return [1., 1.];
                }
                match speaker {
                    0 => [1., 0.],
                    1 => [0., 1.],
                    3 => [0.5, 0.5], // LFE
                    4 | 6 | 9 | 12 | 15 => [0.707, 0.],
                    5 | 7 | 10 | 14 | 17 => [0., 0.707],
                    _ => [0.707, 0.707],
                }
            })
            .collect();
        Some(Self {
            rate,
            stride: bytes * channels,
            bytes,
            float,
            weights,
        })
    }

    fn sample(&self, b: &[u8]) -> f32 {
        let value = match (self.float, self.bytes) {
            (true, 4) => f32::from_le_bytes(b.try_into().unwrap()),
            (true, 8) => f64::from_le_bytes(b.try_into().unwrap()) as f32,
            (_, 1) => (b[0] as f32 - 128.) / 128.,
            (_, 2) => i16::from_le_bytes(b.try_into().unwrap()) as f32 / 32768.,
            (_, 3) => i32::from_le_bytes([0, b[0], b[1], b[2]]) as f32 / 2147483648.,
            _ => i32::from_le_bytes(b.try_into().unwrap()) as f32 / 2147483648.,
        };
        if value.is_finite() {
            value.clamp(-4., 4.)
        } else {
            0.
        }
    }

    pub fn packet(
        &self,
        data: Option<&[u8]>,
        frames: usize,
        start: f64,
        mut emit: impl FnMut(&[[f32; 2]], f64),
    ) {
        let mut lr = [[0.; 2]; HOP];
        for offset in (0..frames).step_by(HOP) {
            let count = (frames - offset).min(HOP);
            if let Some(bytes) = data {
                let chunk = &bytes[offset * self.stride..(offset + count) * self.stride];
                for (out, frame) in lr.iter_mut().zip(chunk.chunks_exact(self.stride)) {
                    *out = [0.; 2];
                    for (b, weights) in frame.chunks_exact(self.bytes).zip(&self.weights) {
                        let s = self.sample(b);
                        out[0] += s * weights[0];
                        out[1] += s * weights[1];
                    }
                }
            }
            emit(
                &lr[..count],
                start + (offset + count) as f64 / self.rate as f64,
            );
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn wave(channels: u16, bits: u16) -> WAVEFORMATEX {
        WAVEFORMATEX {
            wFormatTag: WAVE_FORMAT_PCM as _,
            nChannels: channels,
            wBitsPerSample: bits,
            nSamplesPerSec: 48000,
            nBlockAlign: channels * bits / 8,
            ..Default::default()
        }
    }
    #[test]
    fn mono_hops_and_silence() {
        let f = unsafe { Format::read(&wave(1, 16)).unwrap() };
        let mut sizes = Vec::new();
        f.packet(Some(&[0, 64].repeat(480)), 480, 12., |samples, end| {
            assert!(samples.iter().all(|s| *s == [0.5; 2]));
            sizes.push((samples.len(), end));
        });
        assert_eq!(sizes, [(256, 12. + 256. / 48000.), (224, 12.01)]);
        f.packet(None, 480, 0., |samples, _| {
            assert!(samples.iter().all(|s| *s == [0.; 2]))
        });
    }
    #[test]
    fn synthetic_mono_microphone_reaches_the_music_analyzer() {
        let mut desc = wave(1, 32);
        desc.wFormatTag = WAVE_FORMAT_IEEE_FLOAT as _;
        let format = unsafe { Format::read(&desc).unwrap() };
        let input = tide::Input::start();
        let tone: Vec<_> = (0..2048)
            .flat_map(|i| (0.4 * (i as f32 * std::f32::consts::TAU / 64.).sin()).to_le_bytes())
            .collect();
        format.packet(
            Some(&tone),
            2048,
            super::super::audio::now(),
            |block, end| {
                input.push(block, format.rate, end);
            },
        );
        for _ in 0..100 {
            let meter = tide::tide_meter(&input);
            if meter.frames >= 2048 {
                assert!(meter.left > 0.1 && meter.left == meter.right && meter.energy > 0.);
                return;
            }
            std::thread::sleep(std::time::Duration::from_millis(2));
        }
        panic!("synthetic mono frames did not reach the analyzer");
    }
    #[test]
    fn packed_stereo_and_invalid_shapes() {
        let f = unsafe { Format::read(&wave(2, 24)).unwrap() };
        f.packet(Some(&[0, 0, 128, 0, 0, 64]), 1, 0., |s, _| {
            assert_eq!(s, &[[-1., 0.5]])
        });
        assert!(unsafe { Format::read(&wave(0, 16)) }.is_none());
        assert!(unsafe { Format::read(&wave(2, 20)) }.is_none());
    }
    #[test]
    fn surround_center_and_side_channels() {
        let mut desc = WAVEFORMATEXTENSIBLE {
            Format: wave(6, 32),
            dwChannelMask: 0x60f,
            SubFormat: KSDATAFORMAT_SUBTYPE_IEEE_FLOAT,
            ..Default::default()
        };
        desc.Format.wFormatTag = WAVE_FORMAT_EXTENSIBLE as _;
        desc.Format.cbSize = 22;
        let f = unsafe { Format::read(&desc.Format).unwrap() };
        let bytes = [0., f32::NAN, 1., 0., 0., 1.]
            .map(f32::to_le_bytes)
            .concat();
        f.packet(Some(&bytes), 1, 0., |s, _| assert_eq!(s, &[[0.707, 1.414]]));
    }
}
