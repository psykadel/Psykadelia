//! Seven linear dye samples form a continuous colour map over the RGB cube.
//! Splitting the colour at its minimum and median preserves saturated
//! secondaries without a texture pass. A small constant table is enough for
//! HDR surfaces, native-resolution highlights and luminous particles alike.

use crate::analysis::Music;
use std::{
    f32::consts::{PI, TAU},
    sync::OnceLock,
};

pub type Pigments = [[f32; 4]; 7];
// Red, green, blue, cyan, magenta, yellow, white. Small deviations in whites
// preserve the apparent colour of specular glints across the whole scene.
const INKS: [[u32; 7]; 12] = [
    [
        0xff0000, 0x00ff00, 0x0000ff, 0x00ffff, 0xff00ff, 0xffff00, 0xffffff,
    ], // clear
    [
        0xff3606, 0xffd32e, 0x70229f, 0xff9d59, 0xff2746, 0xffef95, 0xffefed,
    ], // persimmon
    [
        0xff1b90, 0xff9fec, 0x2910fe, 0x24baff, 0xb247ff, 0xffad60, 0xfff5ff,
    ], // bougainvillea
    [
        0xff1805, 0xffab39, 0x384b89, 0x35dde6, 0xff4742, 0xffcb62, 0xffeed8,
    ], // lac and copper
    [
        0x63ff03, 0xc4ff15, 0x003d9c, 0x00ec94, 0x08f07c, 0xffaa0e, 0xeaffd2,
    ], // malachite
    [
        0xb0ff0d, 0x14ff95, 0x3f0bf1, 0x00dbf8, 0x6577ff, 0xf8ff97, 0xe6fff4,
    ], // firefly
    [
        0xff6100, 0x83ff78, 0x0c5087, 0x12f6bf, 0xff412c, 0xffc124, 0xffefdb,
    ], // kingfisher
    [
        0x0457ff, 0x4bfac3, 0x1516b1, 0x06ffd3, 0x407dff, 0xffc74b, 0xe7feff,
    ], // glacial
    [
        0xef043b, 0xffca4a, 0x621aae, 0x6de9ff, 0xff1285, 0xffbc21, 0xffeee8,
    ], // pomegranate
    [
        0x086cfc, 0xefaa43, 0x292697, 0xffd96a, 0x3cacff, 0xff8640, 0xfff6d5,
    ], // lapis
    [
        0xfc8279, 0xcefc9e, 0x5046ae, 0x3ecab7, 0xf66fa9, 0xfad961, 0xfff6ef,
    ], // opal
    [
        0x28ffc8, 0xff33d6, 0x3c04e7, 0xff088d, 0x2587ff, 0xcfff13, 0xffedfe,
    ], // phosphor
];
const COUNT: usize = INKS.len();
// Initial light and a second light to catch changes of harmony or phrase.
const LIGHTS: [[usize; 2]; crate::choreography::WORLDS] = [
    [0, 8],
    [6, 1],
    [1, 3],
    [7, 2],
    [0, 10],
    [2, 7],
    [6, 11],
    [8, 3],
    [11, 9],
    [0, 11], // Nautilus
    [1, 2],
    [0, 2], // Skyward
    [5, 8],
    [0, 6],
    [0, 8],
    [0, 8],  // Atlas
    [0, 6],  // Mycelium
    [3, 6],  // Strix
    [0, 3],  // Orrery
    [0, 6],  // Koi
    [0, 8],  // Vesper
    [0, 11], // Mercury
    [0, 6],  // Breaker
    [0, 2],  // Andromeda
    [0, 8],  // Luna
    [0, 3],  // Stillpoint
    [0, 6],  // Evergarden
    [0, 2],  // Neon
    [0, 3],  // Draco
    [0, 11], // Helix
    [0, 11], // Plume
    [0, 6],  // Diviner
    [0, 3],  // Polyphony
    [0, 9],  // Mirage
    [0, 11], // Labyrinth
    [0, 6],  // Majestic
    [0, 6],  // Leviathan
    [0, 8],  // Arbor
    [0, 6],  // Citadel
    [0, 1],  // Corona
    [0, 6],  // Arabesque
    [0, 11], // Synapse
    [0, 10], // Opaline
    [0, 2],  // Manyfold
    [0, 6],  // Nightwatch
    [0, 9],  // Resonance
    [0, 3],  // Grotto
    [0, 1],  // Firebird
    [0, 3],  // Paper Flight
    [0, 11], // Switchyard
    [0, 9],  // Solar Barque
    [0, 2],  // Counterflow
    [0, 10], // Wisteria
    [0, 6],  // Censer
    [0, 5],  // Tidepool
    [0, 3],  // Arcade
    [0, 11], // Bismuth
    [0, 7],  // Manta
    [0, 8],  // Voltage
    [0, 3],  // Cassini
    [0, 11], // Beacon
    [0, 6],  // Ferrofluid
    [0, 8],  // Damask
    [0, 1],  // Slipstream
    [0, 9],  // Reliquary
    [0, 4],  // Painted Desert
    [0, 6],  // Borealis
    [0, 8],  // Rill
    [0, 9],  // Palmette
    [0, 1],  // Halocline
    [0, 10], // Fugue
    [0, 4],  // Antiphon
    [0, 3],  // Redshift
    [0, 6],  // Lantern
    [0, 8],  // Inkfall
    [0, 10], // Harmonograph
    [0, 9],  // Chambers
    [0, 8],  // Sandglass
    [0, 6],  // Fathom
    [0, 1],  // Knotwork
    [0, 8],  // Scorpio
    [0, 9],  // Sidereal
    [0, 4],  // Confluence
    [0, 7],  // Undertow
];
fn calibrated(samples: [u32; 7]) -> Pigments {
    let power = |rgb: [f32; 4]| {
        0.249 * rgb[0] + 0.57 * rgb[1] + 0.181 * rgb[2] + 0.33 * rgb[0].max(rgb[1]).max(rgb[2])
    };
    let to_channel = |h: u32, bit: u32| (((h >> bit) & 255) as f32 / 255.).powf(1.63);
    let unpack = |h| [to_channel(h, 16), to_channel(h, 8), to_channel(h, 0), 0.];
    std::array::from_fn(|i| {
        let c = unpack(samples[i]);
        let gain = (power(unpack(INKS[0][i])) / power(c))
            .powf(0.83)
            .clamp(0.48, 1.64);
        c.map(|x| x * gain)
    })
}

