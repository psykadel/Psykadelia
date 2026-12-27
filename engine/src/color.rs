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
    [0, 6],  // Skyfall
    [0, 4],  // Khepri
    [0, 9],  // Stepwell
    [0, 10], // Octave
    [0, 3],  // Sumi
    [0, 2],  // Thunderhead
    [0, 6],  // Hart
    [0, 8],  // Cascade
    [0, 9],  // Paradox
    [0, 5],  // Offering
    [0, 5],  // Murmuration
    [0, 10], // Geode
    [0, 7],  // Argus
    [0, 9],  // Hypnos
    [0, 11], // Iridescence
    [0, 1],  // Caldera
    [0, 10], // Zephyr
    [0, 6],  // Villarceau
    [0, 6],  // Minogame
    [0, 4],  // Foxfire
    [0, 3],  // Aureole
    [0, 7],  // Attractor
    [0, 9],  // Pagoda
    [0, 3],  // Babel
    [0, 6],  // Odonata
    [0, 1],  // Sirocco
    [0, 6],  // Tempest
    [0, 2],  // Radiolaria
    [0, 3],  // Tessera
    [0, 2],  // Hanabi
    [0, 6],  // Nocturne
    [0, 4],  // Faraday
    [0, 3],  // Glacier
    [0, 7],  // Chiroptera
    [0, 9],  // Pilgrim
    [0, 4],  // Duet
    [0, 4],  // Dionaea
    [0, 6],  // Redwood
    [0, 8],  // Systole
    [0, 3],  // Concerto
    [0, 11], // Scintilla
    [0, 10], // Samara
    [0, 7],  // Lagrange
    [0, 3],  // Lacquer
    [0, 4],  // Hippocampus
    [0, 8],  // Parhelion
    [0, 2],  // Ascent
    [0, 0],  // Harlequin
    [0, 8],  // Memento
    [0, 6],  // Actinia
    [0, 2],  // Ariadne
    [0, 4],  // Aerostat
    [0, 3],  // Filament
    [0, 5],  // Ophanim
    [0, 2], // Prominence
    [0, 7], // Cenote
    [0, 8], // Rosette
    [6, 10], // Oxbow
    [0, 3], // Sarus
    [11, 6], // Lenticular
    [0, 10], // Pappus
    [0, 5], // Noctiluca
    [0, 2], // Janus
    [0, 11], // Monsoon
    [0, 7], // Rime
    [0, 9], // Parallax
    [0, 5], // Blackwater
    [0, 9], // Caravan
    [0, 10], // Millefiori
    [0, 3], // Cordillera
    [6, 5], // Vernation
    [0, 11], // Tachyon
    [0, 2], // Moirai
    [0, 11], // Skybridge
    [0, 5], // Siphonophore
    [0, 10], // Limelight
    [0, 9], // Anubis
    [0, 8], // Chromatogram
    [0, 10], // Karst
    [0, 6], // Counterphase
    [0, 3], // Alkahest
    [0, 7], // Shoal
    [0, 5], // Myriapod
    [0, 11], // Dichroic
    [0, 10], // Windhorse
    [0, 9], // Hypostyle
    [0, 6], // Dewpoint
    [0, 11], // Raster
    [0, 8], // Salinas
    [0, 3], // Thalassa
    [0, 6], // Triskelion
    [0, 3], // Bengal
    [0, 7], // Wayfinder
    [0, 10], // Azimuth
    [0, 9], // Sarabande
    [0, 5], // Cataract
    [0, 7], // Interlock
    [0, 10], // Psaltery
    [0, 11], // Lamassu
    [0, 5], // Kintsugi
    [0, 8], // Votive
    [0, 6], // Phosphene
    [0, 8], // Orchid
    [0, 5], // Umbra
    [0, 7], // Liftoff
    [0, 10], // Odeon
    [0, 6], // Isochron
    [0, 11], // Chameleon
    [0, 8], // Ebru
    [0, 7], // Interchange
    [0, 3], // Basalt
    [0, 1], // Kelir
    [0, 11], // Cantor
    [0, 9], // Palimpsest
    [0, 3], // Cadenza
    [0, 1], // Foundry
    [0, 6], // Tenement
    [0, 2], // Alpenglow
    [0, 9], // Zoetrope
    [0, 11], // Anamorph
    [0, 1], // Belfry
    [0, 3], // Jacquard
    [0, 5], // Mantis
    [0, 7], // Theia
    [0, 8], // Flotilla
    [0, 11], // Helianthus
    [0, 9], // Polder
    [0, 2], // Afterturn
    [0, 4], // Atta
    [0, 7], // Alembic
    [0, 3], // Pelagos
    [0, 10], // Doublet
    [0, 9], // Accretion
    [0, 6], // Interferometer
    [0, 2], // Naja
    [0, 4], // Lierne
    [0, 3], // Ignition
    [0, 11], // Talbot
    [0, 3],  // Torii
    [0, 3],  // Kaleidocycle
    [0, 8],  // Tyrant
    [0, 6],  // Gerris
    [0, 10], // Thermal
    [0, 11], // Ouchi
    [0, 2], // Chankillo
    [0, 9], // Turbofan
    [0, 11], // Sepia
    [0, 10], // Karman
    [0, 3], // Velodrome
    [0, 6], // Anabasis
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

