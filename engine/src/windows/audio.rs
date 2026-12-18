//! The audio thread owns one WASAPI stream. Output loopback is the default.
//! Only an explicit room selection opens the default capture endpoint.
use crate::pcm::Format;
use std::sync::{mpsc, Arc, OnceLock};
use std::thread;
use std::time::{Duration, Instant};
use tide::Input;
use windows::{
    core::Result,
    Win32::{
        Devices::FunctionDiscovery::PKEY_Device_FriendlyName,
        Foundation::*,
        Media::Audio::*,
        System::{Com::*, Performance::*, Threading::*},
    },
};

pub fn now() -> f64 {
    // GetBuffer supplies timestamps in this same monotonic time domain.
    static FREQ: OnceLock<f64> = OnceLock::new();
    unsafe {
        let hz = FREQ.get_or_init(|| {
            let mut f = 0;
            QueryPerformanceFrequency(&mut f).unwrap();
            f as f64
        });
        let mut ticks = 0;
        QueryPerformanceCounter(&mut ticks).unwrap();
        ticks as f64 / hz
    }
}

#[derive(Clone, PartialEq, Debug)]
pub struct Endpoint {
    pub id: String,
    pub name: String,
}

#[derive(Clone, PartialEq, Debug)]
pub enum State {
    Connecting,
    Missing,
    Running(String),
    Failed,
}

#[derive(Clone, PartialEq)]
pub struct Status {
    pub devices: Vec<Endpoint>,
    pub state: State,
}

#[derive(Clone, Default)]
pub struct Source {
    // The output choice survives a temporary switch to the room.
    pub pinned: Option<String>,
    pub system_enabled: bool,
    pub room: bool,
}

impl Source {
    pub fn enabled(&self) -> bool {
        self.room || self.system_enabled
    }

    fn flow(&self) -> EDataFlow {
        if self.room {
            eCapture
        } else {
            eRender
        }
    }

    fn flags(&self) -> u32 {
        let events = AUDCLNT_STREAMFLAGS_EVENTCALLBACK;
        if self.room {
            events
        } else {
            events | AUDCLNT_STREAMFLAGS_LOOPBACK
        }
    }

    fn selected(&self, outputs: &[Endpoint], default: Option<String>) -> Option<Endpoint> {
        if self.room {
            return Some(Endpoint {
                id: default?,
                name: "the microphone".into(),
            });
        }
        let id = self.pinned.as_ref().or(default.as_ref())?;
        outputs.iter().find(|d| &d.id == id).cloned()
    }
}

unsafe fn id(device: &IMMDevice) -> Result<String> {
    let raw = device.GetId()?;
    let text = raw.to_string().unwrap_or_default();
    CoTaskMemFree(Some(raw.0.cast()));
    Ok(text)
}

unsafe fn outputs(devices: &IMMDeviceEnumerator) -> Result<Vec<Endpoint>> {
    let list = devices.EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE)?;
    let mut result = Vec::new();
    for index in 0..list.GetCount()? {
        let Ok(item) = list.Item(index) else { continue };
        let Ok(id) = id(&item) else { continue };
        let name = item
            .OpenPropertyStore(STGM_READ)
            .and_then(|props| props.GetValue(&PKEY_Device_FriendlyName))
            .map(|v| v.to_string())
            .unwrap_or_default();
        result.push(Endpoint {
            id,
            name: if name.is_empty() {
                "Audio output".into()
            } else {
                name
            },
        });
    }
    result.sort_by(|a, b| a.name.cmp(&b.name));
    Ok(result)
}

unsafe fn default_endpoint(devices: &IMMDeviceEnumerator, flow: EDataFlow) -> Result<String> {
    // Some setups assign only the general-purpose role. Never fall back
    // to a communications endpoint or to an arbitrary first device.
    let device = devices
        .GetDefaultAudioEndpoint(flow, eMultimedia)
        .or_else(|_| devices.GetDefaultAudioEndpoint(flow, eConsole))?;
    id(&device)
}

struct Event(HANDLE);
impl Drop for Event {
    fn drop(&mut self) {
        unsafe {
            let _ = CloseHandle(self.0);
        }
    }
}

