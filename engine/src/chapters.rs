//! Offline-only scene index for the stereo preview films.
use super::{Special, FPS, WORLDS};
use std::io::{self, Write};

const TITLES: [&str; WORLDS] = [
    "Seraph",
    "Enamel",
    "Quasar",
    "Medusa",
    "Lotus",
    "Oracle",
    "Marble",
    "Braid",
    "Swallowtail",
    "Nautilus",
    "Magnolia",
    "Skyward",
    "Passage",
    "Hummingbird",
    "Canticle",
    "Atlas",
    "Mycelium",
    "Strix",
    "Orrery",
    "Koi",
    "Vesper",
    "Mercury",
    "Breaker",
    "Andromeda",
    "Luna",
    "Stillpoint",
    "Evergarden",
    "Neon",
    "Draco",
    "Helix",
    "Plume",
    "Diviner",
    "Polyphony",
    "Mirage",
    "Labyrinth",
    "Majestic",
    "Leviathan",
    "Arbor",
    "Citadel",
    "Corona",
    "Arabesque",
    "Synapse",
    "Opaline",
    "Manyfold",
    "Nightwatch",
    "Resonance",
    "Grotto",
    "Firebird",
    "Paper Flight",
    "Switchyard",
    "Solar Barque",
    "Counterflow",
    "Wisteria",
    "Censer",
    "Tidepool",
    "Arcade",
    "Bismuth",
    "Manta",
    "Voltage",
    "Cassini",
    "Beacon",
    "Ferrofluid",
    "Damask",
    "Slipstream",
    "Reliquary",
    "Painted Desert",
    "Borealis",
    "Rill",
    "Palmette",
    "Halocline",
    "Fugue",
    "Antiphon",
    "Redshift",
    "Lantern",
    "Inkfall",
    "Harmonograph",
    "Chambers",
    "Sandglass",
    "Fathom",
    "Knotwork",
    "Scorpio",
    "Sidereal",
    "Confluence",
    "Undertow",
    "Skyfall",
    "Khepri",
    "Stepwell",
    "Octave",
    "Sumi",
    "Thunderhead",
    "Hart",
    "Cascade",
    "Paradox",
    "Offering",
    "Murmuration",
    "Geode",
    "Argus",
    "Hypnos",
    "Iridescence",
    "Caldera",
    "Zephyr",
    "Villarceau",
    "Minogame",
    "Foxfire",
    "Aureole",
    "Attractor",
    "Pagoda",
    "Babel",
    "Odonata",
    "Sirocco",
    "Tempest",
    "Radiolaria",
    "Tessera",
    "Hanabi",
    "Nocturne",
    "Faraday",
    "Glacier",
    "Chiroptera",
    "Pilgrim",
    "Duet",
    "Dionaea",
    "Redwood",
    "Systole",
    "Concerto",
    "Scintilla",
    "Samara",
    "Lagrange",
    "Lacquer",
    "Hippocampus",
    "Parhelion",
    "Ascent",
    "Harlequin",
    "Memento",
    "Actinia",
    "Ariadne",
    "Aerostat",
    "Filament",
    "Ophanim",
    "Prominence",
    "Cenote",
    "Rosette",
    "Oxbow",
    "Sarus",
    "Lenticular",
    "Pappus",
    "Noctiluca",
    "Janus",
    "Monsoon",
    "Rime",
    "Parallax",
    "Blackwater",
    "Caravan",
    "Millefiori",
    "Cordillera",
    "Vernation",
    "Tachyon",
    "Moirai",
    "Skybridge",
    "Siphonophore",
    "Limelight",
    "Anubis",
    "Chromatogram",
    "Karst",
    "Counterphase",
    "Alkahest",
    "Shoal",
    "Myriapod",
    "Dichroic",
    "Windhorse",
    "Hypostyle",
    "Dewpoint",
    "Raster",
    "Salinas",
    "Thalassa",
    "Triskelion",
    "Bengal",
    "Wayfinder",
    "Azimuth",
    "Sarabande",
    "Cataract",
    "Interlock",
    "Psaltery",
    "Lamassu",
    "Kintsugi",
    "Votive",
    "Phosphene",
    "Orchid",
    "Umbra",
    "Liftoff",
    "Odeon",
    "Isochron",
    "Chameleon",
    "Ebru",
    "Interchange",
    "Basalt",
    "Kelir",
    "Cantor",
    "Palimpsest",
    "Cadenza",
    "Foundry",
    "Tenement",
    "Alpenglow",
    "Zoetrope",
    "Anamorph",
    "Belfry",
    "Jacquard",
    "Mantis",
    "Theia",
    "Flotilla",
    "Helianthus",
    "Polder",
    "Afterturn",
    "Atta",
    "Alembic",
    "Pelagos",
    "Doublet",
    "Accretion",
    "Interferometer",
    "Naja",
    "Lierne",
    "Ignition",
    "Talbot",
    "Torii",
    "Kaleidocycle",
    "Tyrant",
    "Gerris",
    "Thermal",
    "Ouchi",
    "Chankillo",
    "Turbofan",
    "Sepia",
    "Karman",
    "Velodrome",
    "Anabasis",
];