// The six stops wrap along the spectrum. Each row is a separate colour
// family, independent of the lighting that tints the entire scene.
// The first bank blends freely. The second stays inside a narrow hue range.
const BANK: usize = 12;
const SILKS: [[u32; 6]; 2 * BANK] = [
    [0x00ffae, 0x00e853, 0x94ff05, 0xffbe09, 0xffe155, 0x00fa76], // emerald and gold
    [0xff3212, 0xff8306, 0xffce39, 0xff7608, 0xe82005, 0xd90045], // molten copper
    [0x5100ff, 0xac06ff, 0xfc25ab, 0xcfff00, 0x5cff00, 0x005aff], // ultraviolet and acid
    [0x008bff, 0x00f9ff, 0x00ffa4, 0x18f060, 0x00ffd0, 0x2930ff], // bioluminescence
    [0xff1430, 0xffb000, 0x68ff00, 0x00fff6, 0x442aff, 0xff00cb], // electric rainbow
    [0xa0b8d9, 0xe1f1ff, 0xfff0d6, 0xb7bacf, 0x8095b8, 0xf9fcff], // platinum
    [0xff004e, 0xff01bc, 0xb000ff, 0x5805fc, 0x006dff, 0xff2aae], // orchid
    [0x00efcd, 0x009aff, 0x5025ff, 0xff6300, 0xffcf08, 0x00f8aa], // lapis and amber
    [0xfc0727, 0xff5600, 0xffd50f, 0xbffa02, 0xff8a00, 0xff1740], // solar
    [0xff00ba, 0xff365e, 0xff9e39, 0x23ffd2, 0x00e7ff, 0x9514ff], // opal
    [0xb1ff00, 0x05ff14, 0x00f8b1, 0x02a5ff, 0x4fff2e, 0xe9ff00], // chartreuse
    [0x5c08ff, 0xaf12ff, 0xff2791, 0xff9d0b, 0xff5521, 0xca00c8], // sunset
    [0xac0004, 0xe90000, 0xff1510, 0xff4a45, 0xff0000, 0xbc0000], // pure red
    [0xdf4500, 0xff6500, 0xff9124, 0xff7410, 0xfa5300, 0xce3b00], // tangerine
    [0xe5aa00, 0xffd900, 0xfff228, 0xfff884, 0xffde00, 0xfaba00], // yellow gold
    [0x18db00, 0x49fc00, 0xb7ff00, 0xfffa00, 0xceff09, 0x65ed00], // green and yellow
    [0x00a800, 0x00e900, 0x05ff07, 0x48ff42, 0x00fa00, 0x00bf06], // pure green
    [0x00bb62, 0x00ea88, 0x26ffbe, 0x7cffcb, 0x00f79b, 0x00d271], // jade
    [0x00aec0, 0x00e3ef, 0x05fffc, 0x73ffff, 0x00f5fa, 0x00c7de], // cyan
    [0x002ee3, 0x004fff, 0x1475ff, 0x599aff, 0x0064ff, 0x003af9], // cobalt
    [0x301ce1, 0x452cff, 0x702aff, 0x9972ff, 0x731fff, 0x3615fb], // indigo
    [0x8700c2, 0xb500f9, 0xca12ff, 0xe257ff, 0xc000ff, 0x9400dc], // violet
    [0xc50058, 0xf60075, 0xff1596, 0xff62b1, 0xff0088, 0xe00065], // hot pink
    [0xbd0800, 0xff0000, 0xff3000, 0xff7200, 0xff4200, 0xe81300], // red and orange
];

