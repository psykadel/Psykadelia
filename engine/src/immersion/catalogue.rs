//! Spatial motifs. The subject itself comes from the live artwork. Keep
//! family selection independent of tempo, shuffle order and frame count.
use crate::choreography::{special::Special, spectroscope::Design, WORLDS};
#[derive(Clone, Copy)]
#[repr(u8)]
pub(super) enum Form {
    Corolla,
    Eclipse,
    Spires,
    Braid,
    Swell,
    Raceway,
    Shrine,
    Embers,
    Strings,
    Veils,
    Facets,
    Wings,
}
use Form::*;

pub(super) const SCENES: [Form; WORLDS] = [
    Corolla, // Seraph
    Shrine,  // Enamel
    Eclipse, // Quasar
    Corolla, // Medusa
    Corolla, // Lotus
    Shrine,  // Oracle
    Spires,  // Marble
    Braid,   // Braid
    Corolla, // Swallowtail
    Shrine,  // Nautilus
    Corolla, // Magnolia
    Eclipse, // Skyward
    Wings,   // Passage
    Corolla, // Hummingbird
    Strings, // Canticle
    Wings,   // Atlas
    Embers,  // Mycelium
    Wings,   // Strix
    Eclipse, // Orrery
    Wings,   // Koi
    Eclipse, // Vesper
    Veils,   // Mercury
    Swell,   // Breaker
    Eclipse, // Andromeda
    Eclipse, // Luna
    Wings,   // Stillpoint
    Corolla, // Evergarden
    Raceway, // Neon
    Wings,   // Draco
    Braid,   // Helix
    Corolla, // Plume
    Wings,   // Diviner
    Strings, // Polyphony
    Veils,   // Mirage
    Shrine,  // Labyrinth
    Corolla, // Majestic
    Swell,   // Leviathan
    Corolla, // Arbor
    Spires,  // Citadel
    Eclipse, // Corona
    Braid,   // Arabesque
    Embers,  // Synapse
    Shrine,  // Opaline
    Braid,   // Manyfold
    Embers,  // Nightwatch
    Strings, // Resonance
    Spires,  // Grotto
    Embers,  // Firebird
    Embers,  // PaperFlight
    Raceway, // Switchyard
    Wings,   // SolarBarque
    Braid,   // Counterflow
    Corolla, // Wisteria
    Wings,   // Censer
    Swell,   // Tidepool
    Raceway, // Arcade
    Facets,  // Bismuth
    Swell,   // Manta
    Raceway, // Voltage
    Eclipse, // Cassini
    Raceway, // Beacon
    Facets,  // Ferrofluid
    Braid,   // Damask
    Braid,   // Slipstream
    Shrine,  // Reliquary
    Veils,   // PaintedDesert
    Veils,   // Borealis
    Wings,   // Rill
    Corolla, // Palmette
    Swell,   // Halocline
    Strings, // Fugue
    Strings, // Antiphon
    Eclipse, // Redshift
    Wings,   // Lantern
    Veils,   // Inkfall
    Strings, // Harmonograph
    Shrine,  // Chambers
    Facets,  // Sandglass
    Swell,   // Fathom
    Braid,   // Knotwork
    Wings,   // Scorpio
    Eclipse, // Sidereal
    Wings,   // Confluence
    Swell,   // Undertow
    Veils,   // Skyfall
    Shrine,  // Khepri
    Shrine,  // Stepwell
    Strings, // Octave
    Veils,   // Sumi
    Raceway, // Thunderhead
    Wings,   // Hart
    Swell,   // Cascade
    Facets,  // Paradox
    Shrine,  // Offering
    Embers,  // Murmuration
    Spires,  // Geode
    Eclipse, // Argus
    Veils,   // Hypnos
    Facets,  // Iridescence
    Spires,  // Caldera
    Veils,   // Zephyr
    Braid,   // Villarceau
    Wings,   // Minogame
    Embers,  // Foxfire
    Eclipse, // Aureole
    Braid,   // Attractor
    Shrine,  // Pagoda
    Shrine,  // Babel
    Corolla, // Odonata
    Veils,   // Sirocco
    Swell,   // Tempest
    Facets,  // Radiolaria
    Shrine,  // Tessera
    Embers,  // Hanabi
    Wings,   // Nocturne
    Raceway, // Faraday
    Spires,  // Glacier
    Wings,   // Chiroptera
    Wings,   // Pilgrim
    Strings, // Duet
    Corolla, // Dionaea
    Corolla, // Redwood
    Wings,   // Systole
    Strings, // Concerto
    Embers,  // Scintilla
    Corolla, // Samara
    Eclipse, // Lagrange
    Shrine,  // Lacquer
    Wings,   // Hippocampus
    Eclipse, // Parhelion
    Wings,   // Ascent
    Facets,  // Harlequin
    Shrine,  // Memento
    Wings,   // Actinia
    Braid,   // Ariadne
    Wings,   // Aerostat
    Braid,   // Filament
    Eclipse, // Ophanim
    Eclipse, // Prominence
    Spires,  // Cenote
    Corolla, // Rosette
    Swell,   // Oxbow
    Wings,   // Sarus
    Facets,  // Lenticular
    Corolla, // Pappus
    Embers,  // Noctiluca
    Shrine,  // Janus
    Swell,   // Monsoon
    Veils,   // Rime
    Wings,   // Parallax
    Swell,   // Blackwater
    Wings,   // Caravan
    Shrine,  // Millefiori
    Spires,  // Cordillera
    Corolla, // Vernation
    Raceway, // Tachyon
    Braid,   // Moirai
    Wings,   // Skybridge
    Wings,   // Siphonophore
    Raceway, // Limelight
    Shrine,  // Anubis
    Raceway, // Chromatogram
    Spires,  // Karst
    Wings,   // Counterphase
    Wings,   // Alkahest
    Swell,   // Shoal
    Wings,   // Myriapod
    Facets,  // Dichroic
    Wings,   // Windhorse
    Spires,  // Hypostyle
    Embers,  // Dewpoint
    Raceway, // Raster
    Veils,   // Salinas
    Swell,   // Thalassa
    Wings,   // Triskelion
    Wings,   // Bengal
    Wings,   // Wayfinder
    Wings,   // Azimuth
    Strings, // Sarabande
    Swell,   // Cataract
    Braid,   // Interlock
    Strings, // Psaltery
    Wings,   // Lamassu
    Shrine,  // Kintsugi
    Shrine,  // Votive
    Embers,  // Phosphene
    Corolla, // Orchid
    Eclipse, // Umbra
    Raceway, // Liftoff
    Wings,   // Odeon
    Strings, // Isochron
    Wings,   // Chameleon
    Veils,   // Ebru
    Raceway, // Interchange
    Spires,  // Basalt
    Wings,   // Kelir
    Strings, // Cantor
    Facets,  // Palimpsest
    Strings, // Cadenza
    Spires,  // Foundry
    Spires,  // Tenement
    Spires,  // Alpenglow
    Wings,   // Zoetrope
    Facets,  // Anamorph
    Spires,  // Belfry
    Braid,   // Jacquard
    Wings,   // Mantis
    Eclipse, // Theia
    Wings,   // Flotilla
    Corolla, // Helianthus
    Wings,   // Polder
    Wings,   // Afterturn
    Embers,  // Atta
    Facets,  // Alembic
    Swell,   // Pelagos
    Braid,   // Doublet
    Eclipse, // Accretion
    Facets,  // Interferometer
    Wings,   // Naja
    Spires,  // Lierne
    Wings,   // Ignition
    Facets,  // Talbot
    Shrine,  // Torii
    Facets,  // Kaleidocycle
    Wings,   // Tyrant
    Embers,  // Gerris
    Veils,   // Thermal
    Facets,  // Ouchi
    Wings,   // Chankillo
    Wings,   // Turbofan
    Veils,   // Sepia
    Raceway, // Karman
    Raceway, // Velodrome
    Wings,   // Anabasis
];

