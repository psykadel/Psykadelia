//! Stereo trails accumulate independently of the scene's exposure.
use super::{
    group, pipeline, render_pass, scene_offset, shaders, smooth, texture, Music, Style, SCOPE,
};
use wgpu::*;

// Move continuously between three sets of pens. The unwrapped phrase clock
// keeps running through scene changes and changes of audio sample rate.
pub(super) fn cues(m: &Music, style: Style) -> [f32; 4] {
    if style.motion < 0.5 {
        return [0.; 4];
    }
    let r = m.rhythm;
    let j = m.journey;
    let phase = 0.071 * r.phrase + 0.036 * r.travel + 0.19 * scene_offset(m);
    let mut weights = [0.; 4];
    let i = phase.rem_euclid(3.) as usize % 3;
    let next = smooth(0.33, 0.93, phase - phase.floor());
    weights[i] = 1. - next;
    weights[(i + 1) % 3] = next;
    let tide = (0.57 * r.phrase - 0.94 + 1.3 * scene_offset(m)).cos();
    let duet = smooth(
        -0.64,
        0.84,
        tide + 0.35 * j.climate[1] + 0.28 * j.climate[2],
    );
    let level = smooth(0.035, 0.68, r.life);
    let crossing = 4. * j.mix * (1. - j.mix);
    weights[3] = level
        * (0.15 + 0.85 * duet)
        * (1. - 0.48 * crossing)
        * (1. - j.descent.view(style.motion, r.life)[0]);
    weights
}

pub(super) struct Pipelines {
    drift: RenderPipeline,
    pens: RenderPipeline,
    inputs: BindGroup,
}

pub(super) struct Targets {
    pub light: [TextureView; 2],
    history: [BindGroup; 2],
}

impl Pipelines {
    pub fn new(d: &Device, stages: &shaders::Stages, scene: &Buffer, music: &Buffer) -> Self {
        let format = TextureFormat::Rgba16Float;
        let drift = pipeline(d, stages, "screen", "waveDrift", format, false, None);
        let pens = pipeline(d, stages, "wavePen", "waveInk", format, true, None);
        let inputs = group(
            d,
            &pens,
            &[
                (0, scene.as_entire_binding()),
                (1, music.as_entire_binding()),
            ],
        );
        Self {
            drift,
            pens,
            inputs,
        }
    }

    pub fn resize(&self, d: &Device, scene: &Buffer, sampler: &Sampler, w: u32, h: u32) -> Targets {
        let light = std::array::from_fn(|_| {
            texture(d, w, h, TextureFormat::Rgba16Float).create_view(&Default::default())
        });
        let history = std::array::from_fn(|i| {
            group(
                d,
                &self.drift,
                &[
                    (0, scene.as_entire_binding()),
                    (3, BindingResource::Sampler(sampler)),
                    (15, BindingResource::TextureView(&light[1 - i])),
                ],
            )
        });
        Targets { light, history }
    }

    pub fn encode(
        &self,
        encoder: &mut CommandEncoder,
        targets: &Targets,
        slot: usize,
        #[cfg(test)] counters: &Option<super::pass_times::Counters>,
    ) {
        let mut pass = render_pass(
            encoder,
            &targets.light[slot],
            "Wave echoes",
            #[cfg(test)]
            counters,
        );
        pass.set_pipeline(&self.drift);
        pass.set_bind_group(0, &targets.history[slot], &[]);
        pass.draw(0..3, 0..1);
        pass.set_pipeline(&self.pens);
        pass.set_bind_group(0, &self.inputs, &[]);
        // Three instruments, two channels, four nibs each.
        pass.draw(0..2 * SCOPE as u32, 0..24);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::choreography::Journey;

    #[test]
    fn hands_off_each_instrument_without_resetting_its_phase() {
        let mut m = Music::default();
        m.rhythm.life = 1.;
        let style = Style::default();
        let mut previous = cues(&m, style);
        let mut visited = [false; 3];
        for step in 1..=6000 {
            m.rhythm.phrase = step as f32 / 60.;
            m.rhythm.travel = 0.78 * m.rhythm.phrase;
            let blend = cues(&m, style);
            assert!((blend[..3].iter().sum::<f32>() - 1.).abs() < 1e-6);
            for (i, &weight) in blend.iter().enumerate() {
                assert!((0.0..=1.).contains(&weight));
                assert!((weight - previous[i]).abs() < 0.02);
                if i < 3 && weight == 1. {
                    visited[i] = true;
                }
            }
            previous = blend;
        }
        assert!(visited.into_iter().all(|v| v));
        m.journey.next = 125;
        m.journey.mix = 1.;
        let arrival = cues(&m, style);
        m.journey = Journey::opening(125);
        assert_eq!(arrival, cues(&m, style));
    }

    #[test]
    fn reduced_motion_and_silence_hide_the_trails() {
        let mut m = Music::default();
        m.rhythm.life = 1.;
        assert!(cues(&m, Style::default())[3] > 0.);
        let reduced = Style {
            motion: 0.,
            ..Style::default()
        };
        assert_eq!(cues(&m, reduced), [0.; 4]);
        m.rhythm.life = 0.;
        assert_eq!(cues(&m, Style::default())[3], 0.);
    }
}
