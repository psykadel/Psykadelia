//! Only the submitted picture advances the feedback pair. The renderer can
//! discard its first command buffer if a musical cue arrives while encoding.
use super::{scene_offset, smooth, Design, Music, Style};

#[derive(Default)]
pub(super) struct Clock {
    last: Option<(f32, f64, Design, u8)>,
    pub trace_step: f32,
    pub write: usize,
    pub cues: [[f32; 4]; 3],
}

impl Clock {
    pub fn advance(&mut self, music: &Music, style: Style, phase: f32) {
        self.write ^= 1;
        self.trace_step = 0.;
        let r = music.rhythm;
        if !super::history_enabled(music, style.motion) || style.trails <= 0. {
            self.last = None;
            self.cues = [[0.; 4]; 3];
            return;
        }
        let meter = music.meter;
        let j = &music.journey;
        let cue = j.instrument.visible(style.motion, j.mix);
        let previous = self
            .last
            .replace((phase, meter.stamp, cue.design, cue.variation));
        // Both hosts advance the animation phase at this energy-dependent
        // speed. Recover display time even between consecutive audio hops.
        let dt = previous.and_then(|(time, stamp, _, _)| {
            let step = (phase - time) / (0.23 + 0.96 * meter.energy);
            ((0.0..=0.15).contains(&step) && (0.0..=0.2).contains(&(meter.stamp - stamp)))
                .then_some(step)
        });
        let Some(dt) = dt else {
            // Negative time seeds a new picture without exposing old light.
            self.cues = [[0.; 4]; 3];
            self.cues[0][0] = -1.;
            return;
        };
        if dt == 0. {
            self.cues[0][0] = 0.;
            return;
        }

        // The pen buffer also holds the other instruments. Continue
        // only from consecutive submissions of the same performance.
        if let Some((_, _, design, variation)) = previous {
            if cue.design == Design::Vectorscope
                && cue.design == design
                && cue.variation == variation
            {
                self.trace_step = dt;
            }
        }
        let [_, drive, change, recall] = j.climate;
        let voice = j.poise[2].max(music.voice.lead);
        let bend = scene_offset(music);
        // The current can change character within one long scene. Offset
        // the cycles so the same chorus can return in a different current.
        let tide = 0.39 * r.phrase + 0.67 * bend;
        let eddy = 0.22 * r.travel + 1.77 * bend;
        let petals = smooth(-0.21, 0.86, eddy.sin() + 0.27 * recall);
        let drift = (tide * 0.48 + bend).cos();
        let breath = smooth(-0.87, 0.51, tide.sin() + 0.34 * drive + 0.28 * change);
        let crossing = 4. * j.mix * (1. - j.mix);
        let mouth = j.descent.view(style.motion, r.life)[0];
        let alive = smooth(0.035, 0.67, r.life) * style.trails * (1. - mouth);
        let presence = alive
            * (0.97 * breath + 0.31 * drive + 0.61 * crossing + 0.26 * r.dynamics.swell).min(1.);
        // Long notes hold silk in the air. A kick sends the last note
        // outwards; held bass and approaching crossings draw it back in.
        let spread =
            0.73 + 1.22 * r.impact + 0.27 * drift - 0.69 * r.sub - 1.62 * crossing * crossing;
        let turn = 0.78 * eddy.cos() + 0.48 * bend + 0.42 * r.pan;
        let duration =
            (0.78 + 0.61 * voice + 0.28 * recall + 0.16 * drive) * style.trails.clamp(0.45, 1.);
        self.cues = [
            [dt, presence, (-dt / duration).exp(), (-dt * 6.2).exp()],
            [spread, turn, petals, voice],
            [r.impact, r.percussion[2], drift, crossing],
        ];
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn playing() -> (Music, Style) {
        let mut music = Music::default();
        music.rhythm.life = 1.;
        music.rhythm.phrase = 4.;
        music.meter.energy = 0.8;
        let style = Style::default();
        (music, style)
    }

    #[test]
    fn only_consecutive_vectorscope_frames_carry_the_pens() {
        let (mut m, style) = playing();
        let mut clock = Clock::default();
        m.journey.instrument.amount = 1.;
        let mut draw = |time: f32, design, variation| {
            m.journey.instrument.design = design;
            m.journey.instrument.variation = variation;
            clock.advance(&m, style, time);
            clock.trace_step
        };
        use Design::*;
        assert_eq!(draw(0., Vectorscope, 2), 0.);
        assert!(draw(0.016, Vectorscope, 2) > 0.);
        assert_eq!(draw(0.032, Quicksilver, 2), 0.);
        assert_eq!(draw(0.048, Vectorscope, 2), 0.);
        assert_eq!(draw(0.064, Vectorscope, 3), 0.);
        assert!(draw(0.080, Vectorscope, 3) > 0.);
        assert_eq!(draw(2., Vectorscope, 3), 0.);
        assert_eq!(draw(1., Vectorscope, 3), 0.);
    }

    #[test]
    fn the_same_second_of_music_has_the_same_decay_at_different_refresh_rates() {
        let (mut m, style) = playing();
        for hz in [30, 60, 120] {
            let mut clock = Clock::default();
            let mut fade = 1.;
            for tick in 0..=hz {
                m.meter.stamp = tick as f64 / hz as f64;
                clock.advance(
                    &m,
                    style,
                    m.meter.stamp as f32 * (0.23 + 0.96 * m.meter.energy),
                );
                if tick == 0 {
                    assert!(clock.cues[0][0] < 0.);
                } else {
                    assert!(clock.cues[0][1] > 0.9);
                    assert!(clock.cues[0][3] < clock.cues[0][2]);
                    fade *= clock.cues[0][2];
                }
            }
            assert!((fade - (-1.0_f32 / 0.78).exp()).abs() < 0.00001);
        }
    }

    #[test]
    fn a_pause_seek_or_reduced_motion_cannot_replay_a_stale_image() {
        let (mut m, mut style) = playing();
        let mut clock = Clock::default();
        for event in 0..4 {
            clock.advance(&m, style, 1.);
            clock.advance(&m, style, 1.02);
            assert!(clock.cues[0][1] > 0.);
            match event {
                0 => m.rhythm.life = 0.,
                1 => style.motion = 0.,
                2 => m.meter.stamp += 4.,
                _ => m.meter.stamp = 0.,
            }
            clock.advance(&m, style, 1.04);
            assert_eq!(clock.cues[0][1], 0.);
            m.rhythm.life = 1.;
            style.motion = 1.;
            clock.advance(&m, style, 2.);
            assert_eq!(clock.cues[0][1], 0.);
        }
    }

    #[test]
    fn kicks_move_old_light_and_long_notes_change_its_lifetime() {
        let (mut m, style) = playing();
        let mut clock = Clock::default();
        clock.advance(&m, style, 0.);
        clock.advance(&m, style, 0.016);
        let held = clock.cues;
        m.rhythm.impact = 1.;
        m.voice.lead = 1.;
        clock.advance(&m, style, 0.032);
        assert!(clock.cues[1][0] > held[1][0] + 1.);
        assert!(clock.cues[0][2] > held[0][2]);
        m.rhythm.impact = 0.;
        m.journey.mix = 0.5;
        clock.advance(&m, style, 0.048);
        assert!(clock.cues[1][0] < 0.);
        m.journey.descent = crate::choreography::Descent::midpoint(0.);
        clock.advance(&m, style, 0.064);
        assert_eq!(clock.cues[0][1], 0.);
    }
}
