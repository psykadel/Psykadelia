//! Device-independent visual pass. Only the host creates the presentation surface.
use crate::analysis::{HistoryStamp, Music, BANDS, ROWS, SCOPE};
use crate::choreography::special::Special;
use crate::choreography::spectroscope::Design;
#[path = "specials/chladni.rs"]
mod chladni;
#[path = "currents.rs"]
mod currents;
#[path = "specials/cyclide.rs"]
mod cyclide;
#[cfg(any(test, all(windows, feature = "windows-app")))]
#[path = "immersion/gallery.rs"]
pub(crate) mod gallery;
#[path = "geodesics.rs"]
mod geodesics;
#[path = "instruments.rs"]
mod instruments;
#[path = "specials/klein.rs"]
mod klein;
#[path = "ligature.rs"]
mod ligature;
#[path = "specials/maat.rs"]
mod maat;
#[path = "models.rs"]
mod models;
#[path = "specials/pascal.rs"]
mod pascal;
#[cfg(test)]
#[path = "pass_times.rs"]
mod pass_times;
#[path = "specials/ricochet.rs"]
mod ricochet;
#[path = "shaders.rs"]
mod shaders;
#[path = "specials.rs"]
mod specials;
#[path = "waves.rs"]
mod waves;

use bytemuck::{Pod, Zeroable};
use wgpu::util::DeviceExt;
use wgpu::*;

pub const FORMAT: TextureFormat = TextureFormat::Bgra8Unorm;
// The compute stage writes one position per node, shared by all adjoining
// line segments. No geometry readback.
const LOCAL_LIGHTS: u32 = 4816;
// The middle population in particle() drifts independently of the mesh.
const AMBIENT_STARS: std::ops::Range<u32> = 1472..2400;
const GROTTO_LIGHTS: u32 = 12288;
const MEDUSA_LIGHTS: u32 = 12288;
const NACRE_LIGHTS: u32 = 24576;
const DISK_STARS: u32 = 57344;
const ASHES_LIGHTS: u32 = 49152;
const MODE_LIGHTS: u32 = 67584;
const AXON_LIGHTS: u32 = 63488;
const SARI_LIGHTS: u32 = 20480;
const CORONA_LIGHTS: u32 = 57344;
const ARBOR_LIGHTS: u32 = 65536;
const FACET_LIGHTS: u32 = 38912;
const PLUME_LIGHTS: u32 = 73728;
const HELIX_LIGHTS: u32 = 49152;
const SEA_ROWS: u32 = 52;
const IRIS_ROWS: u32 = 15;
const ROW_COUNT: u32 = SEA_ROWS + IRIS_ROWS;
const SEA_STEPS: u32 = 384;
const IRIS_STEPS: u32 = SEA_STEPS;
const LONGITUDES: u32 = 32;
const PLUME_SPANS: [f32; 3] = [0.401, 0.317, 0.217];
// Give each sculpture its own range of GPU instance IDs. A flock and a
// single object then use the same vertex layout and one draw each.
const MODEL_INSTANCES: u32 = 1024;
// Several fully three-dimensional instruments share an atmosphere, but
// each has its own contour and material. All other pictures have individual
// Metal entry points, so inactive illustrations cost no fragment work.
const BACKGROUNDS: [&str; crate::choreography::WORLDS - 5] = [
    "wings",
    "palace",
    "disk",
    "jellies",
    "flower",
    "vision",
    "turbulence",
    "nocturne",
    "hummingbird",
    "canticle",
    "atlas",
    "mycelium",
    "strix",
    "orrery",
    "koi",
    "vesper",
    "mercury",
    "breaker",
    "galaxy",
    "luna",
    "stillpoint",
    "julia",
    "neon",
    "draco",
    "helix",
    "plume",
    "diviner",
    "facet",
    "mirage",
    "labyrinth",
    "majestic",
    "leviathan",
    "arbor",
    "citadel",
    "corona",
    "ballet",
    "synapse",
    "opal",
    "mirror",
    "puma",
    "chladni",
    "grotto",
    "phoenix",
    "paperflight",
    "switchyard",
    "barque",
    "counterflow",
    "wisteria",
    "pendulum",
    "tidepool",
    "arcade",
    "bismuth",
    "manta",
    "voltage",
    "cassini",
    "beacon",
    "ferrofluid",
    "damask",
    "slipstream",
    "reliquary",
    "strata",
    "borealis",
    "rill",
    "palmette",
    "halocline",
    "reversible",
    "antiphon",
    "redshift",
    "lantern",
    "inkfall",
    "harmonograph",
    "chambers",
    "sandglass",
    "fathom",
    "knotwork",
    "scorpio",
    "sidereal",
    "confluence",
    "undertow",
    "skyfall",
    "khepri",
    "stepwell",
    "octave",
    "sumi",
    "thunderhead",
    "hart",
    "cascade",
    "paradox",
    "offering",
    "starling",
    "geode",
    "argus",
    "hypnos",
    "iridescence",
    "caldera",
    "zephyr",
    "villarceau",
    "minogame",
    "foxfire",
    "aureole",
    "attractor",
    "pagoda",
    "babel",
    "odonata",
    "sirocco",
    "tempest",
    "radiolaria",
    "tesserae",
    "hanabi",
    "musicbox",
    "faraday",
    "glacier",
    "chiroptera",
    "walker",
    "leapfrog",
    "dionaea",
    "redwood",
    "systole",
    "organ",
    "scintilla",
    "whirl",
    "habitat",
    "vinyl",
    "hippocampus",
    "parhelion",
    "ascent",
    "harlequin",
    "memento",
    "actinia",
    "ariadne",
    "aerostat",
    "plasma",
    "ophanim",
    "prominence",
    "cenote",
    "rosette",
    "oxbow",
    "sarus",
    "lenticular",
    "pappus",
    "noctiluca",
    "janus",
    "monsoon",
    "rime",
    "parallax",
    "blackwater",
    "caravan",
    "millefiori",
    "cordillera",
    "vernation",
    "tachyon",
    "moirai",
    "skybridge",
    "siphonophore",
    "limelight",
    "anubis",
    "chromatogram",
    "karst",
    "counterphase",
    "alkahest",
    "shoal",
    "myriapod",
    "dichroic",
    "windhorse",
    "hypostyle",
    "dewpoint",
    "raster",
    "salinas",
    "thalassa",
    "triskelion",
    "bengal",
    "wayfinder",
    "azimuth",
    "sarabande",
    "cataract",
    "interlock",
    "psaltery",
    "lamassu",
    "kintsugi",
    "votive",
    "phosphene",
    "orchid",
    "umbra",
    "liftoff",
    "odeon",
    "isochron",
    "chameleon",
    "ebru",
    "interchange",
    "basalt",
    "kelir",
    "cantor",
    "palimpsest",
    "cadenza",
    "foundry",
    "tenement",
    "alpenglow",
    "zoetrope",
    "anamorph",
    "belfry",
    "jacquard",
    "mantis",
    "theia",
    "flotilla",
    "helianthus",
    "polder",
    "afterturn",
    "atta",
    "alembic",
    "pelagos",
    "doublet",
    "accretion",
    "interferometer",
    "naja",
    "lierne",
    "ignition",
    "talbot",
    "torii",
    "kaleidocycle",
    "tyrant",
    "gerris",
    "thermal",
    "ouchi",
    "chankillo",
    "turbofan",
    "sepia",
    "karman",
    "velodrome",
    "anabasis",
];
const BACKDROPS: usize = BACKGROUNDS.len();
const ROW_BYTES: usize = BANDS * 8 + 16;
const WAVE_OFFSET: u64 = ((ROWS + 1) * ROW_BYTES) as u64;
const CLOTH_OFFSET: u64 = WAVE_OFFSET + (SCOPE * 8) as u64;
const BOARD_OFFSET: u64 = CLOTH_OFFSET + std::mem::size_of::<pascal::Cloth>() as u64;
// A single Special owns the relief slot in any frame. All
// encodings have the same size and share the existing storage.
const _: () = assert!(chladni::GRAINS == cyclide::WORDS);
const _: () = assert!(klein::WORDS == cyclide::WORDS);
const RELIEF_OFFSET: u64 = BOARD_OFFSET + std::mem::size_of::<ricochet::Board>() as u64;
const GAIT_OFFSET: u64 = RELIEF_OFFSET + (cyclide::WORDS * 4) as u64;
const GAIT: &[u8; 32 * 128 * 8] = include_bytes!("sculptures/pursuit.stride");
const ATLAS_BYTES: u64 = GAIT_OFFSET + GAIT.len() as u64;

fn active_form(music: &Music, style: Style) -> [f32; 4] {
    let j = &music.journey;
    if style.motion < 0.5 {
        [0.; 4]
    } else if j.special.is_some() && j.mix == 0. {
        // While the Special is appearing, only the departing scene is
        // on stage. The fold starts once it is completely covered.
        [j.current as f32, j.current as f32, 0., j.depth]
    } else {
        [j.current as f32, j.next as f32, j.mix, j.depth]
    }
}

// Wide silhouettes need room for their moving extremities. Calculate
// the extra framing once per frame and ease it through the same transition.
// The backdrop retains depth in chapter.w. form.w carries this lens factor.
fn frame_fit([a, b, mix, _]: [f32; 4], width: u32, height: u32) -> f32 {
    let aspect = width as f32 / height.max(1) as f32;
    if aspect >= 1.47 {
        return 1.;
    }
    let inset = |id: f32| match id as u32 {
        0 | 28 | 157 | 173 | 181 => 0.18,
        8 | 19 | 25 | 40 | 44 | 148 | 158 | 160 | 175 | 177 | 182 | 183 | 186 | 199 | 202 | 204
        | 209 | 212 | 215 | 219 | 220 | 223 | 225 | 229 | 231 => 0.13,
        24 => 0.295,
        29 | 31 | 142 | 144 | 154 | 164 | 178 | 191 | 195 | 206 | 214 | 218 | 224 | 230 => 0.217,
        35 | 120 => 0.271,
        36 | 94 | 103 => 0.179,
        45 => 0.298,
        47 | 72 | 75 | 80 | 87 | 90 | 100 | 101 | 102 | 106 | 108 | 114 | 118 | 122 | 125 | 126
        | 127 | 128 | 130 | 132 | 133 | 135 | 137 | 150 | 166 | 168 | 190 => 0.311,
        48 | 50 | 54 | 64 | 67 | 68 | 71 | 76 | 117 => 0.241,
        57 | 140 => 0.292,
        53 | 85 | 93 | 97 | 111 => 0.386,
        _ => 0.,
    };
    let k = smooth(0.018, 0.982, mix);
    1. - ((1. - k) * inset(a) + k * inset(b)) * (1. - smooth(0.971, 1.47, aspect))
}

fn backdrop(id: f32) -> f32 {
    match id as u32 {
        7..=12 => 7.,
        13.. => id - 5.,
        _ => id,
    }
}