#[derive(Clone, Copy, PartialEq, Eq)]
enum Title {
    World(usize),
    Special(Special),
}

impl std::fmt::Display for Title {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::World(id) => f.write_str(TITLES[*id]),
            Self::Special(kind) => write!(f, "Special — {kind:?}"),
        }
    }
}

#[derive(Default)]
pub(super) struct Chapters(Vec<(usize, Title)>);

impl Chapters {
    pub(super) fn observe(&mut self, frame: usize, id: usize, special: Option<Special>) {
        let title = special.map_or(Title::World(id), Title::Special);
        if self.0.last().map(|x| x.1) != Some(title) {
            self.0.push((frame, title));
        }
    }

    pub(super) fn write(&self, frames: usize, mut output: impl Write) -> io::Result<()> {
        writeln!(output, ";FFMETADATA1")?;
        for (i, &(start, title)) in self.0.iter().enumerate() {
            let end = self.0.get(i + 1).map_or(frames, |x| x.0);
            writeln!(
                output,
                "[CHAPTER]\nTIMEBASE=1/{FPS}\nSTART={start}\nEND={end}\ntitle={}",
                title
            )?;
        }
        Ok(())
    }
}

#[test]
fn every_world_has_a_distinct_chapter_title() {
    for (i, title) in TITLES.iter().enumerate() {
        assert!(!title.trim().is_empty());
        assert!(!TITLES[..i].contains(title), "duplicate chapter {title}");
    }
}

#[test]
fn each_special_has_its_own_name_in_the_index_and_studio() {
    let mut chapters = Chapters::default();
    for (i, kind) in Special::ALL.into_iter().enumerate() {
        chapters.observe(i, 0, Some(kind));
        let name = format!("{kind:?}");
        assert_eq!(chapters.0[i].1.to_string(), format!("Special — {name}"));
        assert!(!TITLES.contains(&name.as_str()), "duplicate scene {name}");
        for design in super::Design::ALTERNATES {
            assert_ne!(format!("{design:?}"), name);
        }
    }
}

#[test]
fn index_keeps_reprises_and_ends_at_the_last_sample() {
    let mut c = Chapters::default();
    for (i, id) in [47, 47, 47, 9, 9, 47].into_iter().enumerate() {
        c.observe(i, id, None);
    }
    let mut text = vec![];
    c.write(6, &mut text).unwrap();
    let file = String::from_utf8(text).unwrap();
    assert_eq!(file.matches("[CHAPTER]").count(), 3);
    for marker in [
        "START=0\nEND=3\ntitle=Firebird",
        "START=3\nEND=5\ntitle=Nautilus",
        "START=5\nEND=6\ntitle=Firebird",
    ] {
        assert!(file.contains(marker));
    }
}

#[test]
fn hidden_crossing_does_not_split_a_special() {
    let mut c = Chapters::default();
    c.observe(0, 0, None);
    c.observe(4, 0, Some(Special::Ligature));
    c.observe(7, 1, Some(Special::Ligature));
    c.observe(10, 1, None);
    let mut text = Vec::new();
    c.write(14, &mut text).unwrap();
    let file = String::from_utf8(text).unwrap();
    assert_eq!(file.matches("[CHAPTER]").count(), 3);
    assert!(file.contains("START=4\nEND=10\ntitle=Special — Ligature"));
}
