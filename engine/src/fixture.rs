//! Silent test fixture. No hardware playback.
use crate::{tide_push, Input};
use std::f32::consts::TAU;
pub(crate) fn signal(i: u64) -> [f32; 2] {
    let t = (i % 1_536_000) as f32 / 48000.;
    let beat = t % 0.50;
    let root = [55., 82.4069, 65.4064, 73.4162][(i / 24000 % 4) as usize];
    let bass = (TAU * (root * beat + 1.32 * (1. - (-beat * 32.).exp()))).sin()
        * 0.39
        * (-beat * 5.5).exp();
    let mut chord = 0.;
    for k in 0..11 {
        let pitch = [
            110., 164.81, 220., 277., 329.63, 440., 554., 659., 830., 1320., 1760.,
        ][k];
        chord += (TAU * pitch * t).sin() * (1. + (t * (k + 1) as f32).sin()) * 0.043;
    }
    let seed = (i as u32).wrapping_mul(2654435761);
    let noise = (((seed ^ (seed >> 16)).wrapping_mul(2246822519) >> 8) as f32 / 8388608. - 1.)
        * 0.21
        * (-(beat % 0.125) * 42.).exp();
    [bass + chord + noise, bass + 0.72 * chord - noise]
}
#[no_mangle]
pub extern "C" fn tide_fixture(input: &Input, start: u64, frames: u32, end: f64) {
    let mut offset = 0;
    while offset < frames {
        let n = (frames - offset).min(256);
        let mut block = [[0.; 2]; 256];
        for j in 0..n {
            block[j as usize] = signal(start + (offset + j) as u64);
        }
        offset += n;
        unsafe {
            tide_push(
                input,
                block.as_ptr(),
                n as usize,
                48000,
                end - (frames - offset) as f64 / 48000.,
            );
        }
    }
}