fn shader_source() -> String {
    // One list supplies both embedded production sources and the optional
    // hot-reload studio. A normal app never reads shader files from disk.
    let [bass, snare, metal] = PLUME_SPANS;
    let mut text = format!(
        "const STEPS = {SEA_STEPS}u;\nconst ROWS = {SEA_ROWS}u;\nconst ORBITS = {IRIS_ROWS}u;\n\
         const LONGITUDES = {LONGITUDES}u;\nconst MODEL_INSTANCES = {MODEL_INSTANCES}u;\n\
         const PLUME_SPANS = vec3f({bass},{snare},{metal});\n"
    );
    text.push_str(&instruments::declarations());
    #[cfg(test)]
    let dir = std::env::var_os("TIDE_SHADER_DIR");
    macro_rules! include_shader {
        ($($name:literal),+ $(,)?) => {
            $(
                let body = include_str!($name);
                #[cfg(test)]
                let replacement=dir.as_ref().map(|d|std::fs::read_to_string(std::path::Path::new(d).join($name)).unwrap());
                #[cfg(test)]
                let body = replacement.as_deref().unwrap_or(body);
                text.push_str(body);
                text.push('\n');
            )+
        }
    }
    include_shader!(
        "tide.wgsl",
        "folds.wgsl",
        "emission.wgsl",
        "prism.wgsl",
        "dream.wgsl",
        "dreamstate.wgsl",
        "currents.wgsl",
        "waves.wgsl",
        "instruments.wgsl",
        "jewelry.wgsl",
        "phosphor.wgsl",
        "shells.wgsl",
        "dust.wgsl",
        "kinetic.wgsl",
        "fabric.wgsl",
        "structures.wgsl",
        "encore.wgsl",
        "nature.wgsl",
        "ligature.wgsl",
        "specials/stage.wgsl",
        "specials/ziggurat.wgsl",
        "specials/syzygy.wgsl",
        "specials/cinnabar.wgsl",
        "specials/overdrive.wgsl",
        "specials/lamella.wgsl",
        "specials/perpetuum.wgsl",
        "specials/cradle.wgsl",
        "specials/splice.wgsl",
        "specials/echo.wgsl",
        "specials/intaglio.wgsl",
        "specials/nightline.wgsl",
        "specials/remanence.wgsl",
        "specials/kiln.wgsl",
        "specials/dendrite.wgsl",
        "specials/regolith.wgsl",
        "specials/feedback.wgsl",
        "specials/pascal.wgsl",
        "specials/simulcast.wgsl",
        "specials/klecks.wgsl",
        "specials/ricochet.wgsl",
        "specials/pursuit.wgsl",
        "specials/silicon.wgsl",
        "specials/pavo.wgsl",
        "specials/glycerin.wgsl",
        "specials/funambule.wgsl",
        "specials/ochre.wgsl",
        "specials/enfilade.wgsl",
        "specials/formant.wgsl",
        "specials/collider.wgsl",
        "specials/whorl.wgsl",
        "specials/sounding.wgsl",
        "specials/tether.wgsl",
        "specials/khipu.wgsl",
        "specials/augury.wgsl",
        "specials/coronet.wgsl",
        "specials/lupine.wgsl",
        "specials/terminus.wgsl",
        "specials/equilibrium.wgsl",
        "specials/radiograph.wgsl",
        "specials/vitreous.wgsl",
        "specials/sisyphus.wgsl",
        "specials/conduit.wgsl",
        "specials/mortise.wgsl",
        "specials/spindrift.wgsl",
        "specials/serpentine.wgsl",
        "specials/scalata.wgsl",
        "specials/cyclide.wgsl",
        "specials/nightfall.wgsl",
        "specials/maat.wgsl",
        "specials/brewster.wgsl",
        "specials/repartee.wgsl",
        "specials/oculus.wgsl",
        "specials/shigure.wgsl",
        "specials/chladni.wgsl",
        "specials/chronos.wgsl",
        "specials/plecotus.wgsl",
        "specials/dodecaplex.wgsl",
        "specials/knossos.wgsl",
        "specials/meridian.wgsl",
        "specials/lale.wgsl",
        "specials/longwu.wgsl",
        "specials/isobar.wgsl",
        "specials/frustule.wgsl",
        "specials/schlieren.wgsl",
        "specials/caracole.wgsl",
        "specials/marquetry.wgsl",
        "specials/tangram.wgsl",
        "specials/arcology.wgsl",
        "specials/confocal.wgsl",
        "specials/glissade.wgsl",
        "specials/klein.wgsl",
        "specials/matryoshka.wgsl",
        "specials/leonis.wgsl",
        "specials/arachne.wgsl",
        "specials/miura.wgsl",
        "specials/kineograph.wgsl",
        "specials/faro.wgsl",
        "specials/anura.wgsl",
        "specials/dubplate.wgsl",
        "sculpture.wgsl",
        "traces.wgsl",
        "worlds/skyward.wgsl",
        "worlds/seraph.wgsl",
        "worlds/enamel.wgsl",
        "worlds/quasar.wgsl",
        "worlds/drift.wgsl",
        "worlds/lotus.wgsl",
        "worlds/oracle.wgsl",
        "worlds/marble.wgsl",
        "worlds/hummingbird.wgsl",
        "worlds/canticle.wgsl",
        "worlds/atlas.wgsl",
        "worlds/mycelium.wgsl",
        "worlds/strix.wgsl",
        "worlds/orrery.wgsl",
        "worlds/koi.wgsl",
        "worlds/vesper.wgsl",
        "worlds/mercury.wgsl",
        "worlds/breaker.wgsl",
        "worlds/galaxy.wgsl",
        "worlds/luna.wgsl",
        "worlds/stillpoint.wgsl",
        "worlds/julia.wgsl",
        "worlds/neon.wgsl",
        "worlds/draco.wgsl",
        "worlds/helix.wgsl",
        "worlds/plume.wgsl",
        "worlds/diviner.wgsl",
        "worlds/facet.wgsl",
        "worlds/mirage.wgsl",
        "worlds/labyrinth.wgsl",
        "worlds/majestic.wgsl",
        "worlds/leviathan.wgsl",
        "worlds/arbor.wgsl",
        "worlds/citadel.wgsl",
        "worlds/corona.wgsl",
        "worlds/ballet.wgsl",
        "worlds/synapse.wgsl",
        "worlds/opal.wgsl",
        "worlds/mirror.wgsl",
        "worlds/puma.wgsl",
        "worlds/chladni.wgsl",
        "worlds/grotto.wgsl",
        "worlds/phoenix.wgsl",
        "worlds/paperflight.wgsl",
        "worlds/switchyard.wgsl",
        "worlds/barque.wgsl",
        "worlds/counterflow.wgsl",
        "worlds/wisteria.wgsl",
        "worlds/pendulum.wgsl",
        "worlds/tidepool.wgsl",
        "worlds/arcade.wgsl",
        "worlds/bismuth.wgsl",
        "worlds/manta.wgsl",
        "worlds/voltage.wgsl",
        "worlds/cassini.wgsl",
        "worlds/beacon.wgsl",
        "worlds/ferrofluid.wgsl",
        "worlds/damask.wgsl",
        "worlds/slipstream.wgsl",
        "worlds/reliquary.wgsl",
        "worlds/strata.wgsl",
        "worlds/borealis.wgsl",
        "worlds/rill.wgsl",
        "worlds/palmette.wgsl",
        "worlds/halocline.wgsl",
        "worlds/reversible.wgsl",
        "worlds/antiphon.wgsl",
        "worlds/redshift.wgsl",
        "worlds/lantern.wgsl",
        "worlds/inkfall.wgsl",
        "worlds/harmonograph.wgsl",
        "worlds/chambers.wgsl",
        "worlds/sandglass.wgsl",
        "worlds/fathom.wgsl",
        "worlds/knotwork.wgsl",
        "worlds/scorpio.wgsl",
        "worlds/sidereal.wgsl",
        "worlds/confluence.wgsl",
        "worlds/undertow.wgsl",
        "worlds/skyfall.wgsl",
        "worlds/khepri.wgsl",
        "worlds/stepwell.wgsl",
        "worlds/octave.wgsl",
        "worlds/sumi.wgsl",
        "worlds/thunderhead.wgsl",
        "worlds/hart.wgsl",
        "worlds/cascade.wgsl",
        "worlds/paradox.wgsl",
        "worlds/offering.wgsl",
        "worlds/starling.wgsl",
        "worlds/geode.wgsl",
        "worlds/argus.wgsl",
        "worlds/hypnos.wgsl",
        "worlds/iridescence.wgsl",
        "worlds/caldera.wgsl",
        "worlds/zephyr.wgsl",
        "worlds/villarceau.wgsl",
        "worlds/minogame.wgsl",
        "worlds/foxfire.wgsl",
        "worlds/aureole.wgsl",
        "worlds/attractor.wgsl",
        "worlds/pagoda.wgsl",
        "worlds/babel.wgsl",
        "worlds/odonata.wgsl",
        "worlds/sirocco.wgsl",
        "worlds/tempest.wgsl",
        "worlds/radiolaria.wgsl",
        "worlds/tesserae.wgsl",
        "worlds/hanabi.wgsl",
        "worlds/musicbox.wgsl",
        "worlds/faraday.wgsl",
        "worlds/glacier.wgsl",
        "worlds/chiroptera.wgsl",
        "worlds/walker.wgsl",
        "worlds/leapfrog.wgsl",
        "worlds/dionaea.wgsl",
        "worlds/redwood.wgsl",
        "worlds/systole.wgsl",
        "worlds/organ.wgsl",
        "worlds/scintilla.wgsl",
        "worlds/whirl.wgsl",
        "worlds/habitat.wgsl",
        "worlds/vinyl.wgsl",
        "worlds/hippocampus.wgsl",
        "worlds/parhelion.wgsl",
        "worlds/ascent.wgsl",
        "worlds/harlequin.wgsl",
        "worlds/memento.wgsl",
        "worlds/actinia.wgsl",
        "worlds/ariadne.wgsl",
        "worlds/aerostat.wgsl",
        "worlds/plasma.wgsl",
        "worlds/ophanim.wgsl",
        "worlds/prominence.wgsl",
        "worlds/cenote.wgsl",
        "worlds/rosette.wgsl",
        "worlds/oxbow.wgsl",
        "worlds/sarus.wgsl",
        "worlds/lenticular.wgsl",
        "worlds/pappus.wgsl",
        "worlds/noctiluca.wgsl",
        "worlds/janus.wgsl",
        "worlds/monsoon.wgsl",
        "worlds/rime.wgsl",
        "worlds/parallax.wgsl",
        "worlds/blackwater.wgsl",
        "worlds/caravan.wgsl",
        "worlds/millefiori.wgsl",
        "worlds/cordillera.wgsl",
        "worlds/vernation.wgsl",
        "worlds/tachyon.wgsl",
        "worlds/moirai.wgsl",
        "worlds/skybridge.wgsl",
        "worlds/siphonophore.wgsl",
        "worlds/limelight.wgsl",
        "worlds/anubis.wgsl",
        "worlds/chromatogram.wgsl",
        "worlds/karst.wgsl",
        "worlds/counterphase.wgsl",
        "worlds/alkahest.wgsl",
        "worlds/shoal.wgsl",
        "worlds/myriapod.wgsl",
        "worlds/dichroic.wgsl",
        "worlds/windhorse.wgsl",
        "worlds/hypostyle.wgsl",
        "worlds/dewpoint.wgsl",
        "worlds/raster.wgsl",
        "worlds/salinas.wgsl",
        "worlds/thalassa.wgsl",
        "worlds/triskelion.wgsl",
        "worlds/bengal.wgsl",
        "worlds/wayfinder.wgsl",
        "worlds/azimuth.wgsl",
        "worlds/sarabande.wgsl",
        "worlds/cataract.wgsl",
        "worlds/interlock.wgsl",
        "worlds/psaltery.wgsl",
        "worlds/lamassu.wgsl",
        "worlds/kintsugi.wgsl",
        "worlds/votive.wgsl",
        "worlds/phosphene.wgsl",
        "worlds/orchid.wgsl",
        "worlds/umbra.wgsl",
        "worlds/liftoff.wgsl",
        "worlds/odeon.wgsl",
        "worlds/isochron.wgsl",
        "worlds/chameleon.wgsl",
        "worlds/ebru.wgsl",
        "worlds/interchange.wgsl",
        "worlds/basalt.wgsl",
        "worlds/kelir.wgsl",
        "worlds/cantor.wgsl",
        "worlds/palimpsest.wgsl",
        "worlds/cadenza.wgsl",
        "worlds/foundry.wgsl",
        "worlds/tenement.wgsl",
        "worlds/alpenglow.wgsl",
        "worlds/zoetrope.wgsl",
        "worlds/anamorph.wgsl",
        "worlds/belfry.wgsl",
        "worlds/jacquard.wgsl",
        "worlds/mantis.wgsl",
        "worlds/theia.wgsl",
        "worlds/flotilla.wgsl",
        "worlds/helianthus.wgsl",
        "worlds/polder.wgsl",
        "worlds/afterturn.wgsl",
        "worlds/atta.wgsl",
        "worlds/alembic.wgsl",
        "worlds/pelagos.wgsl",
        "worlds/doublet.wgsl",
        "worlds/accretion.wgsl",
        "worlds/interferometer.wgsl",
        "worlds/naja.wgsl",
        "worlds/lierne.wgsl",
        "worlds/ignition.wgsl",
        "worlds/talbot.wgsl",
        "worlds/torii.wgsl",
        "worlds/kaleidocycle.wgsl",
        "worlds/tyrant.wgsl",
        "worlds/gerris.wgsl",
        "worlds/thermal.wgsl",
        "worlds/ouchi.wgsl",
        "worlds/chankillo.wgsl",
        "worlds/turbofan.wgsl",
        "worlds/sepia.wgsl",
        "worlds/karman.wgsl",
        "worlds/velodrome.wgsl",
        "worlds/anabasis.wgsl",
    );
    text
}
const SHEET_NODES: u32 = (SEA_STEPS + 1) * SEA_ROWS;
const NODES: u32 = SHEET_NODES + (IRIS_STEPS + 1) * IRIS_ROWS;
#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
pub struct Style {
    pub motion: f32,
    pub curl: f32,
    pub hue: f32,
    pub bloom: f32,
    pub trails: f32,
}

