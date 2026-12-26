//! Optional Metal stage counters for the offline comparison harness.
//! Vertex work can overlap earlier passes on a tile-based GPU. Report
//! deltas between completions, then the span from wave feedback to last light.
//! Use fenced wall time without counters for end-to-end measurements.
use wgpu::*;

const PASSES: u32 = 8;
const BYTES: u64 = PASSES as u64 * 2 * 8;

pub struct Counters {
    query: QuerySet,
    resolved: Buffer,
    mapped: Buffer,
}
impl Counters {
    pub fn new(d: &Device) -> Option<Self> {
        if !d.features().contains(Features::TIMESTAMP_QUERY) {
            return None;
        }
        let buf = |usage| {
            d.create_buffer(&BufferDescriptor {
                label: Some("Pass timing"),
                size: BYTES,
                usage,
                mapped_at_creation: false,
            })
        };
        Some(Self {
            query: d.create_query_set(&QuerySetDescriptor {
                label: Some("Stage boundaries"),
                ty: QueryType::Timestamp,
                count: 2 * PASSES,
            }),
            resolved: buf(BufferUsages::QUERY_RESOLVE | BufferUsages::COPY_SRC),
            mapped: buf(BufferUsages::COPY_DST | BufferUsages::MAP_READ),
        })
    }

    pub fn weave(&self) -> ComputePassTimestampWrites<'_> {
        ComputePassTimestampWrites {
            query_set: &self.query,
            beginning_of_pass_write_index: Some(2),
            end_of_pass_write_index: Some(3),
        }
    }

    pub fn render(&self, label: &str) -> RenderPassTimestampWrites<'_> {
        let index = match label {
            "Wave echoes" => 0,
            "Dream" => 4,
            "Gather" => 6,
            "Diffuse" => 8,
            "Currents" => 10,
            "Dreamstate" => 12,
            "Spectral Tide" => 14,
            _ => unreachable!(),
        };
        RenderPassTimestampWrites {
            query_set: &self.query,
            beginning_of_pass_write_index: Some(index),
            end_of_pass_write_index: Some(index + 1),
        }
    }
    pub fn times(&self, d: &Device, q: &Queue) -> [f64; PASSES as usize + 1] {
        // Resolve only after the final fragment has completed. A resolve
        // in the original buffer can see the previous frame's timestamp.
        let mut encoder = d.create_command_encoder(&Default::default());
        encoder.resolve_query_set(&self.query, 0..2 * PASSES, &self.resolved, 0);
        encoder.copy_buffer_to_buffer(&self.resolved, 0, &self.mapped, 0, BYTES);
        q.submit([encoder.finish()]);
        let slice = self.mapped.slice(..);
        slice.map_async(MapMode::Read, |result| result.unwrap());
        d.poll(Maintain::Wait);
        let mut result = [0.; PASSES as usize + 1];
        {
            let range = slice.get_mapped_range();
            let data: &[u64] = bytemuck::cast_slice(&range);
            let scale = q.get_timestamp_period() as f64 / 1_000_000.;
            let mut end = data[0];
            for (n, pair) in data.chunks_exact(2).enumerate() {
                assert!(
                    pair[1] >= pair[0] && pair[1] >= end,
                    "invalid stage timestamps {data:?}"
                );
                result[n] = (pair[1] - end) as f64 * scale;
                end = pair[1];
            }
            result[PASSES as usize] = (end - data[0]) as f64 * scale;
        }
        self.mapped.unmap();
        result
    }
}
