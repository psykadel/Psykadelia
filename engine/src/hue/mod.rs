//! Optional local Hue Entertainment session, shared by both native hosts.
//! Only reconnect a previously selected area. Discovery and pairing UI stay manual.
mod bridge;
#[cfg(any(target_os = "macos", test))]
mod ffi;
mod lights;
#[cfg(test)]
pub(crate) use lights::preview;

use crate::{Input, Shared};
use bridge::{Area, Bridge, Client, Keys};
use lights::{Level, Room, Score, Settings, Spatial};
use serde::{Deserialize, Serialize};
use std::{
    ffi::{c_char, CString},
    sync::{mpsc, Arc},
    thread,
    time::Duration,
};
use tokio::{
    sync::{mpsc as channel, watch},
    task::JoinHandle,
    time::{self, Instant},
};
use webrtc_dtls::conn::DTLSConn;

// Publish only after the bridge write succeeds. Expire a stalled stream
// without making the render thread wait for I/O or the next packet.
#[derive(Default)]
pub(crate) struct AccentFeed(std::sync::Mutex<Option<(Instant, crate::gpu::RoomLight)>>);

impl AccentFeed {
    pub(crate) fn publish(&self, light: crate::gpu::RoomLight) {
        *self.0.lock().unwrap() = (light.color[3] > 0.).then(|| (Instant::now(), light));
    }

    pub(crate) fn latest(&self) -> crate::gpu::RoomLight {
        self.0
            .try_lock()
            .ok()
            .and_then(|slot| *slot)
            .filter(|(at, _)| at.elapsed() < Duration::from_millis(125))
            .map(|(_, light)| light)
            .unwrap_or_default()
    }
}

type Result<T> = std::result::Result<T, &'static str>;
const VAULT: &str = "Couldn’t access the secure credential store.";
const STOPPED: &str = "Hue sync ended. Choose an area to start again.";

#[derive(Clone)]
enum Action {
    Discover,
    Connect(Bridge),
    Pair(Bridge),
    Start(String),
    Off,
    Suspend,
    Lighting(Settings),
}

#[derive(Clone, Serialize)]
pub struct Row {
    pub text: String,
    pub checked: bool,
    #[serde(skip)]
    action: Option<Action>,
}
impl Row {
    fn new(text: impl Into<String>, checked: bool, action: Action) -> Self {
        Self {
            text: text.into(),
            checked,
            action: Some(action),
        }
    }
    fn divider() -> Self {
        Self {
            text: String::new(),
            checked: false,
            action: None,
        }
    }
}

#[derive(Default, Clone, Serialize)]
pub struct View {
    pub rows: Vec<Row>,
    pub active: bool,
    pub popup: bool,
    pub prompt: String,
    pub message: String,
}
impl View {
    fn message(text: &str) -> Self {
        Self {
            message: text.to_owned(),
            ..Self::default()
        }
    }
}

// The view is also the mapping from a native menu index to a concrete area ID.
// Private actions (addresses, area IDs) stay out of the menu snapshots.
pub struct Controller {
    tx: Option<channel::UnboundedSender<Action>>,
    rx: mpsc::Receiver<View>,
    thread: Option<thread::JoinHandle<()>>,
    pub view: View,
    pub busy: bool,
}

impl Controller {
    pub fn open(input: &Input) -> Self {
        Self::open_with(input, None, None, false)
    }

    pub fn resume(input: &Input) -> Self {
        Self::open_with(input, None, None, true)
    }

