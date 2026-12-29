//! The note history is a clock for Maat's balance. Advance the beam
//! and the two hanging trays at the analysis rate, even if the renderer
//! skips a frame. No state can leak from a previous visit.
use crate::analysis::{Music, BANDS, ROWS};

const DT: f32 = 1. / 60.;

#[derive(Default)]
struct Scale {
    bass: f32,
    treble: f32,
    beam: f32,
    speed: f32,
    swing: f32,
    sway: f32,
}

impl Scale {
    fn tick(&mut self, row: &[f32; BANDS]) {
        let rms =
            |keys: &[f32]| (keys.iter().map(|x| x * x).sum::<f32>() / keys.len() as f32).sqrt();
        let low = rms(&row[..47]);
        let high = rms(&row[73..]);
        // A bright accent can be much quieter than a held bass.
        // Judge each register against its own recent level, with
        // separate noise floors for the two ranges.
        self.bass += (low - self.bass) * 0.04;
        self.treble += (high - self.treble) * 0.04;
        let load = low / (0.04 + self.bass) - high / (0.008 + self.treble);
        let torque = 0.293 * (1.31 * load).tanh();
        let acceleration = 44. * (torque - self.beam) - 7.8 * self.speed;
        self.speed += acceleration * DT;
        self.beam += self.speed * DT;
        // A tray lags its support. Horizontal acceleration of the
        // support at x = arm * cos(beam) has opposite signs on the
        // two sides, so their pendulum angles are mirror images.
        let (y, x) = self.beam.sin_cos();
        let drive = 1.21 * (x * self.speed * self.speed + y * acceleration);
        self.sway += (drive - 39. * self.swing.sin() - 5.3 * self.sway) * DT;
        self.swing += self.sway * DT;
    }
    fn angles(&self) -> [f32; 4] {
        [
            self.beam,
            0.159 * (self.swing / 0.159).tanh(),
            self.speed,
            self.sway,
        ]
    }
}

pub(super) fn weigh(m: &Music) -> [f32; 4] {
    let mut rig = Scale::default();
    for i in 0..ROWS {
        rig.tick(&m.history[(m.next + i) % ROWS]);
    }
    // The next row is already audible. Ease into its displacement
    // while the live edge lights the stones without waiting.
    let a = rig.angles();
    rig.tick(&m.spectrum);
    let b = rig.angles();
    std::array::from_fn(|i| a[i] + m.fraction * (b[i] - a[i]))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_heart_and_the_feather_can_each_outweigh_the_other() {
        let mut m = Music::default();
        assert_eq!(weigh(&m), [0.; 4]);
        for row in &mut m.history {
            row[7..34].fill(0.81);
        }
        assert!(weigh(&m)[0] > 0.21);
        for row in &mut m.history {
            row.fill(0.);
            row[88..115].fill(0.81);
        }
        assert!(weigh(&m)[0] < -0.21);
    }

    #[test]
    fn a_quiet_treble_accent_can_move_the_beam_over_a_drone() {
        let mut m = Music::default();
        for row in &mut m.history {
            row[7..34].fill(0.83);
        }
        assert!(weigh(&m)[0] > 0.21);
        for row in &mut m.history[ROWS - 20..] {
            row[97..116].fill(0.17);
        }
        assert!(weigh(&m)[0] < -0.09);
    }

    #[test]
    fn a_suspended_tray_keeps_moving_across_the_write() {
        let mut m = Music::default();
        m.next = ROWS - 1;
        for (i, row) in m.history.iter_mut().enumerate() {
            row[12..29].fill(0.91 * ((i as f32) * 0.293).sin().max(0.));
        }
        m.spectrum[88..105].fill(0.79);
        m.fraction = 1.;
        let before = weigh(&m);
        assert!(before[1].abs() > 0.0001);
        m.history[m.next] = m.spectrum;
        m.fraction = 0.;
        m.next = 0;
        for (x, y) in before.into_iter().zip(weigh(&m)) {
            assert!((x - y).abs() < 0.0003, "{x} to {y}");
        }
    }
}