struct Stream {
    id: String,
    capture: IAudioCaptureClient,
    client: IAudioClient,
    event: Event,
    format: Format,
}
impl Drop for Stream {
    fn drop(&mut self) {
        unsafe {
            let _ = self.client.Stop();
        }
    }
}
impl Stream {
    unsafe fn prepare(
        devices: &IMMDeviceEnumerator,
        device: &Endpoint,
        source: &Source,
    ) -> Result<Self> {
        let endpoint = devices.GetDevice(&windows::core::HSTRING::from(&device.id))?;
        let event = Event(CreateEventW(None, false, false, None)?);
        let client: IAudioClient = endpoint.Activate(CLSCTX_ALL, None)?;
        let wave = client.GetMixFormat()?;
        let format = Format::read(wave);
        let init = client.Initialize(AUDCLNT_SHAREMODE_SHARED, source.flags(), 0, 0, wave, None);
        CoTaskMemFree(Some(wave.cast()));
        init?;
        let format = format.ok_or_else(|| windows::core::Error::from(E_INVALIDARG))?;
        client.SetEventHandle(event.0)?;
        let capture = client.GetService()?;
        Ok(Self {
            id: device.id.clone(),
            capture,
            client,
            event,
            format,
        })
    }

    unsafe fn start(
        devices: &IMMDeviceEnumerator,
        device: &Endpoint,
        source: &Source,
    ) -> Result<Self> {
        let stream = Self::prepare(devices, device, source)?;
        stream.client.Start()?;
        Ok(stream)
    }

    unsafe fn pump(&self, input: &Input) -> Result<()> {
        // Bound control latency even when paused output produces no events.
        match WaitForSingleObject(self.event.0, 50) {
            WAIT_OBJECT_0 => (),
            WAIT_TIMEOUT => {
                self.capture.GetNextPacketSize()?;
                return Ok(());
            }
            _ => return Err(windows::core::Error::from_win32()),
        }
        while self.capture.GetNextPacketSize()? > 0 {
            let (mut data, mut frames, mut flags, mut stamp) = (std::ptr::null_mut(), 0, 0, 0);
            self.capture
                .GetBuffer(&mut data, &mut frames, &mut flags, None, Some(&mut stamp))?;
            if frames == 0 {
                break;
            }
            let f = &self.format;
            let start = if flags & AUDCLNT_BUFFERFLAGS_TIMESTAMP_ERROR.0 as u32 != 0 || stamp == 0 {
                now() - frames as f64 / f.rate as f64
            } else {
                stamp as f64 * 1e-7
            };
            let bytes = if flags & AUDCLNT_BUFFERFLAGS_SILENT.0 as u32 != 0 || data.is_null() {
                None
            } else {
                Some(std::slice::from_raw_parts(data, frames as usize * f.stride))
            };
            f.packet(bytes, frames as usize, start, |block, end| {
                input.push(block, f.rate, end)
            });
            self.capture.ReleaseBuffer(frames)?;
        }
        Ok(())
    }
}

pub struct Session {
    quit: mpsc::Sender<()>,
    worker: Option<thread::JoinHandle<()>>,
    changes: mpsc::Receiver<Status>,
}
impl Drop for Session {
    fn drop(&mut self) {
        let _ = self.quit.send(());
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}
impl Session {
    pub fn listen(input: Arc<Input>, source: Source) -> Self {
        Self::spawn(move |stop, tx| unsafe {
            if CoInitializeEx(None, COINIT_MULTITHREADED).is_err() {
                let _ = tx.send(Status {
                    devices: vec![],
                    state: State::Failed,
                });
                return;
            }
            run(input, source, stop, tx);
            CoUninitialize();
        })
    }

    pub fn synthetic(input: Arc<Input>) -> Self {
        Self::spawn(move |stop, _tx| {
            let start = now();
            let mut cursor = 0;
            while stop.recv_timeout(Duration::from_millis(5)).is_err() {
                let end = (((now() - start) * 48000.) as u64 / 256) * 256;
                if end > cursor {
                    let count = (end - cursor).min(4096);
                    tide::fixture::tide_fixture(
                        &input,
                        end - count,
                        count as u32,
                        start + end as f64 / 48000.,
                    );
                    cursor = end;
                }
            }
        })
    }