pub(super) fn scope(design: Design) -> Form {
    use Design::*;
    match design {
        Tide | Waterfall | Cymatics => Swell,
        Quicksilver | Quartz | Kresling => Facets,
        Oscillon | Vectorscope | Volta => Strings,
        Nacre | Aurelia | Pinwheel => Corolla,
        Pinion | Ruff | Eversion => Wings,
        Carillon | Skyline | Compression => Spires,
        Guilloche | Mobius | Cursive => Braid,
        Hyperspace | Cylinder => Raceway,
        Aeolian | Moire => Veils,
        Overtone | Lodestone | Gimbal => Eclipse,
        Fountain | Starlings => Embers,
        Tesseract => Shrine,
    }
}

pub(super) fn performance(kind: Special) -> Form {
    use Special::*;
    match kind {
        Ligature | Intaglio | Tether | Khipu | Dubplate | Conduit | Glissade => Strings,
        Ziggurat | Kiln | Regolith | Mortise | Arcology | Knossos => Spires,
        Syzygy | Echo | Equilibrium | Cyclide | Chronos | Meridian | Confocal => Eclipse,
        Cinnabar | Klecks | Glycerin | Ochre | Nightfall | Schlieren => Veils,
        Overdrive | Nightline | Pursuit | Collider | Terminus | Caracole | Kineograph => Raceway,
        Lamella | Dendrite | Pavo | Coronet | Frustule | Lale => Corolla,
        Perpetuum | Splice | Funambule | Whorl | Serpentine | Klein | Arachne => Braid,
        Cradle | Formant | Sounding | Spindrift | Isobar | Anura => Swell,
        Remanence | Feedback | Pascal | Silicon | Shigure | Chladni | Leonis => Embers,
        Simulcast | Enfilade | Augury | Maat | Oculus | Marquetry | Matryoshka | Faro => Shrine,
        Ricochet | Radiograph | Vitreous | Brewster | Dodecaplex | Tangram | Miura => Facets,
        Lupine | Sisyphus | Scalata | Repartee | Plecotus | Longwu => Wings,
    }
}