    fn open_with(
        input: &Input,
        initial: Option<Preferences>,
        save_prefs: Option<SavePreferences>,
        resume: bool,
    ) -> Self {
        let (tx, commands) = channel::unbounded_channel();
        let (events, rx) = mpsc::channel();
        let input = input.shared.clone();
        let thread = thread::Builder::new()
            .name("Hue Entertainment".into())
            .spawn(move || {
                if let Ok(rt) = tokio::runtime::Builder::new_current_thread()
                    .enable_all()
                    .build()
                {
                    let prefs =
                        match Preferences::restore(initial, save_prefs, || load("preferences")) {
                            Ok(prefs) => prefs,
                            Err(message) => {
                                let _ = events.send(if resume {
                                    View::default()
                                } else {
                                    View::message(message)
                                });
                                return;
                            }
                        };
                    let worker = Worker {
                        prefs,
                        save_prefs,
                        ..Default::default()
                    };
                    rt.block_on(worker.run(input, commands, events, resume));
                }
            })
            .ok();
        let mut controller = Self {
            tx: Some(tx),
            rx,
            thread,
            view: View::default(),
            busy: true,
        };
        if !resume {
            controller.send(Action::Discover);
        }
        controller
    }
    fn send(&mut self, action: Action) {
        self.busy = self.tx.as_ref().is_some_and(|tx| tx.send(action).is_ok());
    }
    pub fn choose(&mut self, index: usize) {
        if !self.busy {
            if let Some(action) = self.view.rows.get(index).and_then(|row| row.action.clone()) {
                self.send(action);
            }
        }
    }
    pub fn suspend(&mut self) {
        self.send(Action::Suspend)
    }
    pub fn poll(&mut self) -> bool {
        match self.rx.try_recv() {
            Ok(view) => {
                self.view = view;
                self.busy = false;
                true
            }
            Err(mpsc::TryRecvError::Disconnected) if self.busy => {
                self.busy = false;
                self.view = View::message("Hue is unavailable.");
                true
            }
            _ => false,
        }
    }
}
impl Drop for Controller {
    fn drop(&mut self) {
        // Disconnect before joining so the worker can release its own area.
        self.tx.take();
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

type SavePreferences = extern "C" fn(*const c_char);

// Keep this separate from Keys. On Mac only these settings go to UserDefaults.
#[derive(Clone, Default, Serialize, Deserialize)]
struct Preferences {
    bridge: String,
    // Legacy "area" was retained even after Off. Only a new, successful
    // selection should opt that area into automatic reconnection.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    resume_area: String,
    #[serde(flatten)]
    lighting: Settings,
}
impl Preferences {
    fn can_resume(&self) -> bool {
        self.bridge.len() == 16
            && self.bridge.bytes().all(|b| b.is_ascii_hexdigit())
            && bridge::valid_id(&self.resume_area)
    }

    fn saved_bridge(&self, bridges: Vec<Bridge>) -> Option<Bridge> {
        bridges.into_iter().find(|b| b.id == self.bridge)
    }

    fn restore(
        initial: Option<Self>,
        save_prefs: Option<SavePreferences>,
        legacy: impl FnOnce() -> Result<Option<Self>>,
    ) -> Result<Self> {
        if let Some(prefs) = initial {
            return Ok(prefs);
        }
        // Import once on Mac, including an empty store. Never replace a
        // denied or failed read with defaults that could remove the cap.
        let prefs = legacy()?.unwrap_or_default();
        if let Some(write) = save_prefs {
            prefs.write_defaults(write)?;
        }
        Ok(prefs)
    }

    fn write_defaults(&self, write: SavePreferences) -> Result<()> {
        let json = CString::new(serde_json::to_vec(self).map_err(|_| VAULT)?).map_err(|_| VAULT)?;
        write(json.as_ptr());
        Ok(())
    }

    async fn persist(&self, save_prefs: Option<SavePreferences>) -> Result<()> {
        if let Some(write) = save_prefs {
            return self.write_defaults(write);
        }
        // Windows credential storage can block. Keep the stream running.
        let prefs = self.clone();
        tokio::task::spawn_blocking(move || save("preferences", &prefs))
            .await
            .map_err(|_| VAULT)?
    }
}
fn load<T: serde::de::DeserializeOwned>(name: &str) -> Result<Option<T>> {
    let item =
        keyring::Entry::new("com.smallbatchstudios.Psykadelia.Hue", name).map_err(|_| VAULT)?;
    match item.get_password() {
        Ok(json) => serde_json::from_str(&json).map(Some).map_err(|_| VAULT),
        Err(keyring::Error::NoEntry) => Ok(None),
        Err(_) => Err(VAULT),
    }
}
fn save(name: &str, item: &impl Serialize) -> Result<()> {
    let json = serde_json::to_string(item).map_err(|_| VAULT)?;
    keyring::Entry::new("com.smallbatchstudios.Psykadelia.Hue", name)
        .and_then(|e| e.set_password(&json))
        .map_err(|_| VAULT)
}

struct Session {
    id: String,
    control: watch::Sender<Option<Settings>>,
    task: JoinHandle<Result<()>>,
}
impl Session {
    async fn run(
        input: Arc<Shared>,
        client: Arc<Client>,
        area: Area,
        dtls: DTLSConn,
        mut control: watch::Receiver<Option<Settings>>,
    ) -> Result<()> {
        // Leave an early Off command unread for the first select.
        let mut settings = control.borrow().unwrap_or_default();
        let mut room = Room::new(&area.id, &area.channels, settings.level);
        let mut clock = time::interval(Duration::from_millis(25));
        clock.set_missed_tick_behavior(time::MissedTickBehavior::Skip);
        let mut last = Instant::now();
        // Ownership reads must never hold up frame transmission.
        let monitor = async {
            loop {
                time::sleep(Duration::from_secs(2)).await;
                if !client.owns(&area.id).await? {
                    return Err(STOPPED);
                }
            }
        };
        tokio::pin!(monitor);
        let result = loop {
            tokio::select! {
                biased;
                change = control.changed() => {
                    if change.is_err() { break Ok(()) }
                    match *control.borrow_and_update() {
                        Some(next) => settings = next,
                        None => break Ok(()),
                    }
                }
                result = &mut monitor => break result,
                _ = clock.tick() => {
                    let at = Instant::now();
                    let frame = room.next(&Score::latest(&input), settings, (at-last).as_secs_f32());
                    last = at;
                    if dtls.write(frame, Some(Duration::from_millis(100))).await.is_err() {
                        break Err(STOPPED)
                    }
                    input.accents.publish(room.cue);
                    if room.finished() { break Ok(()) }
                }
            }
        };
        input.accents.publish(Default::default());
        // Verify ownership while this connection is still alive.
        client.stop_owned(&area.id).await;
        let _ = time::timeout(Duration::from_millis(300), dtls.close()).await;
        result
    }
}

#[derive(Default)]
struct Worker {
    prefs: Preferences,
    save_prefs: Option<SavePreferences>,
    client: Option<Arc<Client>>,
    areas: Vec<Area>,
    session: Option<Session>,
}

impl Worker {
    fn lighting(&self) -> Settings {
        self.prefs.lighting
    }

    fn set_lighting(&mut self, settings: Settings) {
        self.prefs.lighting = settings;
        if let Some(s) = &self.session {
            let _ = s.control.send(Some(settings));
        }
    }

    async fn stop(&mut self) {
        if let Some(s) = self.session.take() {
            let _ = s.control.send(None);
            let _ = s.task.await;
        }
    }

    fn menu(&self, popup: bool) -> View {
        let active = self.session.as_ref().map(|s| &s.id);
        let mut rows = vec![Row::new("Off", active.is_none(), Action::Off)];
        for area in &self.areas {
            rows.push(Row::new(
                &area.metadata.name,
                active == Some(&area.id),
                Action::Start(area.id.clone()),
            ));
        }
        rows[1..].sort_by_cached_key(|row| row.text.to_lowercase());
        rows.push(Row::divider());
        let settings = self.lighting();
        for level in [Level::Low, Level::Medium, Level::High] {
            rows.push(Row::new(
                format!("Intensity · {}", level.name()),
                level == settings.level,
                Action::Lighting(Settings { level, ..settings }),
            ));
        }
        rows.push(Row::divider());
        rows.push(Row::new(
            "Cap Brightness (25%)",
            settings.cap_brightness,
            Action::Lighting(Settings {
                cap_brightness: !settings.cap_brightness,
                ..settings
            }),
        ));
        rows.push(Row::divider());
        for (spatial, name) in [
            (Spatial::Off, "Off"),
            (Spatial::Low, "Low"),
            (Spatial::Medium, "Medium"),
            (Spatial::High, "High"),
            (Spatial::Always, "Always"),
        ] {
            rows.push(Row::new(
                format!("Spatial Accents {name}"),
                spatial == settings.spatial,
                Action::Lighting(Settings {
                    spatial,
                    ..settings
                }),
            ));
        }
        if active.is_none() {
            rows.push(Row::divider());
            rows.push(Row::new(
                "Refresh bridges and areas",
                false,
                Action::Discover,
            ));
        }
        View {
            active: active.is_some(),
            rows,
            popup,
            ..View::default()
        }
    }

    async fn connect(&mut self, bridge: Bridge, pair: bool) -> Result<View> {
        let previous = self.client.take();
        let keys = if pair {
            let keys = bridge.pair().await?;
            save(&bridge.id, &keys)?;
            keys
        } else if let Some(keys) = previous
            .and_then(Arc::into_inner)
            .and_then(|c| c.into_keys_for(&bridge))
        {
            keys
        } else if let Some(keys) = load::<Keys>(&bridge.id)? {
            keys
        } else {
            return Ok(pairing(bridge));
        };
        let client = match Client::connect(bridge.clone(), keys).await {
            Ok(client) => client,
            Err(bridge::AUTHORIZE) => return Ok(pairing(bridge)),
            Err(err) => return Err(err),
        };
        let mut areas = client.areas().await?;
        areas.retain(Area::usable);
        if areas.is_empty() {
            return Err("Create an Entertainment area in the Philips Hue app, then try again.");
        }
        if self.prefs.resume_area.is_empty() && self.prefs.bridge != bridge.id {
            self.prefs.bridge = bridge.id;
            self.prefs.persist(self.save_prefs).await?;
        }
        self.client = Some(Arc::new(client));
        self.areas = areas;
        Ok(self.menu(true))
    }

    async fn act(&mut self, input: &Arc<Shared>, action: Action) -> Result<View> {
        match action {
            Action::Lighting(settings) => {
                if settings != self.lighting() {
                    self.set_lighting(settings);
                    self.prefs.persist(self.save_prefs).await?;
                }
            }
            Action::Off | Action::Suspend => {
                self.stop().await;
                if matches!(action, Action::Off) && !self.prefs.resume_area.is_empty() {
                    self.prefs.resume_area.clear();
                    self.prefs.persist(self.save_prefs).await?;
                }
                if self.client.is_none() {
                    return Ok(View::default());
                }
            }
            Action::Discover => {
                let previous = self.client.take();
                self.areas.clear();
                let mut bridges = bridge::discover().await?;
                self.client = previous;
                if bridges.len() == 1 {
                    return self.connect(bridges.remove(0), false).await;
                }
                let rows = bridges
                    .into_iter()
                    .map(|b| {
                        let name = format!("{} · {}", b.name, &b.id[12..]);
                        Row::new(name, b.id == self.prefs.bridge, Action::Connect(b))
                    })
                    .collect();
                return Ok(View {
                    rows,
                    popup: true,
                    ..View::default()
                });
            }
            Action::Connect(b) => return self.connect(b, false).await,
            Action::Pair(b) => return self.connect(b, true).await,
            Action::Start(id) => {
                if self.session.as_ref().is_some_and(|s| s.id == id) {
                    return Ok(self.menu(false));
                }
                self.stop().await;
                let client = self.client.clone().ok_or(STOPPED)?;
                let area = client.start(&id).await?;
                let dtls = match client.stream().await {
                    Ok(conn) => conn,
                    Err(e) => {
                        client.stop_owned(&id).await;
                        return Err(e);
                    }
                };
                if !matches!(client.owns(&id).await, Ok(true)) {
                    let _ = time::timeout(Duration::from_millis(300), dtls.close()).await;
                    client.stop_owned(&id).await;
                    return Err(STOPPED);
                }
                let (control, rx) = watch::channel(Some(self.lighting()));
                let task =
                    tokio::spawn(Session::run(input.clone(), client.clone(), area, dtls, rx));
                self.session = Some(Session {
                    id: id.clone(),
                    control,
                    task,
                });
                self.remember_area(client.bridge_id(), id).await?;
            }
        }
        Ok(self.menu(false))
    }

    async fn remember_area(&mut self, bridge: &str, area: String) -> Result<()> {
        if self.prefs.bridge != bridge || self.prefs.resume_area != area {
            self.prefs.bridge = bridge.to_owned();
            self.prefs.resume_area = area;
            self.prefs.persist(self.save_prefs).await?;
        }
        Ok(())
    }

    fn resume_action(&self) -> Option<Action> {
        self.areas
            .iter()
            .find(|area| area.id == self.prefs.resume_area)
            .map(|area| Action::Start(area.id.clone()))
    }

    async fn prepare_resume(&mut self) -> Result<Action> {
        let bridge = self
            .prefs
            .saved_bridge(bridge::discover().await?)
            .ok_or(STOPPED)?;
        // Never present a pairing sheet, switch bridges, or substitute an
        // area with a similar name. The regular Start path checks ownership.
        self.connect(bridge, false).await?;
        self.resume_action().ok_or(STOPPED)
    }

    async fn run(
        mut self,
        input: Arc<Shared>,
        mut commands: channel::UnboundedReceiver<Action>,
        events: mpsc::Sender<View>,
        resume: bool,
    ) {
        if resume {
            if !self.prefs.can_resume() {
                let _ = events.send(View::default());
                return;
            }
            // Sleep or quit can cancel discovery. Once Start is sent we
            // must finish the ownership check and release the area normally.
            let target = tokio::select! {
                biased;
                _ = commands.recv() => Err(STOPPED),
                target = self.prepare_resume() => target,
            };
            if let Ok(action) = target {
                let _ = self.act(&input, action).await;
            }
            // Failure is quiet. Keep Off and Refresh available if the saved
            // bridge is offline, and retry only on a new launch or by hand.
            let _ = events.send(self.menu(false));
        }
        loop {
            let finished = async {
                match self.session.as_mut() {
                    Some(s) => (&mut s.task).await.unwrap_or(Err(STOPPED)),
                    None => std::future::pending().await,
                }
            };
            let response = tokio::select! {
                result = finished => {
                    self.session = None;
                    result.map(|_| self.menu(false))
                }
                next = commands.recv() => {
                    let Some(action) = next else { break };
                    if commands.is_closed() && !matches!(action, Action::Off | Action::Lighting(_)) { break }
                    self.act(&input, action).await
                }
            };
            let view = response.unwrap_or_else(|message| {
                let mut view = if self.client.is_some() {
                    self.menu(false)
                } else {
                    View::default()
                };
                view.message = message.into();
                view
            });
            if events.send(view).is_err() {
                break;
            }
        }
        self.stop().await;
    }
}

fn pairing(bridge: Bridge) -> View {
    View {
        prompt: "Press the round button on your Hue Bridge, then choose Connect to see your Entertainment areas.".into(),
        rows: vec![Row::new("Connect", false, Action::Pair(bridge))],
        ..View::default()
    }
}