    fn spawn(run: impl FnOnce(mpsc::Receiver<()>, mpsc::Sender<Status>) + Send + 'static) -> Self {
        let (quit, stop) = mpsc::channel();
        let (tx, changes) = mpsc::channel();
        let worker = thread::Builder::new()
            .name("Psykadelia.Audio".into())
            .spawn(move || run(stop, tx))
            .unwrap();
        Self {
            quit,
            changes,
            worker: Some(worker),
        }
    }
    pub fn latest(&self) -> Option<Status> {
        self.changes.try_iter().last()
    }
}

unsafe fn run(
    input: Arc<Input>,
    source: Source,
    stop: mpsc::Receiver<()>,
    tx: mpsc::Sender<Status>,
) {
    let mut stream: Option<Stream> = None;
    let mut previous = None;
    let mut refresh = Instant::now();
    while stop.try_recv().is_err() {
        if Instant::now() >= refresh {
            // Same periodic reconciliation as the Mac host. Invalidation also
            // triggers immediate recovery, including endpoint format changes.
            let scan = || -> Result<_> {
                let devices: IMMDeviceEnumerator =
                    CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL)?;
                let list = if source.room {
                    outputs(&devices).unwrap_or_default()
                } else {
                    outputs(&devices)?
                };
                let current = default_endpoint(&devices, source.flow()).ok();
                Ok((devices, list, current))
            };
            let status = if let Ok((devices, list, current)) = scan() {
                let selected = source.selected(&list, current);
                let choice = selected.as_ref();
                if stream.as_ref().map(|s| &s.id) != choice.map(|d| &d.id) {
                    stream = None;
                    if let Some(endpoint) = choice {
                        stream = Stream::start(&devices, endpoint, &source).ok();
                    }
                }
                let state = match (choice, stream.is_some()) {
                    (None, _) => State::Missing,
                    (Some(endpoint), true) => State::Running(endpoint.name.clone()),
                    _ => State::Failed,
                };
                Status {
                    devices: list,
                    state,
                }
            } else {
                stream = None;
                Status {
                    devices: vec![],
                    state: State::Failed,
                }
            };
            if previous.as_ref() != Some(&status) {
                if tx.send(status.clone()).is_err() {
                    break;
                }
                previous = Some(status);
            }
            refresh = Instant::now() + Duration::from_secs(1);
        }
        if let Some(active) = &stream {
            if active.pump(&input).is_err() {
                stream = None;
                refresh = Instant::now();
                if stop.recv_timeout(Duration::from_millis(100)).is_ok() {
                    break;
                }
            }
        } else if stop.recv_timeout(Duration::from_millis(200)).is_ok() {
            break;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn follow_or_pin_never_guesses() {
        let list = ["a", "b"].map(|s| Endpoint {
            id: s.into(),
            name: s.into(),
        });
        let mut source = Source::default();
        assert!(source.selected(&list, None).is_none());
        assert_eq!(
            source.selected(&list, Some("a".into())).as_ref(),
            Some(&list[0])
        );
        assert_eq!(
            source.selected(&list, Some("b".into())).as_ref(),
            Some(&list[1])
        );
        source.pinned = Some("b".into());
        assert_eq!(
            source.selected(&list, Some("a".into())).as_ref(),
            Some(&list[1])
        );
        assert!(source.selected(&list[..1], Some("a".into())).is_none());
    }
    #[test]
    fn microphone_selection_does_not_grant_output_consent() {
        let mut source = Source::default();
        assert!(!source.enabled());
        source.room = true;
        assert!(source.enabled());
        source.room = false;
        assert!(!source.enabled());
    }
    #[test]
    fn room_follows_default_input_then_returns_to_pinned_loopback() {
        let outputs = [Endpoint {
            id: "tv".into(),
            name: "TV".into(),
        }];
        let mut source = Source {
            pinned: Some("tv".into()),
            system_enabled: true,
            ..Default::default()
        };
        assert!(source.flow() == eRender);
        source.room = true;
        assert!(source.flow() == eCapture);
        assert_eq!(source.flags(), AUDCLNT_STREAMFLAGS_EVENTCALLBACK);
        for mic in ["input-a", "input-b"] {
            assert_eq!(source.selected(&outputs, Some(mic.into())).unwrap().id, mic);
        }
        source.room = false;
        assert!(source.enabled());
        assert!(source.flow() == eRender);
        assert_ne!(source.flags() & AUDCLNT_STREAMFLAGS_LOOPBACK, 0);
        assert_eq!(
            source.selected(&outputs, Some("other".into())).unwrap().id,
            "tv"
        );
    }
    #[test]
    #[ignore = "Opens the local default loopback client without starting capture"]
    fn prepare_loopback() {
        unsafe {
            CoInitializeEx(None, COINIT_MULTITHREADED).ok().unwrap();
            {
                let devices: IMMDeviceEnumerator =
                    CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL).unwrap();
                let list = outputs(&devices).unwrap();
                let current = default_endpoint(&devices, eRender).unwrap_or_else(|e| {
                    panic!(
                        "No default render endpoint ({} active outputs): {}",
                        list.len(),
                        e
                    )
                });
                let source = Source::default();
                let chosen = source.selected(&list, Some(current)).unwrap();
                let _stream = Stream::prepare(&devices, &chosen, &source).unwrap();
            }
            CoUninitialize();
        }
    }
}