fn silk(index: usize) -> Pigments {
    static RAMPS: OnceLock<[Pigments; SILKS.len()]> = OnceLock::new();
    RAMPS.get_or_init(|| {
        SILKS.map(|row| {
            std::array::from_fn(|i| {
                let rgb = row[i % 6];
                let channel = |shift: u32| (((rgb >> shift) & 255) as f32 / 255.).powf(2.2);
                let [r, g, b] = [channel(16), channel(8), channel(0)];
                // Softly balance the perceived brightness of lime, violet and
                // silver, leaving headroom for the existing per-note glints.
                let gain = 1.62 / (0.93 + 0.29 * r + 0.62 * g + 0.15 * b);
                [r * gain, g * gain, b * gain, 0.]
            })
        })
    })[index]
}

// First visit, in chapter order. Later visits walk the whole set.
#[rustfmt::skip]
const THREADS: [usize; crate::choreography::WORLDS] = [
     0, 18, 23, 20,  6, 10, 19, 22, 15,  7, 11,  1,
    14, 16,  9, 21,  2,  8,  7, 13, 12,  5, 18,  4,
    19,  0, 17, 22,  8,  3,  4, 15,  6, 20, 13, 14,
     3, 16,  1,  8,  7, 20,  9,  4, 15, 21,  3, 23,
     5, 12, 14,  4, 21, 11, 17,  0,  9,  5, 16, 19,
     8, 18, 22,  3,  0, 13,  2,  7, 17,  9, 20, 12,
    12, 23,  4, 16,  6, 14, 19, 10, 11,  5,  7, 18,
    18, 22, 15,  4, 14, 21,  0,  5,  6,  9,  7, 18,
    14,  3,  7, 12, 21, 13, 18,  6, 10, 15, 22,  7,
    18, 14, 23, 17,  1,  5, 18, 21,  9,  7, 20, 17,
    15, 18, 22, 15, 14,  7,  7, 21, 14, 18,  9, 12,
     3, 18, 13, 23, 20, 21, 14,  3,  5, 18,  9,  2,
    11,  7, 21, 10, 19, 13,  3, 14,  9, 11,  0,  7,
    16,  3,  5, 19, 14, 13, 17, 22, 14,  3, 13,  4,
     5, 14,  9, 10, 18, 23,  3, 15, 12, 23, 11,  6,
    21,  5,  2,  8, 15,  4, 17, 14,  5,  2, 21, 10,
     6, 18, 15, 21, 14,  9, 13, 19,  4,  9,  7,  2,
    21, 18, 16, 19,  7,  2,  5,  8, 14,  9,  3, 22,
     2, 22, 11, 21, 13, 19, 13, 22, 19, 12,  7,  9,
     7,  8, 12, 19, 20, 13,
];

// Alternate banks on a return, stepping through all twelve in each bank.
fn home_silk(world: usize, visit: usize) -> usize {
    let first = THREADS[world];
    let bank = (first / BANK + visit) % 2;
    bank * BANK + (first + 5 * (visit / 2)) % BANK
}

