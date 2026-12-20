mod analysis;
mod choreography;
mod color;
mod harmony;
mod partials;
mod rhythm;
mod voice;
use analysis::{Analyzer, Music};
pub use analysis::{Meter, HOP};
use crossbeam_queue::ArrayQueue;
use std::sync::{
    atomic::{AtomicBool, AtomicU64, Ordering},
    Arc, Mutex,
};
use std::thread;
use std::time::{Duration, Instant};

struct Block {
    frames: [[f32; 2]; HOP],
    len: usize,
    rate: u32,
    end: f64,
}
// Optional host-provided, nonblocking notification. The producer signals
// after publishing a block. Only the analysis thread is allowed to wait.
struct Wake {
    context: *mut std::ffi::c_void,
    signal: extern "C" fn(*mut std::ffi::c_void),
    wait: extern "C" fn(*mut std::ffi::c_void, bool),
    release: extern "C" fn(*mut std::ffi::c_void),
}
// SAFETY: host promises thread-safe signal/wait, release after the worker exits.
unsafe impl Send for Wake {}
unsafe impl Sync for Wake {}
impl Drop for Wake {
    fn drop(&mut self) {
        (self.release)(self.context)
    }
}
struct Shared {
    wake: Option<Wake>,
    queue: ArrayQueue<Block>,
    quit: AtomicBool,
    dropped: AtomicU64,
    music: Mutex<Music>,
    accents: hue::AccentFeed,
}
pub struct Input {
    shared: Arc<Shared>,
    worker: Option<thread::JoinHandle<()>>,
}
impl Input {
    pub fn start() -> Arc<Self> {
        Arc::new(make_input(None))
    }

    pub fn push(&self, frames: &[[f32; 2]], rate: u32, end: f64) {
        let len = frames.len();
        if len == 0 || len > HOP || !(8000..=384000).contains(&rate) {
            return;
        }
        let mut block = Block {
            frames: [[0.; 2]; HOP],
            len,
            rate,
            end,
        };
        block.frames[..len].copy_from_slice(frames);
        if self.shared.queue.push(block).is_err() {
            self.shared.dropped.fetch_add(len as u64, Ordering::Relaxed);
        } else if let Some(w) = &self.shared.wake {
            (w.signal)(w.context);
        }
    }
}
impl Drop for Input {
    fn drop(&mut self) {
        self.shared.quit.store(true, Ordering::Release);
        if let Some(w) = &self.shared.wake {
            (w.signal)(w.context);
        }
        if let Some(t) = self.worker.take() {
            let _ = t.join();
        }
    }
}
fn analyze(shared: Arc<Shared>, opening: u32) {
    let mut rate = 48000;
    let mut analyzer = Analyzer::new(rate as f32);
    analyzer.music.journey = choreography::Journey::opening(opening);
    let mut last = Instant::now();
    let mut silence = 0.;
    let mut dirty = false;
    while !shared.quit.load(Ordering::Acquire) {
        let changed = if let Some(b) = shared.queue.pop() {
            if b.rate != rate {
                let frames = analyzer.music.meter.frames;
                let j = analyzer.music.journey;
                rate = b.rate;
                analyzer = Analyzer::new(rate as f32);
                analyzer.music.meter.frames = frames;
                // Rebuilding rate-dependent filters should not pick a new
                // picture. Carry the more visible side of a handoff.
                analyzer.music.journey =
                    choreography::Journey::opening(if j.mix < 0.5 { j.current } else { j.next });
            }
            silence = 0.;
            last = Instant::now();
            analyzer.push(&b.frames[..b.len], b.end)
        } else if silence < 6. && last.elapsed().as_secs_f32() > 0.08 + silence {
            // A stopped device may not deliver zero buffers. Let trails decay
            // without claiming synthetic zeros as a new capture timestamp.
            silence += HOP as f32 / rate as f32;
            let meter = analyzer.music.meter;
            analyzer.push(&[[0.; 2]; HOP], meter.stamp);
            analyzer.music.meter.frames = meter.frames;
            true
        } else {
            if let Some(w) = &shared.wake {
                (w.wait)(w.context, silence >= 6.);
            } else {
                thread::sleep(Duration::from_micros(900));
            }
            false
        };
        // A partial tail does not supersede a completed FFT in this burst.
        dirty |= changed;
        if dirty && shared.queue.is_empty() {
            dirty = false;
            analyzer.music.meter.dropped = shared.dropped.load(Ordering::Relaxed);
            shared.music.lock().unwrap().update_from(&analyzer.music);
        }
    }
}
#[no_mangle]
pub extern "C" fn tide_input() -> *mut Input {
    Box::into_raw(Box::new(make_input(None)))
}
#[no_mangle]
pub unsafe extern "C" fn tide_input_with_wake(
    context: *mut std::ffi::c_void,
    signal: extern "C" fn(*mut std::ffi::c_void),
    wait: extern "C" fn(*mut std::ffi::c_void, bool),
    release: extern "C" fn(*mut std::ffi::c_void),
) -> *mut Input {
    Box::into_raw(Box::new(make_input(Some(Wake {
        context,
        signal,
        wait,
        release,
    }))))
}
fn make_input(wake: Option<Wake>) -> Input {
    use std::hash::{BuildHasher, RandomState};
    use std::sync::OnceLock;

    // Vary the opening once per launch, before either audio thread starts.
    // Device reconnects in the same process do not roll another opening.
    static OPENING: OnceLock<u32> = OnceLock::new();
    let first = *OPENING
        .get_or_init(|| (RandomState::new().hash_one(0_u8) % choreography::WORLDS as u64) as u32);
    make_input_at(wake, first)
}
fn make_input_at(wake: Option<Wake>, first: u32) -> Input {
    let shared = Arc::new(Shared {
        wake,
        queue: ArrayQueue::new(32),
        quit: AtomicBool::new(false),
        dropped: AtomicU64::new(0),
        music: Mutex::new(Music {
            journey: choreography::Journey::opening(first),
            ..Music::default()
        }),
        accents: Default::default(),
    });
    let s = shared.clone();
    let worker = thread::Builder::new()
        .name("Spectral analysis".into())
        .spawn(move || analyze(s, first))
        .unwrap();
    Input {
        shared,
        worker: Some(worker),
    }
}
/// Safety: stop the device and all readers before freeing the handle.
#[no_mangle]
pub unsafe extern "C" fn tide_free(input: *mut Input) {
    drop(Box::from_raw(input))
}
#[no_mangle]
pub extern "C" fn tide_meter(input: &Input) -> Meter {
    input.shared.music.lock().unwrap().meter
}
/// Safety: interleaved LR, at most 256 frames, valid only for this call.
#[no_mangle]
pub unsafe extern "C" fn tide_push(
    input: &Input,
    data: *const [f32; 2],
    len: usize,
    rate: u32,
    end: f64,
) {
    if len == 0 || len > HOP || !(8000..=384000).contains(&rate) {
        return;
    }
    input.push(std::slice::from_raw_parts(data, len), rate, end);
}

pub mod fixture;
pub mod gpu;
pub mod hue;
pub mod renderer;

#[cfg(test)]
mod verification;
#[cfg(test)]
mod vocalise;
