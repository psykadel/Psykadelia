//! Offline-only scene index for the stereo preview films.
use super::{FPS, WORLDS};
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
];

#[derive(Default)]
pub(super) struct Chapters(Vec<(usize, &'static str)>);

impl Chapters {
    pub(super) fn observe(&mut self, frame: usize, world: Option<usize>) {
        let title = world.map_or("Wave Solo", |id| TITLES[id]);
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
                "[CHAPTER]\nTIMEBASE=1/{FPS}\nSTART={start}\nEND={end}\ntitle={title}"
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
fn index_keeps_reprises_and_ends_at_the_last_sample() {
    let mut c = Chapters::default();
    for (i, id) in [47, 47, 47, 9, 9, 47].into_iter().enumerate() {
        c.observe(i, Some(id));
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
fn solo_has_one_chapter_without_hidden_world_titles() {
    let mut c = Chapters::default();
    for i in 0..6 {
        c.observe(i, None);
    }
    let mut text = vec![];
    c.write(6, &mut text).unwrap();
    let file = String::from_utf8(text).unwrap();
    assert_eq!(file.matches("[CHAPTER]").count(), 1);
    assert!(file.contains("START=0\nEND=6\ntitle=Wave Solo"));
}