pub fn spectrum(m: &Music, normal_motion: bool) -> Pigments {
    if !normal_motion {
        return silk(3);
    }
    let j = m.journey;
    let r = m.rhythm;
    let h = m.harmony;
    let ease = |x: f32| {
        let t = x.clamp(0., 1.);
        t * t * (3. - 2. * t)
    };
    let crest =
        ease((0.54 * j.unison + 0.48 * r.dynamics.swell + 0.41 * j.climate[2] - 0.54) * 2.7);
    let paint = |world: u32, visit: u32| {
        let id = world as usize;
        let home = home_silk(id, visit as usize);
        // A slow, beat-driven excursion. Stable endpoints keep the hue arc
        // continuous while harmony and musical tension reshape the timing.
        let phase = 0.19 * r.phrase + 2.4 * id as f32 + 0.26 * h.quality + 0.14 * h.tension;
        let drift = ease((phase.sin() - 0.07) * 1.14);
        if home >= BANK {
            // Move the bright band through shades of the same colour. The
            // spare channel controls how strongly the mesh keeps its hue.
            let mut ramp = silk(home);
            let mut shifted = ramp;
            shifted[..6].rotate_left(2);
            ramp = mix(ramp, shifted, 0.63 * drift + 0.37 * crest);
            for stop in &mut ramp[..6] {
                for channel in &mut stop[..3] {
                    *channel *= 1. + 0.22 * crest;
                }
                stop[3] = 1.;
            }
            return ramp;
        }
        let partner = (home + 1 + (id * 7 + visit as usize + 2) % (BANK - 1)) % BANK;
        let ramp = if drift == 0. {
            silk(home)
        } else if drift == 1. {
            silk(partner)
        } else {
            illuminate(silk(home), silk(partner), drift)
        };
        // Apply the rainbow before the scene blend so it never leaks
        // into the narrow palette on the other side of a handoff.
        if crest > 0. {
            mix(ramp, silk(4), crest)
        } else {
            ramp
        }
    };
    let a = paint(j.current, j.appearance[0]);
    let mut ramp = if j.current == j.next {
        a
    } else {
        mix(a, paint(j.next, j.appearance[1]), ease(j.mix))
    };
    ramp[6] = ramp[0];
    ramp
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
    fn every_world_alternates_banks_and_visits_every_palette() {
        for id in 0..THREADS.len() {
            let mut seen = [false; SILKS.len()];
            for visit in 0..SILKS.len() {
                let home = home_silk(id, visit);
                assert_ne!(home / BANK, home_silk(id, visit + 1) / BANK);
                assert!(!seen[home]);
                seen[home] = true;
            }
        }
    }

    #[test]
    fn narrow_colours_survive_a_full_rainbow_crest() {
        let mut m = Music::default();
        m.journey.unison = 1.;
        m.rhythm.dynamics.swell = 1.;
        for (id, &home) in THREADS.iter().enumerate() {
            if home < BANK {
                continue;
            }
            m.journey.current = id as u32;
            m.journey.next = id as u32;
            let shades = silk(home);
            for phrase in [0., 9., 18., 27.] {
                m.rhythm.phrase = phrase;
                for stop in spectrum(&m, true) {
                    assert_eq!(stop[3], 1.);
                    for c in 0..3 {
                        let limit = shades.iter().map(|v| v[c]).fold(0., f32::max);
                        assert!(stop[c] <= 1.22 * limit + 1e-6);
                    }
                }
            }
        }
        m.journey.current = 0;
        m.journey.mix = 0.5;
        assert_eq!(spectrum(&m, true)[0][3], 0.5);
    }

    #[test]
    fn spectrum_wraps_and_stays_bounded_on_every_visit() {
        let mut m = Music::default();
        for id in 0..THREADS.len() {
            m.journey.current = id as u32;
            m.journey.next = id as u32;
            for visit in 0..SILKS.len() {
                m.journey.appearance = [visit as u32; 2];
                m.rhythm.phrase = visit as f32 * 2.91;
                let gradient = spectrum(&m, true);
                assert_eq!(gradient[0], gradient[6]);
                for stop in gradient {
                    assert!(stop.iter().all(|v| (0.0..2.).contains(v)));
                    assert!(stop[..3].iter().any(|v| *v > 0.25));
                }
            }
        }
    }

    #[test]
    fn spectrum_follows_the_phrase_and_crest_but_respects_reduced_motion() {
        let mut m = Music::default();
        let quiet = spectrum(&m, true);
        let fixed = spectrum(&m, false);
        m.rhythm.phrase = 8.;
        assert_ne!(spectrum(&m, true), quiet);
        m.journey.unison = 1.;
        m.rhythm.dynamics.swell = 1.;
        for (a, b) in spectrum(&m, true)
            .iter()
            .flatten()
            .zip(silk(4).iter().flatten())
        {
            assert!((a - b).abs() < 1e-6);
        }
        assert_eq!(spectrum(&m, false), fixed);
    }

    #[test]
    fn handoff_agrees_at_both_ends() {
        let mut m = Music::default();
        m.harmony.tint = [0.52, -0.63];
        m.harmony.quality = 0.617;
        let from = palette(&m, true);
        let start = spectrum(&m, true);
        m.journey.next = 1;
        m.journey.appearance = [0, 2];
        assert_eq!(from, palette(&m, true));
        assert_eq!(start, spectrum(&m, true));
        m.journey.mix = 1.;
        let last = palette(&m, true);
        let arrival = spectrum(&m, true);
        m.journey.current = 1;
        m.journey.appearance = [2; 2];
        let next = palette(&m, true);
        for (a, b) in arrival
            .iter()
            .flatten()
            .zip(spectrum(&m, true).iter().flatten())
        {
            assert!((a - b).abs() < 1e-6);
        }
        for (a, b) in last.iter().flatten().zip(next.iter().flatten()) {
            assert!((a - b).abs() < 1e-6);
        }
    }
}