impl Default for Style {
    fn default() -> Self {
        Self {
            motion: 1.,
            curl: 1.,
            hue: 0.,
            bloom: 1.,
            trails: 1.,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq, Pod, Zeroable)]
pub struct RoomLight {
    pub(crate) color: [f32; 4],
    pub(crate) focus: [f32; 4],
    pub(crate) trail: [[f32; 4]; 2],
    pub(crate) echo: [f32; 4], // trailing RGB and continuous beat phase
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Scene {
    view: [f32; 4],
    spectrum: [f32; 4],
    transport: [f32; 4],
    style: [f32; 4],
    balance: [f32; 4],
    path: [f32; 4],
    timbre: [f32; 4],
    passage: [f32; 4],
    rhythm: [f32; 4],
    rhythm2: [f32; 4],
    stereo: [f32; 4],
    orbit: [f32; 4],
    chapter: [f32; 4],
    feeling: [f32; 4],
    rings: [f32; 4],
    weights: [f32; 4],
    form: [f32; 4],
    lead: [f32; 4],
    diction: [f32; 4],
    gesture: [f32; 4],
    poise: [f32; 4],
    chord: [f32; 4],
    tonality: [f32; 4],
    notes: [[f32; 4]; 3],
    upper: [[f32; 4]; 3],
    inks: crate::color::Pigments,
    silks: crate::color::Pigments,
    marks: [[f32; 4]; 6],
    pressure: [[f32; 4]; 3],
    side: [[f32; 4]; 3],
    glint: [f32; 4],
    pose: [f32; 4],
    tone: [f32; 4],
    kit: [f32; 4],
    sync: [f32; 4],
    dynamics: [f32; 4],
    melody: [f32; 4],
    climate: [f32; 4],
    variant: [f32; 4],
    wheel: [f32; 4],
    dream: [f32; 4],
    sheet: [f32; 4],
    wrap: [f32; 4],
    flight: [f32; 4],
    camera: [f32; 4],
    descent: [f32; 4],
    memories: [u32; 4],
    currents: [[f32; 4]; 3],
    waves: [f32; 4],
    room: RoomLight,
    solo: [f32; 4],
    framing: [f32; 4],
    special: [f32; 4],
    rig: [f32; 4],
    clouds: [u32; 4],
    strikes: [u32; 4],
    // Also consumed as DrawIndirectArgs. Keep it in the same queue write
    // as the scene, after acquiring the newest complete analysis snapshot.
    plumes: [u32; 4],
    particles: [u32; 4],
}

// Preserve the order and original IDs of the surviving strikes. Each one
// owns 64 filaments, all with the same duration and velocity.
fn plume_draw(marks: &[[f32; 4]; 6], motion: f32) -> ([u32; 4], [u32; 4]) {
    let mut slots = [0; 4];
    let mut count = 0;
    if motion >= 0.5 {
        for (group, span) in PLUME_SPANS.into_iter().enumerate() {
            for i in 0..4 {
                let age = marks[group * 2][i];
                let velocity = marks[group * 2 + 1][i];
                // Leave the exact floating point cutoff to the shader.
                if velocity <= 0. || age > span + 0.00001 {
                    continue;
                }
                slots[count / 4] |= (group as u32 * 4 + i as u32) << (8 * (count % 4));
                count += 1;
            }
        }
    }
    (slots, [2 * 19, count as u32 * 64, 0, 0])
}

/// Two non-overlapping ranges in the same draw. A scene never pays for
/// another's particles unless the two are actually dissolving together.
fn cloud_draw(form: [f32; 4]) -> ([u32; 4], [u32; 4]) {
    let lights = |id| match id {
        3 => MEDUSA_LIGHTS,
        9 => NACRE_LIGHTS,
        23 => DISK_STARS,
        47 => ASHES_LIGHTS,
        46 => GROTTO_LIGHTS,
        45 => MODE_LIGHTS,
        41 => AXON_LIGHTS,
        40 => SARI_LIGHTS,
        39 => CORONA_LIGHTS,
        37 => ARBOR_LIGHTS,
        32 => FACET_LIGHTS,
        30 => PLUME_LIGHTS,
        29 => HELIX_LIGHTS,
        _ => 0,
    };
    let a = form[0] as u32;
    let b = form[1] as u32;
    let n = lights(a);
    let m = if a == b { 0 } else { lights(b) };
    ([a, n, b, m], [4, LOCAL_LIGHTS + n + m, 0, 0])
}
pub struct Frame<'a> {
    pub time: f32,
    pub style: Style,
    pub target: &'a TextureView,
    pub width: u32,
    pub height: u32,
}
/// Encode geometry first, then upload music immediately before submission.
/// The queue consumes buffer writes before executing the recorded commands.
pub trait Visual {
    /// Only changes to this key require a different command buffer.
    type Plan: Copy + Eq;
    fn plan(music: &Music, style: Style) -> Self::Plan;
    fn encode(
        &mut self,
        device: &Device,
        encoder: &mut CommandEncoder,
        frame: &Frame,
        plan: Self::Plan,
    );
    fn upload(&self, queue: &Queue, music: &Music, frame: &Frame, room: RoomLight);
}
struct Targets {
    size: (u32, u32),
    deep: TextureView,
    painting: Texture,
    archive: Texture,
    memories: [u32; 4],
    settled: Option<u32>,
    light: TextureView,
    veil: TextureView,
    visions: TextureView,
    clock: currents::Clock,
    fields: [TextureView; 2],
    waves: waves::Targets,
    stage: Option<instruments::Stage>,
    transport: [BindGroup; 2],
    dream: [BindGroup; 2],
    diffuse: BindGroup,
    down: BindGroup,
    finish: [BindGroup; 2],
}
pub struct SpectralTide {
    hdr: TextureFormat,
    worlds: [RenderPipeline; BACKDROPS],
    materials: BindGroup,
    models: models::Models,
    weave: [ComputePipeline; 2],
    build: [BindGroup; 2],
    film: RenderPipeline,
    film_inputs: BindGroup,
    trace: RenderPipeline,
    trace_inputs: BindGroup,
    wires: RenderPipeline,
    plume: RenderPipeline,
    plume_inputs: BindGroup,
    accents: RenderPipeline,
    stars: BindGroup,
    downsample: RenderPipeline,
    diffuse: RenderPipeline,
    currents: RenderPipeline,
    waves: waves::Pipelines,
    instruments: instruments::Pipelines,
    specials: specials::Stage,
    throws: ricochet::Bank,
    quill: RenderPipeline,
    pen: BindGroup,
    dreamstate: RenderPipeline,
    compose: RenderPipeline,
    scene: Buffer,
    music: Buffer,
    // The cursor belongs to this GPU buffer, even if the visual moves
    // between renderers. Keep the shared Visual::upload interface.
    uploaded: std::sync::Mutex<HistoryStamp>,
    input: BindGroup,
    sampler: Sampler,
    reliefs: TextureView,
    targets: Option<Targets>,
    effects_ready: bool,
    #[cfg(any(test, all(windows, feature = "windows-app")))]
    points: Buffer,
    #[cfg(test)]
    pub counters: Option<pass_times::Counters>,
    // Isolate the trails' contribution in the pixel comparison test.
    #[cfg(test)]
    pub(crate) suppress_wave_overlay: bool,
    // Expose just the instrument, including only its fixed studio lights.
    #[cfg(test)]
    pub(crate) isolate_instrument: bool,
}
fn pipeline(
    device: &Device,
    modules: &shaders::Stages,
    vert: &str,
    frag: &str,
    format: TextureFormat,
    mesh: bool,
    layout: Option<&PipelineLayout>,
) -> RenderPipeline {
    let over = BlendComponent {
        src_factor: BlendFactor::One,
        dst_factor: if vert == "world_surface" {
            BlendFactor::One
        } else {
            BlendFactor::OneMinusSrcAlpha
        },
        operation: BlendOperation::Add,
    };
    device.create_render_pipeline(&RenderPipelineDescriptor {
        label: Some(frag),
        layout,
        vertex: VertexState {
            module: &modules[vert],
            entry_point: Some(vert),
            buffers: &[],
            compilation_options: Default::default(),
        },
        primitive: PrimitiveState {
            topology: if mesh {
                PrimitiveTopology::TriangleStrip
            } else {
                PrimitiveTopology::TriangleList
            },
            ..Default::default()
        },
        depth_stencil: None,
        multisample: Default::default(),
        fragment: Some(FragmentState {
            module: &modules[frag],
            entry_point: Some(frag),
            compilation_options: Default::default(),
            targets: &[Some(ColorTargetState {
                format,
                blend: (mesh || vert == "world_surface").then_some(BlendState {
                    color: over,
                    alpha: over,
                }),
                write_mask: ColorWrites::ALL,
            })],
        }),
        multiview: None,
        cache: None,
    })
}
fn group(
    device: &Device,
    pipeline: &RenderPipeline,
    resources: &[(u32, BindingResource)],
) -> BindGroup {
    let entries: Vec<_> = resources
        .iter()
        .map(|(k, r)| BindGroupEntry {
            binding: *k,
            resource: r.clone(),
        })
        .collect();
    device.create_bind_group(&BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    })
}
pub fn texture(device: &Device, w: u32, h: u32, format: TextureFormat) -> Texture {
    device.create_texture(&TextureDescriptor {
        label: None,
        size: Extent3d {
            width: w,
            height: h,
            depth_or_array_layers: 1,
        },
        mip_level_count: 1,
        sample_count: 1,
        dimension: TextureDimension::D2,
        format,
        view_formats: &[],
        usage: TextureUsages::RENDER_ATTACHMENT
            | TextureUsages::TEXTURE_BINDING
            | TextureUsages::COPY_SRC,
    })
}
// Two adjacent layers of a periodic grid in R and G. A single filtered
// fetch gives both endpoints of an interpolation through the third axis.
// This immutable 128 KiB tile is generated only when the device is opened.
fn lattice() -> Vec<u8> {
    let mut state = 0x6ecf7a11u32;
    let mut bytes = vec![0; 256 * 256 * 2];
    for pair in bytes.chunks_exact_mut(2) {
        state ^= state << 13;
        state ^= state >> 17;
        state ^= state << 5;
        pair[0] = (state >> 24) as u8;
    }
    for y in 0..256 {
        for x in 0..256 {
            let z = 256 * ((y + 17) % 256) + (x + 37) % 256;
            bytes[2 * (256 * y + x) + 1] = bytes[2 * z];
        }
    }
    bytes
}
fn material_layout(d: &Device) -> (BindGroupLayout, PipelineLayout) {
    let resource = |binding, ty| BindGroupLayoutEntry {
        binding,
        ty,
        visibility: ShaderStages::VERTEX_FRAGMENT,
        count: None,
    };
    let buffer = |ty| BindingType::Buffer {
        ty,
        has_dynamic_offset: false,
        min_binding_size: None,
    };
    let map = |filterable| BindingType::Texture {
        sample_type: TextureSampleType::Float { filterable },
        view_dimension: TextureViewDimension::D2,
        multisampled: false,
    };
    let bindings = d.create_bind_group_layout(&BindGroupLayoutDescriptor {
        label: Some("Material inputs"),
        entries: &[
            resource(0, buffer(BufferBindingType::Uniform)),
            resource(1, buffer(BufferBindingType::Storage { read_only: true })),
            resource(8, map(true)),
            resource(9, BindingType::Sampler(SamplerBindingType::Filtering)),
            resource(
                11,
                BindingType::Texture {
                    sample_type: TextureSampleType::Float { filterable: true },
                    view_dimension: TextureViewDimension::D2Array,
                    multisampled: false,
                },
            ),
            resource(18, map(false)),
            resource(19, map(true)),
            resource(20, map(true)),
            resource(21, map(true)),
        ],
    });
    let layout = d.create_pipeline_layout(&PipelineLayoutDescriptor {
        label: Some("Materials"),
        bind_group_layouts: &[&bindings],
        push_constant_ranges: &[],
    });
    (bindings, layout)
}
fn material_inputs(
    d: &Device,
    queue: &Queue,
    layout: &BindGroupLayout,
    scene: &Buffer,
    music: &Buffer,
    projections: &TextureView,
    glaze: &TextureView,
) -> BindGroup {
    let table = |label, width, height, format, data: &[u8]| {
        d.create_texture_with_data(
            queue,
            &TextureDescriptor {
                label: Some(label),
                size: Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: TextureDimension::D2,
                format,
                usage: TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            data,
        )
        .create_view(&Default::default())
    };
    let tile = table(
        "Spatial grain",
        256,
        256,
        TextureFormat::Rg8Unorm,
        &lattice(),
    );
    const ROCK: &[u8; 384 * 192 * 4] = include_bytes!("sculptures/regolith.rgba");
    let rock = table("Regolith", 384, 192, TextureFormat::Rgba8Unorm, ROCK);
    const COAST: &[u8; 768 * 384] = include_bytes!("sculptures/coast.r8");
    let coast = table("Meridian", 768, 384, TextureFormat::R8Unorm, COAST);
    let orbits = table(
        "Schwarzschild light paths",
        geodesics::WIDTH,
        geodesics::HEIGHT,
        TextureFormat::Rgba32Float,
        bytemuck::cast_slice(&geodesics::paths()),
    );
    let repeat = d.create_sampler(&SamplerDescriptor {
        label: Some("Seamless grain"),
        address_mode_u: AddressMode::Repeat,
        address_mode_v: AddressMode::Repeat,
        mipmap_filter: FilterMode::Linear,
        mag_filter: FilterMode::Linear,
        min_filter: FilterMode::Linear,
        ..Default::default()
    });
    d.create_bind_group(&BindGroupDescriptor {
        label: Some("Materials"),
        layout,
        entries: &[
            BindGroupEntry {
                binding: 0,
                resource: scene.as_entire_binding(),
            },
            BindGroupEntry {
                binding: 1,
                resource: music.as_entire_binding(),
            },
            BindGroupEntry {
                binding: 8,
                resource: BindingResource::TextureView(&tile),
            },
            BindGroupEntry {
                binding: 9,
                resource: BindingResource::Sampler(&repeat),
            },
            BindGroupEntry {
                binding: 11,
                resource: BindingResource::TextureView(projections),
            },
            BindGroupEntry {
                binding: 19,
                resource: BindingResource::TextureView(glaze),
            },
            BindGroupEntry {
                binding: 18,
                resource: BindingResource::TextureView(&orbits),
            },
            BindGroupEntry {
                binding: 20,
                resource: BindingResource::TextureView(&rock),
            },
            BindGroupEntry {
                binding: 21,
                resource: BindingResource::TextureView(&coast),
            },
        ],
    })
}
impl SpectralTide {
    // Return the simulated relief so a spatial pass can reuse the same
    // positions without a second solver run or reading back the GPU buffer.
    fn upload_snapshot(&self, q: &Queue, m: &Music, scene: Scene, motion: f32) -> Option<Vec<u32>> {
        let j = m.journey;
        let mut uploaded = self.uploaded.lock().unwrap();
        q.write_buffer(&self.scene, 0, bytemuck::bytes_of(&scene));
        q.write_buffer(&self.music, WAVE_OFFSET, bytemuck::cast_slice(&m.waveform));
        if j.special
            .is_some_and(|cue| cue.kind == Special::Pascal && cue.visible(motion))
        {
            q.write_buffer(
                &self.music,
                CLOTH_OFFSET,
                bytemuck::bytes_of(&pascal::weave(m)),
            );
        }
        if j.special
            .is_some_and(|cue| cue.kind == Special::Ricochet && cue.visible(motion))
        {
            q.write_buffer(
                &self.music,
                BOARD_OFFSET,
                bytemuck::cast_slice(&self.throws.strike(m)),
            );
        }
        let relief = j
            .special
            .filter(|cue| cue.visible(motion))
            .and_then(|cue| match cue.kind {
                Special::Cyclide => Some(cyclide::develop(m, cue.variation)),
                Special::Klein => Some(klein::colony(m, cue.variation)),
                Special::Chladni => Some(chladni::scatter(m, cue.age, cue.variation)),
                _ => None,
            });
        if let Some(words) = &relief {
            q.write_buffer(&self.music, RELIEF_OFFSET, bytemuck::cast_slice(words));
        }
        upload_history(&self.music, q, m, &mut uploaded);
        relief
    }

    pub fn new(d: &Device, queue: &Queue) -> Self {
        Self::build(d, queue, || true).unwrap()
    }

    // Check for cancellation between jobs without interrupting an in-flight driver call.
    pub(crate) fn build(
        d: &Device,
        queue: &Queue,
        ready: impl Fn() -> bool + Sync,
    ) -> Option<Self> {
        Self::build_layers(d, queue, ready, true)
    }

    // Immersion draws posed meshes in eye space and only needs the trace layers.
    fn build_layers(
        d: &Device,
        queue: &Queue,
        ready: impl Fn() -> bool + Sync,
        projected_meshes: bool,
    ) -> Option<Self> {
        let hdr = if d.features().contains(Features::RG11B10UFLOAT_RENDERABLE) {
            TextureFormat::Rg11b10Ufloat
        } else {
            TextureFormat::Rgba16Float
        };
        let stages = shaders::compile(d, &shader_source());
        if !ready() {
            return None;
        }
        let film = pipeline(d, &stages, "membrane", "thinfilm", hdr, true, None);
        let trace = pipeline(d, &stages, "trace", "filament", FORMAT, true, None);
        let wires = pipeline(d, &stages, "strand", "filament", FORMAT, true, None);
        let plume = pipeline(d, &stages, "eject", "ember", FORMAT, true, None);
        let downsample = pipeline(d, &stages, "screen", "down", hdr, false, None);
        let diffuse = pipeline(d, &stages, "screen", "diffuse", hdr, false, None);
        let currents = pipeline(
            d,
            &stages,
            "screen",
            "advect",
            TextureFormat::Rgba16Float,
            false,
            None,
        );
        let dreamstate = pipeline(
            d,
            &stages,
            "screen",
            "dreamstate",
            TextureFormat::Rgba8Unorm,
            false,
            None,
        );
        let compose = pipeline(d, &stages, "lensPlane", "finish", FORMAT, false, None);
        let (scene, music) = score_buffers(d, queue);
        let sampler = d.create_sampler(&SamplerDescriptor {
            mag_filter: FilterMode::Linear,
            min_filter: FilterMode::Linear,
            mipmap_filter: FilterMode::Linear,
            ..Default::default()
        });
        let waves = waves::Pipelines::new(d, &stages, &scene, &music);
        // Baked by script/sculpture/dreamstate.py. Keep the same array across resizes.
        let reliefs = d
            .create_texture_with_data(
                queue,
                &TextureDescriptor {
                    label: Some("Dreamstate reliefs"),
                    size: Extent3d {
                        width: 256,
                        height: 256,
                        depth_or_array_layers: 8,
                    },
                    mip_level_count: 3,
                    sample_count: 1,
                    dimension: TextureDimension::D2,
                    format: TextureFormat::Rgba8Unorm,
                    usage: TextureUsages::TEXTURE_BINDING,
                    view_formats: &[],
                },
                Default::default(),
                include_bytes!("sculptures/dreamstate.rgba"),
            )
            .create_view(&Default::default());
        let points = d.create_buffer(&BufferDescriptor {
            label: Some("Shared filament geometry"),
            size: NODES as u64 * 48,
            usage: if cfg!(test) {
                BufferUsages::STORAGE | BufferUsages::COPY_SRC
            } else {
                BufferUsages::STORAGE
            },
            mapped_at_creation: false,
        });
        // Individual entry points let Metal remove unrelated material code
        // before execution. Only the active pair will be encoded for a frame.
        let (bindings, layout) = material_layout(d);
        // Independent regions of the same point buffer. Keep the two
        // collections of scene functions out of each other's shaders.
        let compile_weave = || {
            ["weave", "orbits"].map(|entry| {
                d.create_compute_pipeline(&ComputePipelineDescriptor {
                    label: Some(entry),
                    layout: None,
                    module: &stages[entry],
                    entry_point: Some(entry),
                    compilation_options: Default::default(),
                    cache: None,
                })
            })
        };
        let compile_accents = || pipeline(d, &stages, "spark", "point_light", FORMAT, true, None);
        let compile_world = |entry: &str| {
            pipeline(
                d,
                &stages,
                "world_surface",
                entry,
                hdr,
                false,
                Some(&layout),
            )
        };
        // Start the longest jobs first so the remaining workers can
        // compile smaller paintings while the mesh and spectroscope load.
        // Keep the same thread budget for audio. All work finishes here,
        // before the first frame and before any dependent bindings.
        let (specials, weave, models, instruments, accents, worlds) = {
            use std::sync::{
                atomic::{AtomicUsize, Ordering},
                OnceLock,
            };
            let next = AtomicUsize::new(0);
            let specials = OnceLock::new();
            let weave = OnceLock::new();
            let models = OnceLock::new();
            let instruments = OnceLock::new();
            let accents = OnceLock::new();
            let slots = BACKGROUNDS.map(|_| OnceLock::new());
            let threads = std::thread::available_parallelism()
                .map_or(2, |n| n.get())
                .saturating_sub(2)
                .clamp(1, 8);
            std::thread::scope(|scope| {
                for _ in 0..threads {
                    scope.spawn(|| loop {
                        if !ready() {
                            break;
                        }
                        match next.fetch_add(1, Ordering::Relaxed) {
                            0 => {
                                specials.get_or_init(|| {
                                    specials::Stage::new(d, queue, &stages, &layout, &scene, &music)
                                });
                            }
                            1 => {
                                weave.get_or_init(compile_weave);
                            }
                            2 => {
                                models.get_or_init(|| {
                                    models::Models::new(
                                        d,
                                        &stages,
                                        &scene,
                                        &music,
                                        projected_meshes,
                                    )
                                });
                            }
                            3 => {
                                instruments.get_or_init(|| {
                                    instruments::Pipelines::new(d, &stages, &scene, &music)
                                });
                            }
                            4 => {
                                accents.get_or_init(compile_accents);
                            }
                            job => {
                                let i = job - 5;
                                let Some(entry) = BACKGROUNDS.get(i) else {
                                    break;
                                };
                                slots[i].get_or_init(|| compile_world(entry));
                            }
                        }
                    });
                }
            });
            if !ready() {
                return None;
            }
            (
                specials.into_inner().unwrap(),
                weave.into_inner().unwrap(),
                models.into_inner().unwrap(),
                instruments.into_inner().unwrap(),
                accents.into_inner().unwrap(),
                slots.map(|slot| slot.into_inner().unwrap()),
            )
        };
        let glaze = specials::underglaze(d, queue, &stages);
        let materials = material_inputs(
            d,
            queue,
            &bindings,
            &scene,
            &music,
            &models.projections,
            &glaze,
        );
        let build = weave.each_ref().map(|pipe| {
            d.create_bind_group(&BindGroupDescriptor {
                label: Some("Weave"),
                layout: &pipe.get_bind_group_layout(0),
                entries: &[
                    BindGroupEntry {
                        binding: 0,
                        resource: scene.as_entire_binding(),
                    },
                    BindGroupEntry {
                        binding: 1,
                        resource: music.as_entire_binding(),
                    },
                    BindGroupEntry {
                        binding: 5,
                        resource: points.as_entire_binding(),
                    },
                ],
            })
        });
        let input = group(
            d,
            &wires,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let film_inputs = group(
            d,
            &film,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let quill = pipeline(
            d,
            &stages,
            "quill",
            "deposit",
            TextureFormat::Rgba16Float,
            true,
            None,
        );
        let pen = group(
            d,
            &quill,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let trace_inputs = group(
            d,
            &trace,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let stars = group(
            d,
            &accents,
            &[
                (0, scene.as_entire_binding()),
                (1, music.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        let plume_inputs = group(
            d,
            &plume,
            &[
                (0, scene.as_entire_binding()),
                (6, points.as_entire_binding()),
            ],
        );
        Some(Self {
            hdr,
            worlds,
            materials,
            models,
            weave,
            build,
            wires,
            plume,
            plume_inputs,
            accents,
            stars,
            trace,
            trace_inputs,
            film,
            film_inputs,
            downsample,
            diffuse,
            currents,
            waves,
            instruments,
            specials,
            throws: ricochet::Bank::new(),
            quill,
            pen,
            dreamstate,
            compose,
            scene,
            music,
            uploaded: Default::default(),
            input,
            sampler,
            reliefs,
            targets: None,
            effects_ready: false,
            #[cfg(any(test, all(windows, feature = "windows-app")))]
            points,
            #[cfg(test)]
            counters: pass_times::Counters::new(d),
            #[cfg(test)]
            suppress_wave_overlay: false,
            #[cfg(test)]
            isolate_instrument: false,
        })
    }
    /// Test-only probe of the exact vertices consumed by the final native
    /// triangle strip. Production never copies geometry back to the CPU.
    #[cfg(test)]
    pub fn live_contour(&self, d: &Device, queue: &Queue) -> Vec<[f32; 3]> {
        Self::read_points(d, queue, &self.points, SEA_STEPS as usize + 1)
            .into_iter()
            .map(|n| [n[0], n[1], n[7]])
            .collect()
    }

    #[cfg(test)]
    fn read_points(d: &Device, queue: &Queue, src: &Buffer, count: usize) -> Vec<[f32; 12]> {
        let size = count as u64 * 48;
        let dest = d.create_buffer(&BufferDescriptor {
            label: Some("Spectral response probe"),
            size,
            usage: BufferUsages::COPY_DST | BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut cmd = d.create_command_encoder(&Default::default());
        cmd.copy_buffer_to_buffer(src, 0, &dest, 0, size);
        queue.submit([cmd.finish()]);
        dest.slice(..).map_async(MapMode::Read, |r| r.unwrap());
        d.poll(Maintain::Wait);
        let nodes = dest.slice(..).get_mapped_range();
        let profile = bytemuck::cast_slice(&nodes).to_vec();
        drop(nodes);
        dest.unmap();
        profile
    }
    #[cfg(test)]
    pub(crate) fn special_light(&self) -> &Texture {
        self.specials.light()
    }

    #[cfg(test)]
    pub(crate) fn reset_feedback(&mut self) {
        if let Some(targets) = &mut self.targets {
            targets.clock = currents::Clock::default();
        }
    }

    // Save the last complete painting before the next crossing replaces it.
    // The texture contains only generated art, before compositing the tunnel.
    // Do this after the late music snapshot, never during speculative encoding.
    pub(super) fn remember(
        &mut self,
        d: &Device,
        music: &Music,
        frame: &Frame,
    ) -> Option<CommandBuffer> {
        let targets = self.targets.as_mut()?;
        let style = frame.style;
        // Only the submitted encoder counts. A late change of scene can
        // discard an earlier encoder before it reaches the driver.
        self.effects_ready |= style.motion >= 0.5;
        targets.clock.advance(music, style, frame.time);
        let j = &music.journey;
        // The prediction may have requested a Special which this late
        // snapshot cancels. Retire its surfaces only after the replan.
        let on_stage = j.special.is_some_and(|cue| cue.visible(style.motion));
        if !on_stage {
            self.specials.release();
        }
        #[cfg(test)]
        assert_eq!(self.specials.loaded(), on_stage);
        if !history_enabled(music, style.motion) {
            targets.settled = None;
            return None;
        }
        if j.current == j.next {
            targets.settled = Some(j.current);
            return None;
        }
        if targets.settled.take() != Some(j.current) {
            return None;
        }
        // Keep the walls fixed if the next cue comes during the exit.
        if j.descent.exiting() {
            return None;
        }
        let [recent, previous, _, count] = targets.memories;
        let slot = (recent + 1) % 3;
        targets.memories = [slot, recent, previous, (count + 1).min(3)];
        let mut encoder = d.create_command_encoder(&Default::default());
        let mut dst = targets.archive.as_image_copy();
        dst.origin.z = slot;
        encoder.copy_texture_to_texture(
            targets.painting.as_image_copy(),
            dst,
            targets.painting.size(),
        );
        Some(encoder.finish())
    }

    fn resize(&mut self, d: &Device, w: u32, h: u32) {
        let scale = (1_075_000.0_f32 / (w as f32 * h as f32)).sqrt().min(1.);
        let painting = texture(
            d,
            (w as f32 * scale).round().max(1.) as u32,
            (h as f32 * scale).round().max(1.) as u32,
            self.hdr,
        );
        let deep = painting.create_view(&Default::default());
        let archive = d.create_texture(&TextureDescriptor {
            label: Some("Remembered worlds"),
            size: Extent3d {
                depth_or_array_layers: 3,
                ..painting.size()
            },
            mip_level_count: 1,
            sample_count: 1,
            dimension: TextureDimension::D2,
            format: self.hdr,
            view_formats: &[],
            usage: TextureUsages::COPY_DST | TextureUsages::TEXTURE_BINDING,
        });
        let wall = archive.create_view(&Default::default());
        let light =
            texture(d, (w / 4).max(1), (h / 4).max(1), self.hdr).create_view(&Default::default());
        let veil =
            texture(d, (w / 6).max(1), (h / 6).max(1), self.hdr).create_view(&Default::default());
        // Bound the cost of the procedural detail independently of Retina scale.
        let (dw, dh) = dream_size(w, h);
        let visions =
            texture(d, dw, dh, TextureFormat::Rgba8Unorm).create_view(&Default::default());
        let down = group(
            d,
            &self.downsample,
            &[
                (2, BindingResource::TextureView(&deep)),
                (3, BindingResource::Sampler(&self.sampler)),
            ],
        );
        let diffuse = group(
            d,
            &self.diffuse,
            &[
                (0, self.scene.as_entire_binding()),
                (3, BindingResource::Sampler(&self.sampler)),
                (4, BindingResource::TextureView(&light)),
            ],
        );
        // Half the painting dimensions, independent of Retina backing size.
        let fields = std::array::from_fn(|_| {
            texture(
                d,
                painting.width().div_ceil(2),
                painting.height().div_ceil(2),
                TextureFormat::Rgba16Float,
            )
            .create_view(&Default::default())
        });
        let transport = std::array::from_fn(|i| {
            group(
                d,
                &self.currents,
                &[
                    (0, self.scene.as_entire_binding()),
                    (2, BindingResource::TextureView(&deep)),
                    (3, BindingResource::Sampler(&self.sampler)),
                    (4, BindingResource::TextureView(&light)),
                    (14, BindingResource::TextureView(&fields[1 - i])),
                ],
            )
        });
        let waves = self.waves.resize(d, &self.scene, &self.sampler, dw, dh);
        let dream = std::array::from_fn(|i| {
            group(
                d,
                &self.dreamstate,
                &[
                    (0, self.scene.as_entire_binding()),
                    (2, BindingResource::TextureView(&deep)),
                    (3, BindingResource::Sampler(&self.sampler)),
                    (7, BindingResource::TextureView(&veil)),
                    (12, BindingResource::TextureView(&self.reliefs)),
                    (13, BindingResource::TextureView(&wall)),
                    (14, BindingResource::TextureView(&fields[i])),
                ],
            )
        });
        let finish = std::array::from_fn(|i| {
            group(
                d,
                &self.compose,
                &[
                    (0, self.scene.as_entire_binding()),
                    (2, BindingResource::TextureView(&deep)),
                    (3, BindingResource::Sampler(&self.sampler)),
                    (4, BindingResource::TextureView(&light)),
                    (7, BindingResource::TextureView(&veil)),
                    (10, BindingResource::TextureView(&visions)),
                    (15, BindingResource::TextureView(&waves.light[i])),
                ],
            )
        });
        self.targets = Some(Targets {
            size: (w, h),
            deep,
            painting,
            archive,
            memories: [0; 4],
            settled: None,
            clock: currents::Clock::default(),
            fields,
            waves,
            stage: None,
            transport,
            visions,
            dream,
            light,
            down,
            veil,
            diffuse,
            finish,
        })
    }
}
fn render_pass<'a>(
    encoder: &'a mut CommandEncoder,
    target: &TextureView,
    label: &str,
    #[cfg(test)] counters: &Option<pass_times::Counters>,
) -> RenderPass<'a> {
    encoder.begin_render_pass(&RenderPassDescriptor {
        label: Some(label),
        color_attachments: &[Some(RenderPassColorAttachment {
            view: target,
            resolve_target: None,
            ops: Operations {
                // These full-screen overlays may only need a clear. Both
                // their light and their opacity must be zero in that case.
                load: LoadOp::Clear(match label {
                    "Currents" | "Dreamstate" | "Wave echoes" => Color::TRANSPARENT,
                    _ => Color::BLACK,
                }),
                store: StoreOp::Store,
            },
        })],
        depth_stencil_attachment: None,
        #[cfg(not(test))]
        timestamp_writes: None,
        #[cfg(test)]
        timestamp_writes: counters.as_ref().map(|c| c.render(label)),
        occlusion_query_set: None,
    })
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Plan {
    worlds: [u32; 2],
    instrument: Design,
    special: Option<Special>,
    covered: bool,
    wires: bool,
    extra_lights: u32,
    effects: bool,
}

fn history_enabled(music: &Music, motion: f32) -> bool {
    motion >= 0.5
        && music.rhythm.life >= 0.035
        && !music.journey.special.is_some_and(|cue| cue.amount >= 1.)
}

impl Plan {
    fn nodes(self) -> u32 {
        if self.wires {
            NODES
        } else if self.worlds.iter().any(|&id| matches!(id, 7 | 9 | 35 | 42)) {
            // These backgrounds still use the sheet for their own image
            // and nacreDust. Only the hidden wires use the orbit rows.
            SHEET_NODES
        } else {
            0
        }
    }
}

fn score_buffers(d: &Device, queue: &Queue) -> (Buffer, Buffer) {
    let scene = d.create_buffer(&BufferDescriptor {
        label: Some("Scene"),
        size: std::mem::size_of::<Scene>() as u64,
        usage: BufferUsages::UNIFORM | BufferUsages::COPY_DST | BufferUsages::INDIRECT,
        mapped_at_creation: false,
    });
    let music = d.create_buffer(&BufferDescriptor {
        label: Some("Spectra"),
        size: ATLAS_BYTES,
        usage: if cfg!(test) {
            BufferUsages::STORAGE | BufferUsages::COPY_DST | BufferUsages::COPY_SRC
        } else {
            BufferUsages::STORAGE | BufferUsages::COPY_DST
        },
        mapped_at_creation: false,
    });
    // Bind the stride once. Only the clock and the music change per frame.
    queue.write_buffer(&music, GAIT_OFFSET, GAIT);
    (scene, music)
}
// Pack the live edge and each historical row in the same format as
// AtlasRow. A single mapped transfer covers any contiguous range.
fn upload_rows(music: &Buffer, q: &Queue, m: &Music, rows: std::ops::Range<usize>) {
    let offset = (rows.start * ROW_BYTES) as u64;
    let size = BufferSize::new((rows.len() * ROW_BYTES) as u64).unwrap();
    let mut transfer = q
        .write_buffer_with(music, offset, size)
        .expect("music atlas upload");
    for (i, dst) in rows.zip(transfer.chunks_exact_mut(ROW_BYTES)) {
        let (level, detail) = if i == 0 {
            (&m.edge, &m.detail)
        } else {
            (&m.history[i - 1], &m.retained[i - 1])
        };
        let (values, rest) = dst.split_at_mut(BANDS * 4);
        let (packed, pitch) = rest.split_at_mut(BANDS * 4);
        values.copy_from_slice(bytemuck::cast_slice(level));
        packed.copy_from_slice(bytemuck::cast_slice(detail));
        pitch.copy_from_slice(bytemuck::cast_slice(&m.pitch_track[i]));
    }
}

fn upload_history(music: &Buffer, q: &Queue, m: &Music, uploaded: &mut HistoryStamp) {
    let [tail, head] = m.stamp.changes_since(*uploaded);
    // Row zero always changes. Coalesce the beginning of the ring
    // with it, including full uploads for arbitrary offline snapshots.
    if tail.start == 0 {
        upload_rows(music, q, m, 0..tail.end + 1);
    } else {
        upload_rows(music, q, m, 0..head.end + 1);
        if !tail.is_empty() {
            upload_rows(music, q, m, tail.start + 1..tail.end + 1);
        }
    }
    *uploaded = m.stamp;
}

fn scene_snapshot(m: &Music, f: &Frame, room: RoomLight, targets: Option<&Targets>) -> Scene {
    let (w, h) = (f.width, f.height);
    let a = m.meter;
    let s = f.style;
    let activity = activity(m, f.time, s.motion);
    let r = m.rhythm;
    let j = m.journey;
    let v = m.voice;
    let h0 = m.harmony;
    let motion = s.motion;
    let form = active_form(m, s);
    let (flight, mut camera) = if form[0] == form[1] {
        ([0.; 4], [0.; 4])
    } else {
        j.flight.view(form[2], j.bridge[1])
    };
    let (clouds, particles) = cloud_draw(form);
    let (strikes, plumes) = plume_draw(&j.movement.marks, motion);
    let waves = waves::cues(m, s);
    let solo = j.instrument.visible(motion, j.mix);
    Scene {
        framing: solo.frame(&j, w.max(1) as f32 / h.max(1) as f32, &mut camera),
        solo: solo.uniform(targets.map_or(0., |t| t.clock.trace_step)),
        clouds,
        strikes,
        plumes,
        particles,
        rig: match j.special {
            Some(cue) if cue.kind == Special::Maat && cue.visible(motion) => maat::weigh(m),
            _ => [0.; 4],
        },
        special: j.special.map_or([0.; 4], |cue| {
            [
                cue.amount,
                cue.age,
                cue.variation as f32,
                specials::exposure(cue.kind),
            ]
        }),
        view: [w as f32, h as f32, f.time, activity.drive],
        spectrum: [a.bass, a.mid, a.treble, a.onset],
        transport: [m.next as f32, m.fraction, a.energy, s.motion],
        style: [s.curl, s.hue, s.bloom, s.trails],
        balance: activity.balance,
        path: activity.path,
        timbre: activity.timbre,
        passage: activity.passage,
        rhythm: [r.sub, r.body, r.kick, r.snap],
        rhythm2: [r.air, r.glitter, r.phase, r.lock],
        stereo: [r.pan, r.width, r.pattern, r.turn],
        orbit: [r.travel * motion, r.phrase * motion, r.life, r.bpm / 120.],
        chapter: [backdrop(form[0]), backdrop(form[1]), form[2], form[3]],
        form: [form[0], form[1], form[2], frame_fit(form, w, h)],
        feeling: [j.pitch, j.warmth, j.arousal, j.bow],
        rings: j.ripples,
        weights: j.weights,
        lead: [v.register, v.lead, v.presence, v.opening],
        diction: [v.brilliance, v.articulation, v.breath, v.pan],
        gesture: [v.vibrato, v.bend, v.phrase, m.pitch_track[0][0]],
        poise: j.poise,
        chord: [h0.quality, h0.tension, h0.change, h0.release],
        tonality: [h0.tint[0], h0.tint[1], h0.tonal, j.unison * motion],
        notes: bytemuck::cast(h0.chroma),
        upper: bytemuck::cast(m.upper),
        inks: crate::color::palette(m, motion >= 0.5),
        silks: crate::color::spectrum(m, motion >= 0.5),
        marks: j.movement.marks,
        pressure: bass_pressure(m, motion, w, h),
        side: j.movement.side,
        glint: j.movement.glint,
        pose: j.movement.pose,
        tone: j.movement.tone,
        dream: dream_cues(m, motion),
        sheet: sheet_cues(m, motion),
        wrap: wrap_cues(m, motion),
        flight,
        camera,
        descent: j.descent.view(motion, r.life),
        currents: targets.map_or([[0.; 4]; 3], |t| t.clock.cues),
        waves,
        memories: targets.map_or([0; 4], |t| t.memories),
        room: if motion < 0.5 {
            RoomLight::default()
        } else {
            room
        },
        wheel: if motion < 0.5 {
            [0.; 4]
        } else {
            j.movement.wheel
        },
        kit: [
            r.percussion[0],
            r.percussion[1],
            r.percussion[2],
            r.groove.fill,
        ],
        sync: [
            r.groove.certainty,
            r.groove.beats as f32,
            r.groove.swing,
            r.groove.syncopation,
        ],
        dynamics: [
            r.dynamics.level,
            r.dynamics.swell,
            r.dynamics.drop,
            r.dynamics.confidence,
        ],
        climate: if motion < 0.5 { [0.; 4] } else { j.climate },
        variant: if motion < 0.5 {
            [0.; 4]
        } else {
            [
                ((j.appearance[0] + u32::from(j.first_shape[0])) % 96) as f32,
                ((j.appearance[1] + u32::from(j.first_shape[1])) % 96) as f32,
                j.bridge[0],
                j.bridge[1],
            ]
        },
        melody: [
            v.inflection.register,
            v.inflection.direction,
            v.inflection.emphasis,
            v.inflection.release,
        ],
    }
}

impl Visual for SpectralTide {
    type Plan = Plan;

    fn plan(music: &Music, style: Style) -> Self::Plan {
        // The two active illustrations are additive. Keep a stable order
        // when they trade places. Sculptures can share a single sky.
        let form = active_form(music, style);
        let [current, next, ..] = form;
        let a = backdrop(current) as u32;
        let b = backdrop(next) as u32;
        let j = music.journey;
        let solo = j.instrument.visible(style.motion, j.mix);
        let special = j.special.filter(|cue| cue.visible(style.motion));
        let wires = solo.amount < 1.;
        Plan {
            worlds: [a.min(b), a.max(b)],
            instrument: solo.design,
            special: special.map(|cue| cue.kind),
            covered: special.is_some_and(|cue| cue.amount >= 1.),
            // A tunnel can still be closing at very low energy.
            effects: history_enabled(music, style.motion)
                || j.descent.view(style.motion, music.rhythm.life)[0] > 0.,
            wires,
            extra_lights: if wires {
                0
            } else {
                let ([_, left, _, right], _) = cloud_draw(form);
                left + right
            },
        }
    }

    fn upload(&self, q: &Queue, m: &Music, f: &Frame, room: RoomLight) {
        let motion = f.style.motion;
        let scene = scene_snapshot(m, f, room, self.targets.as_ref());
        #[cfg(test)]
        let scene = if self.suppress_wave_overlay {
            Scene {
                waves: [0.; 4],
                ..scene
            }
        } else {
            scene
        };
        self.upload_snapshot(q, m, scene, motion);
    }

    fn encode(&mut self, d: &Device, encoder: &mut CommandEncoder, f: &Frame, plan: Self::Plan) {
        let size = (f.width, f.height);
        if self.targets.as_ref().map(|t| t.size) != Some(size) {
            self.resize(d, f.width, f.height);
        }
        let targets = self.targets.as_mut().unwrap();
        let slot = targets.clock.write;
        if let Some(kind) = plan.special {
            self.specials.prepare(
                kind,
                d,
                encoder,
                size,
                specials::Inputs {
                    scene: &self.scene,
                    music: &self.music,
                    sampler: &self.sampler,
                    materials: &self.materials,
                    hdr: self.hdr,
                    downsample: &self.downsample,
                },
            );
        }
        // Only the two dissolves need a painting underneath. Stop
        // feedback while covered so no old light survives the cut.
        if let Some(kind) = plan.special.filter(|_| plan.covered) {
            let mut pass = render_pass(
                encoder,
                f.target,
                "Spectral Tide",
                #[cfg(test)]
                &self.counters,
            );
            self.specials.present(kind, &mut pass);
            return;
        }
        #[cfg(test)]
        if self.isolate_instrument {
            // A reflection of a reacting painting could otherwise pass a
            // foreground test with no change to the instrument itself.
            for view in [&targets.deep, &targets.light] {
                drop(render_pass(encoder, view, "Unlit", &None));
            }
            self.instruments.prepare(encoder, plan.instrument);
            self.instruments.shade(
                d,
                encoder,
                plan.instrument,
                targets,
                &self.scene,
                &self.sampler,
            );
            let mut pass = render_pass(encoder, f.target, "Isolated instrument", &None);
            self.instruments
                .present(&mut pass, plan.instrument, targets);
            return;
        }
        // Some drivers finish compiling on first use. Run the brushes on
        // the first full-motion frame so the first note won't have to wait.
        let effects = plan.effects || (!self.effects_ready && f.style.motion >= 0.5);
        if effects {
            self.waves.encode(
                encoder,
                &targets.waves,
                slot,
                #[cfg(test)]
                &self.counters,
            );
        } else {
            // No visible trails. Reset the clock on submission and let the
            // next lit frame seed its own history, even across a resize.
            #[cfg(test)]
            if self.counters.is_some() {
                drop(render_pass(
                    encoder,
                    &targets.waves.light[slot],
                    "Wave echoes",
                    &self.counters,
                ));
            }
        }
        let nodes = plan.nodes();
        if nodes != 0 {
            let mut pass = encoder.begin_compute_pass(&ComputePassDescriptor {
                label: Some("Weave"),
                #[cfg(not(test))]
                timestamp_writes: None,
                #[cfg(test)]
                timestamp_writes: self.counters.as_ref().map(pass_times::Counters::weave),
            });
            pass.set_pipeline(&self.weave[0]);
            pass.set_bind_group(0, &self.build[0], &[]);
            pass.dispatch_workgroups(SHEET_NODES.div_ceil(64), 1, 1);
            if nodes > SHEET_NODES {
                pass.set_pipeline(&self.weave[1]);
                pass.set_bind_group(0, &self.build[1], &[]);
                pass.dispatch_workgroups((nodes - SHEET_NODES).div_ceil(64), 1, 1);
            }
        } else {
            // Preserve the optional stage clock even on a skipped pass.
            #[cfg(test)]
            if let Some(counters) = &self.counters {
                drop(encoder.begin_compute_pass(&ComputePassDescriptor {
                    label: Some("Weave"),
                    timestamp_writes: Some(counters.weave()),
                }));
            }
        }
        self.models.paint(encoder, plan.worlds);
        self.instruments.prepare(encoder, plan.instrument);
        {
            let mut pass = render_pass(
                encoder,
                &targets.deep,
                "Dream",
                #[cfg(test)]
                &self.counters,
            );
            pass.set_bind_group(0, &self.materials, &[]);
            let [a, b] = plan.worlds;
            pass.set_pipeline(&self.worlds[a as usize]);
            pass.draw(0..3, a..a + 1);
            if b != a {
                pass.set_pipeline(&self.worlds[b as usize]);
                pass.draw(0..3, b..b + 1);
            }
            // Let the moving folds illuminate the surrounding material
            // before bloom. Only the fine threads need native resolution.
            // Some worlds use the membrane as their main illustration.
            if nodes != 0 {
                pass.set_pipeline(&self.film);
                pass.set_bind_group(0, &self.film_inputs, &[]);
                pass.draw(0..2 * (SEA_STEPS + 1), 0..SEA_ROWS - 1);
            }
        }
        for (label, target, pipe, bind) in [
            ("Gather", &targets.light, &self.downsample, &targets.down),
            ("Diffuse", &targets.veil, &self.diffuse, &targets.diffuse),
            (
                "Currents",
                &targets.fields[slot],
                &self.currents,
                &targets.transport[slot],
            ),
            (
                "Dreamstate",
                &targets.visions,
                &self.dreamstate,
                &targets.dream[slot],
            ),
        ] {
            let mut pass = render_pass(
                encoder,
                target,
                label,
                #[cfg(test)]
                &self.counters,
            );
            if !effects && matches!(label, "Currents" | "Dreamstate") {
                continue;
            }
            pass.set_pipeline(pipe);
            pass.set_bind_group(0, bind, &[]);
            pass.draw(0..3, 0..1);
            if label == "Currents" && plan.wires {
                pass.set_pipeline(&self.quill);
                pass.set_bind_group(0, &self.pen, &[]);
                pass.draw(0..2 * (SEA_STEPS + 1), 0..1);
            }
        }
        self.instruments.shade(
            d,
            encoder,
            plan.instrument,
            targets,
            &self.scene,
            &self.sampler,
        );
        // Tone-map the reduced HDR field and blend native geometry directly
        // into the drawable. No second full-resolution texture or blit.
        {
            let mut pass = render_pass(
                encoder,
                f.target,
                "Spectral Tide",
                #[cfg(test)]
                &self.counters,
            );
            pass.set_pipeline(&self.compose);
            pass.set_bind_group(0, &targets.finish[slot], &[]);
            pass.draw(0..3, 0..1);
            // Far to near. The sheet fills in two cross-lines per interval.
            // The first row is drawn separately over the other light.
            if plan.wires {
                pass.set_pipeline(&self.wires);
                pass.set_bind_group(0, &self.input, &[]);
                let overlaps = ROW_COUNT - 1;
                pass.draw(0..2 * (IRIS_STEPS + 1), 0..IRIS_ROWS);
                pass.draw(0..2 * (SEA_STEPS + 1), IRIS_ROWS..overlaps);
                pass.draw(0..2 * SEA_ROWS, overlaps..overlaps + 3 * LONGITUDES);
            }
            // In Reduce Motion the scene has no clouds, plume_draw has
            // no strikes, and every local spark has exactly zero emission.
            if f.style.motion != 0. {
                if plan.wires {
                    pass.set_pipeline(&self.plume);
                    pass.set_bind_group(0, &self.plume_inputs, &[]);
                    pass.draw_indirect(&self.scene, std::mem::offset_of!(Scene, plumes) as u64);
                }
                pass.set_pipeline(&self.accents);
                pass.set_bind_group(0, &self.stars, &[]);
                if plan.wires {
                    pass.draw_indirect(&self.scene, std::mem::offset_of!(Scene, particles) as u64);
                } else {
                    // spark() scales every other local population to zero.
                    // Preserve the instance IDs and additive order of the rest.
                    pass.draw(0..4, AMBIENT_STARS);
                    if plan.extra_lights != 0 {
                        pass.draw(0..4, LOCAL_LIGHTS..LOCAL_LIGHTS + plan.extra_lights);
                    }
                }
            }
            if plan.wires {
                pass.set_pipeline(&self.trace);
                pass.set_bind_group(0, &self.trace_inputs, &[]);
                pass.draw(0..2 * (SEA_STEPS * 4 + 1), 0..2);
            }
            self.instruments
                .present(&mut pass, plan.instrument, targets);
            if let Some(kind) = plan.special {
                self.specials.present(kind, &mut pass);
            }
        }
    }
}
struct Activity {
    drive: f32,
    balance: [f32; 4],
    path: [f32; 4],
    timbre: [f32; 4],
    passage: [f32; 4],
}

fn smooth(a: f32, b: f32, x: f32) -> f32 {
    let v = ((x - a) / (b - a)).clamp(0., 1.);
    v * v * (3. - 2. * v)
}

// Keep the same orientation through the frame where next becomes current.
fn scene_offset(m: &Music) -> f32 {
    let j = &m.journey;
    let offset = |id: u32| (id as f32 * 2.4).sin();
    let blend = smooth(0., 1., j.mix);
    offset(j.current) * (1. - blend) + offset(j.next) * blend
}

// Wrap the grid independently of scene changes. Let the radius sweep from
// a tight shell to a deep tunnel and back on a different musical clock.
fn wrap_cues(m: &Music, motion: f32) -> [f32; 4] {
    let r = &m.rhythm;
    if motion < 0.5 || r.life <= 0. {
        return [0.; 4];
    }
    let t = r.travel;
    let phrase = r.phrase;
    let shift = scene_offset(m);
    let turn = 0.146 * phrase + 0.035 * t - 0.52 + 0.29 * (0.117 * t).sin();
    let entry = smooth(0., 4.2, t + phrase) * smooth(0., 0.28, r.life);
    let wrap = entry * smooth(-0.91, -0.06, turn.cos());
    let depth = (0.207 * t + 0.082 * phrase - 1.71).sin();
    let tunnel = smooth(-0.63, 0.72, depth + 0.39 * shift);
    let petals = smooth(-0.8, 0.8, (0.19 * t + 1.24).sin() - 0.24 * shift);
    let bank = 0.59 * (0.119 * phrase + 0.31 - 1.34 * shift).cos() + 0.41 * shift;
    [wrap, tunnel, petals, bank]
}

// Scene changes steer the folds without restarting the cycle.
fn sheet_cues(m: &Music, motion: f32) -> [f32; 4] {
    let r = &m.rhythm;
    if motion < 0.5 || r.life <= 0. {
        return [0.; 4];
    }
    let t = r.travel;
    // Only the broad silhouette follows these slower clocks. The live
    // edge and each historical row still sample the original spectrum.
    let phase = 0.218 * r.phrase - 0.68 + 0.38 * (0.157 * t).sin();
    let entrance = smooth(0., 2.4, t + r.phrase) * smooth(0., 0.28, r.life);
    let open = smooth(-0.83, 0.64, phase.cos()) * entrance;
    let shift = scene_offset(m);
    // Blend the poses themselves. Sweeping the phase between two distant
    // offsets could open and close the wings in the same transition.
    let wing = 0.30 * t + 0.84;
    let wings = smooth(-0.86, 0.89, 0.78 * wing.sin() + 0.22 * shift);
    let twist = 0.82 * (0.15 * t + 0.083 * r.phrase).sin() - 0.18 * shift;
    let bank = 0.79 * (0.24 * t).cos() + 0.21 * shift;
    [open, wings, twist, bank]
}

fn dream_size(w: u32, h: u32) -> (u32, u32) {
    let scale = (409_600. / (w as f32 * h as f32)).sqrt().min(1.);
    let fit = |x| ((x as f32 * scale) as u32).max(1);
    (fit(w), fit(h))
}

// The long breath follows the performed bar clock. A held melody can open
// the pattern without a drum track. The instantaneous hits stay separate.
fn dream_cues(m: &Music, motion: f32) -> [f32; 4] {
    let r = &m.rhythm;
    if !history_enabled(m, motion) {
        return [0.; 4];
    }
    let j = &m.journey;
    let bar = j.movement.wheel[2] * std::f32::consts::TAU;
    let tide = (bar / 4. - 0.81 + 0.79 * (r.phrase * 0.28).sin()).cos();
    let [_, drive, novelty, recall] = j.climate;
    let energy = 0.23 * j.arousal + 0.295 * drive + 0.13 * j.unison;
    let sustain = 0.22 * j.poise[2] + 0.12 * recall + 0.08 * novelty;
    let breath = 0.185 * tide - 0.14 * (bar / 8.).cos();
    let depth = smooth(0.035, 0.84, r.life) * (0.215 + energy + sustain + breath).clamp(0., 1.);
    [depth, (bar / 8.).sin(), scene_offset(m), (bar / 12.).cos()]
}

// Keep each wave in flight during a double kick. Share a bounded lens
// across them and sample its suspension in audio time, once per frame.
fn bass_pressure(m: &Music, motion: f32, w: u32, h: u32) -> [[f32; 4]; 3] {
    use std::f32::consts::TAU;
    let mut radii = [0.; 4];
    let mut forces = [0_f32; 4];
    let mut recoil = [0_f32; 4];
    if motion < 0.5 {
        return [radii, forces, recoil];
    }
    let movement = &m.journey.movement;
    let marks = &movement.marks;
    let drop = m.rhythm.dynamics.drop;
    for i in 0..3 {
        let age = marks[0][i];
        let velocity = marks[1][i];
        let power = smooth(0.09, 0.82, velocity);
        if age >= 0.29 || power == 0. {
            continue;
        }
        // The beat clock and sustained sub level can't trigger this lens.
        // Rise over two frames at 60 Hz, measured in audio time.
        let hit = power * (0.14 + 0.86 * smooth(0., 0.039, age));
        let t = age / 0.29;
        radii[i] = 0.08 + 2.12 * t * (1.47 - 0.47 * t);
        forces[i] = hit * (1. - smooth(0.088, 0.29, age));
        let push = hit * (1. - smooth(0.039, 0.21, age));
        forces[3] = forces[3].max(push);
        if age < 0.17 && velocity > 0.32 {
            // Let the bright side of the wave lead the pan. Swinging
            // into a hit too soon slides the picture the other way.
            // Centred drums still rock across the bar from the onset.
            let lean = (TAU * movement.wheel[2] + 0.91).sin() * 0.52;
            let pan = movement.side[0][i];
            let side = lean * (1. - pan.abs()) + pan * smooth(0.018, 0.041, age);
            let weight = smooth(0.32, 0.99, velocity);
            // A short upward kick and a smaller counterstroke. The first
            // drum after a lull displaces more weight and springs back later.
            let phase = age * TAU * (10. - 2. * drop);
            let envelope = smooth(0., 0.011, age) * (1. - smooth(0.066, 0.17, age));
            let spring = envelope * weight * (-13. * age).exp() * (1. + 0.18 * drop);
            recoil[0] += spring * side * (phase * 1.25).sin() * 0.012;
            recoil[1] += spring * phase.sin() * 0.0188;
            recoil[2] += spring * side * (phase * 0.72).sin() * 0.008;
        }
    }
    // Translation is in short-edge units. Bound both axes of the small
    // rotation inside the zoom margin even in panoramic or portrait windows.
    let (w, h) = (w.max(1) as f32, h.max(1) as f32);
    let dx = w.min(h) / w;
    let dy = w.min(h) / h;
    let limit = |v: f32, cap: f32| v.clamp(-cap * forces[3], cap * forces[3]);
    let roll = limit(recoil[2], 0.009);
    recoil = [
        limit(recoil[0], 0.012) * dx,
        limit(recoil[1], 0.022) * dy,
        -roll * dx * dx,
        roll * dy * dy,
    ];
    [radii, forces, recoil]
}

// Large folds respond to a whole phrase. This rolling, tapered window
// drives the camera only. Row zero always comes from the newest FFT.
fn activity(m: &Music, time: f32, motion: f32) -> Activity {
    let a = m.meter;
    let mut sums = [0.; 3];
    let mut mass = 0.;
    let mut weighted = 0.;
    let mut weight = 0.;
    let mut variance = 0.;
    const WINDOW: usize = 124;
    for age in 0..WINDOW {
        let row = &m.history[(m.next + ROWS - 1 - age) % ROWS];
        let x = (age as f32 + m.fraction) / WINDOW as f32;
        let w = x * x * (1. - x).powi(4);
        weight += w;
        let mut row_mass = 0.;
        // Keep the original summation order while giving each frequency
        // range a fixed accumulator, without a conditional per band.
        let mut accumulate = |range: std::ops::Range<usize>, sum: &mut f32| {
            for i in range.step_by(2) {
                let b = row[i];
                let v = b * w;
                *sum += v;
                weighted += i as f32 * v;
                row_mass += b;
            }
        };
        accumulate(0..38, &mut sums[0]);
        accumulate(38..96, &mut sums[1]);
        accumulate(96..BANDS, &mut sums[2]);
        mass += row_mass * w;
        variance += row_mass * row_mass * w;
    }
    let mean = mass / weight;
    let flux = ((variance / weight - mean * mean).max(0.)).sqrt() / 64.;
    let centroid = (weighted + 32. * weight) / ((mass + 0.5 * weight) * 128.);
    let bass = (sums[0] / (19. * weight)).min(1.);
    let mid = (sums[1] / (29. * weight)).min(1.);
    let high = (sums[2] / (16. * weight)).min(1.);
    let body = (0.97 * bass + 0.80 * mid + 0.40 * high).min(1.);
    let air = 0.5 + 0.5 * (0.27 * time + 1.9 * centroid + 0.67).sin();
    let presence = smooth(0., 0.91, a.energy * 0.61 + body * 0.91);
    let drive = 1.19 - 0.33 * body;
    let flute = smooth(0.016, 0.39, high);
    let swell_low = smooth(0.18, 0.66, bass);
    let expanse = 0.28 * a.energy + 1.04 * body;
    let flow = 0.5 + 0.5 * (0.365 * time + 1.68 + 0.82 * (mid - bass)).cos();
    let swell = smooth(0.27, 0.677, expanse);
    let fold = smooth(0.15, 0.895, flow) * swell * motion;
    let crest = smooth(0.047, 0.663, expanse) * (0.48 + 0.52 * air) * motion;
    let swing = 0.5 + 0.5 * (time * 0.173 + 2.2 * centroid).sin();
    let wings = smooth(0.28, 0.84, 1. - swing) * swell * motion;
    let pearl = 0.5 + 0.5 * (time * 0.243 + 1.2 + bass * 1.7).cos();
    let edge = (a.onset * (0.11 + 0.89 * presence)).min(1.);
    let braid = smooth(-0.34, 0.71, (time * 0.184 + 0.74 + bass - mid).cos()) * motion;
    Activity {
        drive,
        balance: [
            centroid,
            body,
            (a.left - a.right) / (0.05 + a.left + a.right),
            presence,
        ],
        path: [
            (time * 0.31).sin() * motion,
            (time * 0.162 + 0.6).cos() * motion,
            fold,
            crest,
        ],
        timbre: [swell_low, mid, flute, smooth(0.012, 0.095, flux)],
        passage: [wings, pearl, edge, braid],
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    #[ignore = "Live snapshot handoff and GPU buffer readback"]
    fn live_atlas_matches_the_analyzer_across_stalls_and_custom_frames() {
        use crate::{renderer::Renderer, Analyzer, Input, Shared, HOP};
        // Drive the real input handoff synchronously, without a device or a
        // background worker injecting silence during the readbacks.
        let input = Input {
            shared: std::sync::Arc::new(Shared {
                wake: None,
                queue: crossbeam_queue::ArrayQueue::new(1),
                quit: Default::default(),
                dropped: Default::default(),
                music: Default::default(),
                accents: Default::default(),
            }),
            worker: None,
        };
        let mut r = unsafe { Renderer::new(std::ptr::null_mut()).unwrap() };
        let dest = r.device.create_buffer(&BufferDescriptor {
            label: Some("Atlas probe"),
            size: ATLAS_BYTES,
            usage: BufferUsages::MAP_READ | BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let (width, height) = (192, 108);
        let target = r.offscreen(width, height).create_view(&Default::default());
        let style = Style::default();
        let mut a = Analyzer::new(48000.);
        let mut n = 0;
        // At 48 kHz, hop 749 leaves the head in the last slot. Skip several
        // rows across the wrap, and later skip more than a complete lap.
        for hops in [1, 3, 745, 12, 0, 800, 1, 4] {
            if hops == 0 {
                let frame = Frame {
                    time: 0.,
                    style,
                    target: &target,
                    width,
                    height,
                };
                r.draw(frame, |m| {
                    m.history[37].fill(0.83);
                    m.retained[61].fill(42);
                    m.pitch_track[41].fill(0.25);
                });
            } else if hops == 4 {
                a.change_rate(96000.);
            }
            for _ in 0..hops {
                let block: [_; HOP] = std::array::from_fn(|i| {
                    let t = (n * HOP + i) as f32;
                    [(0.013 * t).sin(), (0.031 * t).cos()]
                });
                n += 1;
                a.push(&block, (n * HOP) as f64 / 48000.);
            }
            // Reuse the relief for a different Special immediately
            // after the history replacement. Preserve the stride table.
            if matches!(hops, 800 | 12 | 4) {
                a.music.journey.special = Some(crate::choreography::special::Cue {
                    kind: match hops {
                        800 => Special::Cyclide,
                        12 => Special::Chladni,
                        _ => Special::Klein,
                    },
                    amount: 1.,
                    age: 7.,
                    variation: 17,
                });
            }
            let m = &a.music;
            input.shared.music.lock().unwrap().update_live_from(m);
            r.draw_latest(&input, 0., style, &target, width, height);
            let mut cmd = r.device.create_command_encoder(&Default::default());
            cmd.copy_buffer_to_buffer(&r.visual.music, 0, &dest, 0, ATLAS_BYTES);
            r.queue.submit([cmd.finish()]);
            dest.slice(..)
                .map_async(MapMode::Read, |result| result.unwrap());
            r.device.poll(Maintain::Wait);
            let bytes = dest.slice(..).get_mapped_range();
            assert_eq!(
                &bytes[WAVE_OFFSET as usize..CLOTH_OFFSET as usize],
                bytemuck::bytes_of(&m.waveform)
            );
            if matches!(hops, 800 | 12 | 4) {
                let relief = match hops {
                    800 => cyclide::develop(m, 17),
                    12 => chladni::scatter(m, 7., 17),
                    _ => klein::colony(m, 17),
                };
                assert_eq!(
                    &bytes[RELIEF_OFFSET as usize..GAIT_OFFSET as usize],
                    bytemuck::cast_slice::<_, u8>(&relief)
                );
            }
            assert_eq!(&bytes[GAIT_OFFSET as usize..], GAIT);
            let levels = std::iter::once(&m.edge).chain(m.history.iter());
            let details = std::iter::once(&m.detail).chain(m.retained.iter());
            for (i, (level, detail)) in levels.zip(details).enumerate() {
                let row = &bytes[i * ROW_BYTES..(i + 1) * ROW_BYTES];
                assert_eq!(&row[..BANDS * 4], bytemuck::bytes_of(level));
                assert_eq!(&row[BANDS * 4..BANDS * 8], bytemuck::bytes_of(detail));
                assert_eq!(&row[BANDS * 8..], bytemuck::bytes_of(&m.pitch_track[i]));
            }
            drop(bytes);
            dest.unmap();
        }
    }

    #[test]
    fn spectrum_wraps_for_most_phrases_with_slow_returns_to_the_scene() {
        let mut m = Music::default();
        assert_eq!(wrap_cues(&m, 1.), [0.; 4]);
        m.rhythm.life = 1.;
        for speed in [0.48, 0.89, 1.45] {
            let mut previous = [0.; 4];
            let (mut closed, mut native, mut deep) = (0, 0, 0);
            const FRAMES: usize = 180 * 60;
            for frame in 0..FRAMES {
                m.rhythm.phrase = frame as f32 / 60.;
                m.rhythm.travel = speed * m.rhythm.phrase;
                let pose = wrap_cues(&m, 1.);
                if frame > 0 {
                    for (a, b) in pose.iter().zip(previous) {
                        assert!((a - b).abs() < 0.016);
                    }
                }
                closed += usize::from(pose[0] > 0.9);
                native += usize::from(pose[0] < 0.05);
                deep += usize::from(pose[0] > 0.9 && pose[1] > 0.8);
                previous = pose;
            }
            assert!(closed > FRAMES / 2 && native > FRAMES / 10);
            assert!(deep > FRAMES / 8);
        }
        assert_eq!(wrap_cues(&m, 0.), [0.; 4]);
        m.journey.next = 85;
        m.journey.mix = 1.;
        let arriving = wrap_cues(&m, 1.);
        m.journey.current = 85;
        m.journey.mix = 0.;
        assert_eq!(arriving, wrap_cues(&m, 1.));
    }

    #[test]
    fn spectrum_sheet_opens_and_returns_to_the_live_contour() {
        let mut m = Music::default();
        assert_eq!(sheet_cues(&m, 1.), [0.; 4]);
        m.rhythm.life = 1.;
        let mut previous = [0.; 4];
        let mut open = 0;
        let mut closed = 0;
        for frame in 0..1800 {
            m.rhythm.travel = frame as f32 / 75.;
            m.rhythm.phrase = frame as f32 / 60.;
            let pose = sheet_cues(&m, 1.);
            if frame > 90 {
                for (a, b) in pose.iter().zip(previous) {
                    assert!((a - b).abs() < 0.005);
                }
            }
            let amount = pose[0];
            open += usize::from(amount > 0.85);
            closed += usize::from(amount < 0.05);
            previous = pose;
        }
        assert!(open > 450 && closed > 360);
        let initial = sheet_cues(&m, 1.);
        m.journey.next = 14;
        m.journey.mix = 1.;
        let arriving = sheet_cues(&m, 1.);
        assert_eq!(initial[0], arriving[0]);
        assert_ne!(initial[1..], arriving[1..]);
        m.journey.current = m.journey.next;
        m.journey.mix = 0.;
        assert_eq!(sheet_cues(&m, 1.), arriving);
        assert_eq!(sheet_cues(&m, 0.), [0.; 4]);
        m.rhythm.life = 0.;
        assert_eq!(sheet_cues(&m, 1.), [0.; 4]);
    }

    #[test]
    fn dreamstate_follows_the_phrase_and_respects_reduced_motion() {
        let mut m = Music::default();
        assert_eq!(dream_cues(&m, 1.), [0.; 4]);
        m.rhythm.life = 1.;
        let soft = dream_cues(&m, 1.)[0];
        m.journey.poise[2] = 1.;
        let held = dream_cues(&m, 1.)[0];
        m.journey.climate[1] = 1.;
        m.journey.arousal = 1.;
        let loud = dream_cues(&m, 1.)[0];
        assert!(soft < held && held < loud && loud <= 1.);
        assert_eq!(dream_cues(&m, 0.), [0.; 4]);
        m.journey.movement.wheel[2] = 4.;
        assert!(dream_cues(&m, 1.)[0] > loud);
        m.rhythm.life = 0.;
        assert_eq!(dream_cues(&m, 1.), [0.; 4]);
    }

    #[test]
    fn dreamstate_is_continuous_at_clock_and_scene_boundaries() {
        let mut m = Music::default();
        m.rhythm.life = 1.;
        m.journey.current = 3;
        m.journey.next = 46;
        m.journey.mix = 1.;
        let arrived = dream_cues(&m, 1.);
        m.journey.current = 46;
        m.journey.next = 17;
        m.journey.mix = 0.;
        assert_eq!(arrived, dream_cues(&m, 1.));
        m.journey.movement.wheel[2] = 384.;
        for (a, b) in arrived.into_iter().zip(dream_cues(&m, 1.)) {
            assert!((a - b).abs() < 0.0001);
        }
    }

    #[test]
    fn dreamstate_reliefs_have_clear_edges_at_every_scale() {
        // Curled and reflected coordinates can extend beyond a tile. A single
        // opaque texel at the clamp boundary would stretch into a long streak.
        let mut bytes = &include_bytes!("sculptures/dreamstate.rgba")[..];
        for layer in 0..8 {
            for size in [256, 128, 64] {
                let (tile, rest) = bytes.split_at(size * size * 4);
                bytes = rest;
                let mut visible = false;
                for (i, pixel) in tile.chunks_exact(4).enumerate() {
                    let (x, y) = (i % size, i / size);
                    if x == 0 || y == 0 || x == size - 1 || y == size - 1 {
                        assert_eq!(pixel[3], 0, "layer {layer} at {size}, ({x}, {y})");
                    }
                    visible |= pixel[3] != 0;
                }
                assert!(visible, "empty layer {layer} at {size}");
            }
        }
        assert!(bytes.is_empty());
    }

    #[test]
    fn dreamstate_bounds_the_shading_work_at_high_resolutions() {
        assert_eq!(dream_size(480, 300), (480, 300));
        for (w, h) in [(3840, 2160), (1200, 1920), (5120, 1440), (7680, 4320)] {
            let (x, y) = dream_size(w, h);
            assert!(x * y <= 409_600);
            assert!((x as f32 * h as f32 / (y * w) as f32 - 1.).abs() < 0.005);
        }
    }

    #[test]
    fn pressure_follows_low_attacks_without_pulsing_on_sustained_notes() {
        use crate::analysis::{Analyzer, HOP};
        use std::f32::consts::TAU;

        for hz in [32., 55., 110., 880., 7900.] {
            let mut a = Analyzer::new(48000.);
            let mut peak = 0_f32;
            for n in 0..140 {
                let samples: [_; HOP] = std::array::from_fn(|i| {
                    let t = (n * HOP + i) as f32 / 48000.;
                    [0.2 * (TAU * hz * t).sin(); 2]
                });
                a.push(&samples, ((n + 1) * HOP) as f64 / 48000.);
                let force = bass_pressure(&a.music, 1., 1920, 1200)[1];
                if n < 12 {
                    peak = peak.max(force[3]);
                }
                if n >= 70 || hz > 200. {
                    assert_eq!(force, [0.; 4], "hz={hz} hop={n}");
                }
                assert_eq!(bass_pressure(&a.music, 0., 1920, 1200), [[0.; 4]; 3]);
            }
            if hz < 200. {
                assert!(peak > 0.5, "hz={hz} peak={peak}");
            }
        }
    }

    #[test]
    fn a_snare_neither_shakes_the_camera_nor_blocks_a_kick() {
        use crate::analysis::{Analyzer, HOP};
        use std::f32::consts::TAU;

        for rate in [44100., 48000., 96000., 192000.] {
            let offset = 158;
            for lag in [None, Some(0.), Some(0.058)] {
                let delay = lag.unwrap_or(0.);
                let mut a = Analyzer::new(rate);
                let mut peak = 0_f32;
                let mut snare = 0_f32;
                let mut early = 0_f32;
                for n in 0..(rate * (delay + 0.09) / HOP as f32) as usize {
                    let samples: [_; HOP] = std::array::from_fn(|i| {
                        let t = (n * HOP + i).saturating_sub(offset) as f32 / rate;
                        let shell = (TAU * (188. * t + 0.91 * (1. - (-37. * t).exp()))).sin();
                        let wire = 0.47 * (TAU * 1777. * t).sin()
                            + 0.43 * (TAU * 3379. * t).sin()
                            + 0.4 * (TAU * 5340. * t).sin()
                            + 0.35 * (TAU * 7733. * t).sin();
                        let hit = 0.21 * (-11. * t).exp() * (shell + wire * (-9. * t).exp());
                        let low = if lag.is_some() {
                            let t = (t - delay).max(0.);
                            let phase = 47. * t + 2.56 * (1. - (-48. * t).exp());
                            0.35 * (-12. * t).exp() * (TAU * phase).sin()
                        } else {
                            0.
                        };
                        // The low drum cancels in mono.
                        [hit + low, 0.4 * hit - low]
                    });
                    let end = (n + 1) * HOP;
                    a.push(&samples, end as f64 / rate as f64);
                    let push = bass_pressure(&a.music, 1., 1920, 1200)[1][3];
                    let time = (end - offset) as f32 / rate - delay;
                    if time < 0. || lag.is_none() {
                        assert!(push < 0.05, "{rate} {lag:?} {time} {push}");
                    } else {
                        peak = peak.max(push);
                        if time < 0.016 {
                            early = early.max(push);
                        }
                    }
                    snare = snare.max(a.music.rhythm.strikes[1]);
                }
                assert!(snare > 0.6, "{rate} {snare}");
                if lag.is_some() {
                    assert!(early > 0.05 && peak > 0.8, "{rate} {lag:?} {early} {peak}");
                }
            }
        }
    }

    #[test]
    fn double_kick_keeps_both_fronts_but_bounds_the_push() {
        let mut m = Music::default();
        m.journey.movement.marks[0] = [0.04, 0.15, 0.26, 8.];
        m.journey.movement.marks[1] = [1.; 4];
        let [radii, power, _] = bass_pressure(&m, 1., 1920, 1200);
        assert!(radii[0] < radii[1] && radii[1] < radii[2]);
        assert!(power[0] > power[1] && power[1] > power[2] && power[2] > 0.);
        assert!(power[3] > 0.99 && power[3] <= 1.);
        m.journey.movement.marks[1][0] = 0.35;
        assert!(bass_pressure(&m, 1., 1920, 1200)[1][0] < 0.5);
    }

    #[test]
    fn recoil_tracks_the_attack_side_and_settles_before_the_wave() {
        let mut m = Music::default();
        let movement = &mut m.journey.movement;
        movement.marks[0] = [0.022, 8., 8., 8.];
        movement.marks[1][0] = 0.3;
        assert_eq!(bass_pressure(&m, 1., 1920, 1200)[2], [0.; 4]);
        m.journey.movement.marks[1][0] = 1.;
        m.journey.movement.marks[0][0] = 0.016;
        let centred = bass_pressure(&m, 1., 1920, 1200);
        m.journey.movement.side[0][0] = -1.;
        let onset = bass_pressure(&m, 1., 1920, 1200);
        assert_eq!(onset[1], centred[1]);
        assert_eq!(onset[2][1], centred[2][1]);
        assert!(onset[2][1] > 0. && centred[2][0] > 0.);
        assert_eq!(onset[2][0], 0.);
        m.journey.movement.marks[0][0] = 0.022;
        let left = bass_pressure(&m, 1., 1920, 1200)[2];
        m.journey.movement.side[0][0] = 1.;
        let right = bass_pressure(&m, 1., 1920, 1200)[2];
        assert!(left[0] < 0. && right[0] > 0. && left[2] * right[2] < 0.);
        assert!(right[1] > 0.012);
        assert_eq!(bass_pressure(&m, 0., 1920, 1200)[2], [0.; 4]);
        m.journey.movement.marks[0][0] = 0.073;
        let return_stroke = bass_pressure(&m, 1., 1920, 1200)[2][1];
        assert!(return_stroke < 0. && -return_stroke < right[1]);
        m.journey.movement.marks[0][0] = 0.17;
        let [_, power, rest] = bass_pressure(&m, 1., 1920, 1200);
        assert!(power[0] > 0.);
        assert_eq!(rest, [0.; 4]);
    }

    #[test]
    fn a_rapid_bass_roll_stays_inside_the_frame_in_both_orientations() {
        let mut m = Music::default();
        m.rhythm.dynamics.drop = 1.;
        m.journey.movement.marks[1] = [1.; 4];
        m.journey.movement.side[0] = [1., -1., 1., -1.];
        for ms in 0..300 {
            m.journey.movement.marks[0] = std::array::from_fn(|i| (ms + 103 * i) as f32 * 0.001);
            for (w, h) in [(320, 1440), (3840, 1280), (1200, 1200)] {
                let [_, forces, [x, y, a, b]] = bass_pressure(&m, 1., w, h);
                // A conservative 30% of the frame between focus and any edge.
                let margin = forces[3] * 0.115 * 0.3;
                assert!(x.abs() + 0.5 * a.abs() <= margin);
                assert!(y.abs() + 0.5 * b.abs() <= margin);
                assert!((a * w as f32 * w as f32 + b * h as f32 * h as f32).abs() < 0.01);
            }
        }
    }

    #[test]
    fn embedded_program_and_scene_registry_are_consistent() {
        use wgpu::naga::valid::{Capabilities, ValidationFlags, Validator};
        let source = shader_source();
        let module = naga::front::wgsl::parse_str(&source)
            .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&source)));
        let info = Validator::new(ValidationFlags::all(), Capabilities::empty())
            .validate(&module)
            .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&source)));
        // A helper that samples the background grain is valid WGSL, but
        // cannot run in the sculpture pass, which only binds music and
        // pose. Follow transitive calls before creating a GPU device.
        let mut sculpture_inputs = std::collections::BTreeSet::new();
        for (index, entry) in module.entry_points.iter().enumerate() {
            if matches!(entry.name.as_str(), "sculpt" | "gilding") {
                let stage = info.get_entry_point(index);
                for (handle, global) in module.global_variables.iter() {
                    if let Some(binding) = &global.binding {
                        if !stage[handle].is_empty() {
                            sculpture_inputs.insert((binding.group, binding.binding));
                        }
                    }
                }
            }
        }
        assert_eq!(sculpture_inputs, [(0, 0), (0, 1)].into());
        let mut seen = [false; BACKDROPS];
        for i in 0..crate::choreography::WORLDS {
            let index = backdrop(i as f32) as usize;
            let name = BACKGROUNDS[index];
            seen[index] = true;
            assert!(
                module
                    .entry_points
                    .iter()
                    .any(|p| p.name == name && p.stage == naga::ShaderStage::Fragment),
                "no fragment entry for {name}"
            );
        }
        assert!(seen.into_iter().all(|active| active));
        assert_eq!(std::mem::size_of::<Scene>() % 16, 0);
    }

    #[test]
    fn each_stage_stands_alone_without_unrelated_paintings() {
        use wgpu::naga::valid::{Capabilities, ValidationFlags, Validator};
        let module = naga::front::wgsl::parse_str(&shader_source()).unwrap();
        let original = module.functions.len();
        let types = module.types.len();
        let entries = module.entry_points.len();
        let mut checked = 0;
        for (label, part) in shaders::link(module) {
            Validator::new(ValidationFlags::all(), Capabilities::all())
                .validate(&part)
                .unwrap_or_else(|error| panic!("{label} failed validation: {error:?}"));
            assert_eq!(part.entry_points.len(), 1);
            assert!(part.functions.len() < original);
            if label == "screen" {
                // The fullscreen triangle needs no palette, sculpture
                // or vertex layout from the individual performances.
                assert_eq!(part.functions.len(), 0);
                assert!(part.constants.is_empty());
                assert!(part.types.len() < types / 2);
            }
            if matches!(label.as_str(), "weave" | "orbits") {
                assert!(part.functions.len() > 40);
                // Sharing inputs must not pull both sets of scene shapes
                // back into a single shader.
                let calls = |name| {
                    part.functions
                        .iter()
                        .any(|(_, helper)| helper.name.as_deref() == Some(name))
                };
                assert_eq!(calls("tide"), label == "weave");
                assert_eq!(calls("orbit"), label == "orbits");
            }
            checked += 1;
        }
        assert_eq!(checked, entries);
    }

    #[test]
    fn portrait_framing_eases_into_the_next_silhouette() {
        let fit = |a, b, mix, (w, h)| frame_fit([a, b, mix, 0.44], w, h);
        let tall = (570, 980);
        assert!(fit(53., 53., 0., tall) < 0.63);
        assert!(fit(47., 47., 0., tall) < 0.72);
        assert!(fit(45., 45., 0., tall) < 0.74);
        assert!(fit(28., 28., 0., tall) < 0.84);
        assert_eq!(fit(3., 3., 0., tall), 1.);
        for a in 0..crate::choreography::WORLDS {
            for b in 0..crate::choreography::WORLDS {
                let (a, b) = (a as f32, b as f32);
                let start = fit(a, a, 0., tall);
                let end = fit(b, b, 0., tall);
                assert_eq!(fit(a, b, 0.0001, tall), start);
                assert_eq!(fit(a, b, 0.9999, tall), end);
                assert!((fit(a, b, 0.5, tall) - 0.5 * (start + end)).abs() < 1e-6);
                assert_eq!(fit(a, b, 0.46, (3420, 2146)), 1.);
                assert_eq!(fit(a, b, 0.53, (1920, 1080)), 1.);
            }
        }
    }

    #[test]
    fn feedback_starts_with_the_first_lit_frame_and_follows_a_fading_tunnel() {
        let mut music = Music::default();
        let style = Style::default();
        let quiet = SpectralTide::plan(&music, style);
        assert!(!quiet.effects);
        music.rhythm.life = 0.035;
        let playing = SpectralTide::plan(&music, style);
        assert!(playing.effects);
        assert_ne!(quiet, playing);
        music.rhythm.life = 0.034;
        assert_eq!(quiet, SpectralTide::plan(&music, style));
        music.journey.descent = crate::choreography::Descent::midpoint(1.);
        assert!(SpectralTide::plan(&music, style).effects);
        music.rhythm.life = 1.;
        let still = Style {
            motion: 0.,
            ..style
        };
        assert!(!SpectralTide::plan(&music, still).effects);
    }

    #[test]
    fn a_special_only_hides_the_painting_while_opaque() {
        let mut m = Music::default();
        m.rhythm.life = 1.;
        let style = Style::default();
        let regular = SpectralTide::plan(&m, style);
        let reduced = Style {
            motion: 0.,
            ..style
        };
        let still = SpectralTide::plan(&m, reduced);
        for kind in Special::ALL {
            m.journey.special = Some(crate::choreography::special::Cue {
                kind,
                amount: 0.,
                age: 0.,
                variation: 0,
            });
            m.journey.next = 12;
            assert_eq!(SpectralTide::plan(&m, style), regular);
            m.journey.special.as_mut().unwrap().amount = 0.5;
            let fading = SpectralTide::plan(&m, style);
            assert_eq!(fading.special, Some(kind));
            assert_eq!(fading.worlds, regular.worlds);
            assert!(fading.effects && !fading.covered);
            m.journey.special.as_mut().unwrap().amount = 1.;
            let full = SpectralTide::plan(&m, style);
            assert!(full.covered && !full.effects);
            assert_eq!(SpectralTide::plan(&m, reduced), still);
        }
    }

    #[test]
    fn a_solo_only_needs_the_sheet_for_inlaid_backgrounds() {
        let mut music = Music::default();
        let style = Style::default();
        for scene in 0..crate::choreography::WORLDS as u32 {
            music.journey.current = scene;
            music.journey.next = scene;
            music.journey.instrument.design = Design::Oscillon;
            music.journey.instrument.amount = 1.;
            let held = SpectralTide::plan(&music, style);
            let inlay = matches!(scene, 7..=12 | 14 | 40 | 47);
            assert_eq!(
                held.nodes(),
                if inlay { SEA_ROWS * (SEA_STEPS + 1) } else { 0 }
            );
            let (_, particles) = cloud_draw(active_form(&music, style));
            assert_eq!(held.extra_lights + LOCAL_LIGHTS, particles[1]);
            music.journey.instrument.amount = 1. - f32::EPSILON;
            let fading = SpectralTide::plan(&music, style);
            assert_eq!(fading.nodes(), NODES);
            assert_ne!(held, fading);
        }
    }

    #[test]
    fn any_two_worlds_share_a_stable_drawing_order() {
        let mut m = Music::default();
        let mut style = Style::default();
        for a in 0..crate::choreography::WORLDS as u32 {
            for b in 0..crate::choreography::WORLDS as u32 {
                m.journey.current = a;
                m.journey.next = b;
                style.motion = 1.;
                let plan = SpectralTide::plan(&m, style).worlds;
                assert!(plan[0] <= plan[1]);
                assert!(plan.contains(&(backdrop(a as f32) as u32)));
                assert!(plan.contains(&(backdrop(b as f32) as u32)));
                if (7..=12).contains(&a) && (7..=12).contains(&b) {
                    assert_eq!(plan, [7, 7]);
                }
                m.journey.current = b;
                m.journey.next = a;
                assert_eq!(SpectralTide::plan(&m, style).worlds, plan);
                style.motion = 0.;
                assert_eq!(SpectralTide::plan(&m, style).worlds, [0, 0]);
            }
        }
    }

    #[test]
    fn active_plumes_keep_their_strike_ids_and_draw_order() {
        for mask in 0..4096 {
            let mut marks = [[0.; 4]; 6];
            let mut expected = Vec::new();
            for i in 0..12 {
                let lane = 2 * (i / 4);
                if mask & (1 << i) != 0 {
                    marks[lane + 1][i % 4] = 1.;
                    expected.push(i as u32);
                } else if i % 2 == 0 {
                    marks[lane][i % 4] = PLUME_SPANS[i / 4] + 0.01;
                    marks[lane + 1][i % 4] = 1.;
                }
            }
            let (slots, args) = plume_draw(&marks, 1.);
            assert_eq!(args, [38, expected.len() as u32 * 64, 0, 0]);
            assert_eq!(plume_draw(&marks, 0.).1[1], 0);
            for (i, id) in expected.into_iter().enumerate() {
                assert_eq!((slots[i / 4] >> (8 * (i % 4))) & 255, id);
            }
        }
    }

    #[test]
    fn only_visible_worlds_summon_extra_lights() {
        assert_eq!(
            std::mem::offset_of!(Scene, particles) + 16,
            std::mem::size_of::<Scene>()
        );
        for a in 0..crate::choreography::WORLDS as u32 {
            for b in 0..crate::choreography::WORLDS as u32 {
                let (clouds, args) = cloud_draw([a as f32, b as f32, 0.47, 0.]);
                assert_eq!([clouds[0], clouds[2]], [a, b]);
                assert_eq!(args, [4, 4816 + clouds[1] + clouds[3], 0, 0]);
                if a == b {
                    assert_eq!(clouds[3], 0);
                }
                let mut count = 0;
                for (world, n) in [
                    (3, MEDUSA_LIGHTS),
                    (9, NACRE_LIGHTS),
                    (23, DISK_STARS),
                    (47, ASHES_LIGHTS),
                    (46, GROTTO_LIGHTS),
                    (45, MODE_LIGHTS),
                    (41, AXON_LIGHTS),
                    (40, SARI_LIGHTS),
                    (39, CORONA_LIGHTS),
                    (37, ARBOR_LIGHTS),
                    (32, FACET_LIGHTS),
                    (30, PLUME_LIGHTS),
                    (29, HELIX_LIGHTS),
                ] {
                    if a == world || b == world {
                        count += n;
                    }
                }
                assert_eq!(args[1], 4816 + count);
            }
        }
    }

    #[test]
    fn neighboring_layers_share_the_same_values_on_every_seam() {
        let tile = lattice();
        assert_eq!(tile.len(), 131072);
        let mut buckets = [0usize; 16];
        for y in 0..256 {
            for x in 0..256 {
                let i = 2 * (256 * y + x);
                let (u, v) = ((x + 37) & 255, (y + 17) & 255);
                assert_eq!(tile[i + 1], tile[2 * (256 * v + u)]);
                buckets[(tile[i] >> 4) as usize] += 1;
            }
        }
        assert!(buckets.iter().all(|&n| (3500..4700).contains(&n)));
    }

    #[test]
    fn stillness_and_reduced_motion_disable_large_folds() {
        let mut m = Music::default();
        for step in 0..120 {
            let still = activity(&m, step as f32, 1.);
            assert_eq!(still.balance[3], 0.);
            assert_eq!(still.path[2], 0.);
            assert_eq!(still.path[3], 0.);
            assert_eq!(still.passage[0], 0.);
        }
        m.meter.energy = 1.;
        m.history.fill([0.6; BANDS]);
        let reduced = activity(&m, 15., 0.);
        assert_eq!(reduced.path, [0.; 4]);
        assert_eq!(reduced.passage[0], 0.);
        assert_eq!(reduced.passage[3], 0.);
        assert!(reduced.balance[3] > 0.95 && reduced.drive > 0.8);
    }

    #[test]
    fn phrases_change_shape_without_clipping_the_drive() {
        let mut m = Music::default();
        m.meter.energy = 0.92;
        m.history.fill([0.42; BANDS]);
        let mut folds = vec![];
        for step in 0..3600 {
            let a = activity(&m, step as f32 / 60., 1.);
            assert!((0.85..=1.20).contains(&a.drive));
            assert!(a
                .path
                .iter()
                .chain(&a.passage)
                .all(|value| value.is_finite() && value.abs() <= 1.));
            folds.push(a.path[2]);
        }
        assert!(folds.iter().any(|&f| f > 0.98));
        assert!(folds.iter().any(|&f| f < 0.02));
        assert!(folds
            .windows(2)
            .all(|pair| (pair[1] - pair[0]).abs() < 0.008));
    }

    #[test]
    fn tonal_balance_controls_the_aperture_at_equal_levels() {
        let mut m = Music::default();
        m.meter.energy = 0.74;
        for row in m.history.iter_mut() {
            row[..38].fill(0.76);
        }
        let low = activity(&m, 14., 1.);
        for row in m.history.iter_mut() {
            row.fill(0.);
            row[96..].fill(0.76);
        }
        let high = activity(&m, 14., 1.);
        assert!(high.balance[0] > low.balance[0] + 0.5);
        assert!(high.timbre[2] > low.timbre[2] + 0.9);
        assert!(low.timbre[0] > high.timbre[0] + 0.9);
    }

    #[test]
    fn snapshots_reuse_storage_and_publish_the_latest_transient() {
        let mut src = Music::default();
        let mut dst = Music::default();
        let base = dst.history.as_ptr();
        src.meter.stamp = 12.34;
        src.meter.onset = 1.;
        src.spectrum[109] = 0.82;
        src.upper[4] = 0.65;
        src.history[239][30] = 0.7;
        src.next = 0;
        dst.update_from(&src);
        assert_eq!(dst.history.as_ptr(), base);
        assert_eq!(dst.meter.stamp, 12.34);
        assert_eq!(dst.spectrum[109], 0.82);
        assert_eq!(dst.upper[4], 0.65);
        assert_eq!(dst.history[239][30], 0.7);
        assert!(activity(&dst, 0., 1.).passage[2] > 0.);
    }
}