fn inks() -> &'static [Pigments; COUNT] {
    static DYES: OnceLock<[Pigments; COUNT]> = OnceLock::new();
    DYES.get_or_init(|| INKS.map(calibrated))
}
fn mix(a: Pigments, b: Pigments, t: f32) -> Pigments {
    let k = t.clamp(0., 1.);
    std::array::from_fn(|i| std::array::from_fn(|j| a[i][j] + k * (b[i][j] - a[i][j])))
}
// Interpolate the chromatic part around the neutral axis. A direct
// crossfade of opposite colours can turn a moving emerald glint grey.
// The two ends here are fixed for a given scene, so the chosen arc cannot
// switch direction in response to a note.
fn illuminate(a: Pigments, b: Pigments, amount: f32) -> Pigments {
    let t = amount.clamp(0., 1.);
    let mut tint = mix(a, b, t);
    for i in 0..6 {
        let polar = |v: [f32; 4]| {
            let lo = v[0].min(v[1]).min(v[2]);
            let hi = v[0].max(v[1]).max(v[2]);
            let hue = (1.7320508 * (v[1] - v[2])).atan2(2. * v[0] - v[1] - v[2]);
            (hue, lo, hi)
        };
        let (u, x0, x1) = polar(a[i]);
        let (v, y0, y1) = polar(b[i]);
        let theta = u + t * ((v - u + PI).rem_euclid(TAU) - PI);
        let l = x0 + (y0 - x0) * t;
        let h = x1 + (y1 - x1) * t;
        let (s, c) = theta.sin_cos();
        let rgb = [c, -0.5 * c + 0.8660254 * s, -0.5 * c - 0.8660254 * s];
        let low = rgb[0].min(rgb[1]).min(rgb[2]);
        let high = rgb[0].max(rgb[1]).max(rgb[2]);
        for (y, k) in tint[i].iter_mut().zip(rgb) {
            *y = l + (h - l) * (k - low) / (high - low);
        }
    }
    tint
}
fn light(id: usize, appearance: u32, m: &Music) -> Pigments {
    let lut = inks();
    let h = m.harmony;
    let phase = (id as f32 * 2.39996).sin_cos();
    let spectral = h.tint[0] * phase.1 + h.tint[1] * phase.0;
    let [mut a, mut b] = LIGHTS
        .get(id)
        .copied()
        .unwrap_or([id % COUNT, (id + 3) % COUNT]);
    if appearance > 0 {
        let k = appearance as usize;
        a = (a + 5 * k) % COUNT;
        b = (b + 7 * k) % COUNT;
    }
    // Long, uncertain or atonal passages retain their native illumination.
    // Confirmed major and minor colours pull in opposite directions.
    let [light, _, change, echo] = m.journey.climate;
    let blend = 0.21
        + 0.199 * spectral
        + 0.223 * h.quality
        + 0.141 * h.tension
        + 0.137 * light
        + 0.094 * change
        + 0.17 * echo;
    let tint = illuminate(lut[a], lut[b], blend);
    let weight = match id {
        13 | 14 if appearance == 0 => 0.68,
        1 | 6 | 12 => 0.849,
        _ => 0.96,
    };
    mix(lut[0], tint, weight)
}
pub fn palette(m: &Music, normal_motion: bool) -> Pigments {
    if !normal_motion {
        return light(0, 0, m);
    }
    let j = m.journey;
    let start = light(j.current as usize, j.appearance[0], m);
    if j.current == j.next {
        return start;
    }
    let end = light(j.next as usize, j.appearance[1], m);
    mix(start, end, j.mix * j.mix * (3. - 2. * j.mix))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn clear_glass_is_exact_and_glints_stay_balanced() {
        let dye = inks();
        assert_eq!(dye[0][0], [1., 0., 0., 0.]);
        assert_eq!(dye[0][4], [1., 0., 1., 0.]);
        for map in dye {
            for sample in map {
                assert!(sample.iter().all(|x| x.is_finite() && *x >= 0. && *x < 2.));
            }
            assert!(map[6][..3].iter().all(|x| *x > 0.697 && *x < 1.34));
        }
    }
    #[test]
    fn arc_passes_through_source_colours() {
        for (i, one) in inks().iter().enumerate() {
            let two = inks()[(i + 5) % COUNT];
            for (step, target) in [(0., *one), (1., two)] {
                let pivot = illuminate(*one, two, step);
                for (a, b) in pivot.iter().flatten().zip(target.iter().flatten()) {
                    assert!((a - b).abs() < 1e-5);
                }
            }
        }
    }
    #[test]
    fn handoff_agrees_at_both_ends() {
        let mut m = Music::default();
        m.harmony.tint = [0.52, -0.63];
        m.harmony.quality = 0.617;
        let from = palette(&m, true);
        m.journey.next = 4;
        m.journey.appearance = [0, 2];
        assert_eq!(from, palette(&m, true));
        m.journey.mix = 1.;
        let last = palette(&m, true);
        m.journey.current = 4;
        m.journey.appearance = [2; 2];
        let next = palette(&m, true);
        for (a, b) in last.iter().flatten().zip(next.iter().flatten()) {
            assert!((a - b).abs() < 1e-6);
        }
    }
}
