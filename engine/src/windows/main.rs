#![windows_subsystem = "windows"]

mod audio;
mod controls;
mod immersion;
mod pcm;

use audio::{now, Session, Source, State, Status};
use controls::*;
use std::{mem::size_of, sync::Arc};
use tide::{gpu::Style, renderer::WindowRenderer, Input};
use windows::{
    core::{w, Result, HSTRING, PCWSTR},
    Win32::{
        Foundation::*,
        Graphics::{Dwm::*, Gdi::*},
        System::{LibraryLoader::GetModuleHandleW, Registry::*},
        UI::{HiDpi::*, Input::KeyboardAndMouse::*, WindowsAndMessaging::*},
    },
};

const SETTINGS: PCWSTR = w!("Software\\Small Batch Studios\\Psykadelia");
const CLASS: PCWSTR = w!("Psykadelia");
const ACTION: u32 = WM_APP + 1;
const SLEEP: u32 = WM_APP + 2;
const WAKE: u32 = WM_APP + 3;
const CANVAS: usize = 301;

unsafe fn preference(key: PCWSTR) -> Option<String> {
    let mut data = [0u16; 1024];
    let mut size = std::mem::size_of_val(&data) as u32;
    RegGetValueW(
        HKEY_CURRENT_USER,
        SETTINGS,
        key,
        RRF_RT_REG_SZ,
        None,
        Some(data.as_mut_ptr().cast()),
        Some(&mut size),
    )
    .ok()
    .ok()?;
    let value = String::from_utf16_lossy(&data[..(size as usize / 2).saturating_sub(1)]);
    (!value.is_empty()).then_some(value)
}

unsafe fn save(key: PCWSTR, value: &str) {
    let text: Vec<_> = value.encode_utf16().chain([0]).collect();
    let _ = RegSetKeyValueW(
        HKEY_CURRENT_USER,
        SETTINGS,
        key,
        REG_SZ.0,
        Some(text.as_ptr().cast()),
        (2 * text.len()) as u32,
    );
}

unsafe fn reduced_motion() -> bool {
    let mut enabled = BOOL(1);
    let _ = SystemParametersInfoW(
        SPI_GETCLIENTAREAANIMATION,
        0,
        Some((&mut enabled as *mut BOOL).cast()),
        Default::default(),
    );
    !enabled.as_bool()
}

// Store just the cursor flag on the top-level window. WM_SETCURSOR can arrive
// synchronously from any child, including while a panel is being hidden.
unsafe fn cursor_hidden(window: HWND) -> bool {
    GetWindowLongPtrW(window, GWLP_USERDATA) != 0
}

unsafe fn set_cursor_hidden(window: HWND, hidden: bool) {
    if cursor_hidden(window) == hidden {
        return;
    }
    SetWindowLongPtrW(window, GWLP_USERDATA, hidden as isize);
    // A stationary pointer won't generate another WM_SETCURSOR. Change it
    // immediately, but only if it is over this window or one of its children.
    let mut pos = POINT::default();
    if GetCursorPos(&mut pos).is_ok() && GetAncestor(WindowFromPoint(pos), GA_ROOT) == window {
        if hidden {
            SetCursor(None);
        } else if let Ok(arrow) = LoadCursorW(None, IDC_ARROW) {
            SetCursor(arrow);
        }
    }
}

// Post actions to the outer message loop, which owns all Rust state. Win32
// can enter this callback recursively while a menu or a resize is active.
unsafe extern "system" fn window_proc(h: HWND, m: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    match m {
        WM_CLOSE => PostQuitMessage(0),
        WM_SETCURSOR if l.0 as u16 == HTCLIENT as u16 && cursor_hidden(h) => {
            SetCursor(None);
            return LRESULT(1);
        }
        WM_ACTIVATE if w.0 as u16 == WA_INACTIVE as u16 => {
            set_cursor_hidden(h, false);
            return DefWindowProcW(h, m, w, l);
        }
        WM_COMMAND => {
            let _ = PostMessageW(h, ACTION, WPARAM(w.0 & 0xffff), LPARAM(0));
        }
        WM_GETMINMAXINFO => {
            let s = scale(h);
            (*(l.0 as *mut MINMAXINFO)).ptMinTrackSize = POINT {
                x: px(s, 590),
                y: px(s, 450),
            };
        }
        WM_DPICHANGED => {
            let r = *(l.0 as *const RECT);
            let _ = SetWindowPos(
                h,
                None,
                r.left,
                r.top,
                r.right - r.left,
                r.bottom - r.top,
                SWP_NOZORDER | SWP_NOACTIVATE,
            );
        }
        WM_POWERBROADCAST => {
            match w.0 as u32 {
                PBT_APMSUSPEND => {
                    let _ = PostMessageW(h, SLEEP, w, l);
                }
                PBT_APMRESUMEAUTOMATIC => {
                    let _ = PostMessageW(h, WAKE, w, l);
                }
                _ => (),
            }
            return LRESULT(1);
        }
        _ => return DefWindowProcW(h, m, w, l),
    }
    LRESULT(0)
}

unsafe fn create(synthetic: bool) -> Result<(HWND, HWND, Controls)> {
    let instance: HINSTANCE = GetModuleHandleW(None)?.into();
    RegisterClassW(&WNDCLASSW {
        lpfnWndProc: Some(window_proc),
        style: CS_DBLCLKS,
        hInstance: instance,
        hIcon: LoadIconW(instance, PCWSTR(1 as *const u16))?,
        hCursor: LoadCursorW(None, IDC_ARROW)?,
        lpszClassName: CLASS,
        ..Default::default()
    });
    let dpi = GetDpiForSystem() as f32 / 96.;
    let w = GetSystemMetrics(SM_CXSCREEN);
    let h = GetSystemMetrics(SM_CYSCREEN);
    let width = px(dpi, 1100).min(w * 9 / 10);
    let height = px(dpi, 700).min(h * 9 / 10);
    let window = CreateWindowExW(
        Default::default(),
        CLASS,
        CLASS,
        WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN,
        (w - width) / 2,
        (h - height) / 2,
        width,
        height,
        None,
        None,
        instance,
        None,
    )?;
    let _ = DwmSetWindowAttribute(
        window,
        DWMWA_USE_IMMERSIVE_DARK_MODE,
        (&1i32 as *const i32).cast(),
        4,
    );
    let controls = Controls::new(window, instance, synthetic)?;
    let canvas = CreateWindowExW(
        Default::default(),
        CLASS,
        None,
        WS_CHILD | WS_VISIBLE | WS_CLIPSIBLINGS,
        0,
        0,
        1,
        1,
        window,
        HMENU(CANVAS as *mut _),
        instance,
        None,
    )?;
    Ok((window, canvas, controls))
}

struct App {
    window: HWND,
    canvas: HWND,
    ui: Controls,
    vr: immersion::Mode,
    last_pointer: POINT,
    input: Arc<Input>,
    session: Option<Session>,
    hue: Option<tide::hue::Controller>,
    hue_restore_pending: bool,
    hue_notice_until: f64,
    status: Status,
    synthetic: bool,
    source: Source,
    suspended: bool,
    renderer: Option<WindowRenderer>,
    preparing: bool,
    placement: Option<WINDOWPLACEMENT>,
    layout: (i32, i32, u32),
    style: Style,
    time: f32,
    last: f64,
    last_sound: f64,
    reduced: bool,
    stats: Option<Stats>,
}

struct Stats {
    start: f64,
    frames: u32,
    age: f64,
    drops: u64,
}

fn flag(name: &str) -> bool {
    std::env::args_os().any(|arg| arg == name)
}

impl App {
    unsafe fn new(synthetic: bool) -> Result<Self> {
        let (window, canvas, ui) = create(synthetic)?;
        let mut last_pointer = POINT::default();
        let _ = GetCursorPos(&mut last_pointer);
        let enabled = synthetic
            || flag("--listen")
            || preference(w!("requestedCapture")).as_deref() == Some("1");
        let pinned = if synthetic {
            None
        } else {
            preference(w!("sourceUID"))
        };
        let input = Input::start();
        let vr = immersion::Mode::new(window, &input, synthetic)?;
        let mut app = Self {
            window,
            canvas,
            ui,
            last_pointer,
            input,
            vr,
            session: None,
            hue: None,
            hue_restore_pending: !synthetic,
            hue_notice_until: 0.,
            status: Status {
                devices: vec![],
                state: State::Connecting,
            },
            synthetic,
            source: Source {
                pinned,
                system_enabled: enabled,
                room: false,
            },
            suspended: false,
            renderer: None,
            preparing: true,
            placement: None,
            layout: (0, 0, 0),
            style: Style::default(),
            time: 0.,
            last: now(),
            last_sound: now(),
            reduced: reduced_motion(),
            stats: flag("--diagnostics").then(|| Stats {
                start: now(),
                frames: 0,
                age: 0.,
                drops: 0,
            }),
        };
        app.resize();
        if !enabled {
            let _ = EnableWindow(app.ui.hue, false);
        }
        app.ui.update(now(), enabled, app.reduced);
        Ok(app)
    }

    unsafe fn resize(&mut self) {
        let rect = client(self.window);
        let dims = (rect.right, rect.bottom, GetDpiForWindow(self.window));
        if dims != self.layout && dims.0 > 0 && dims.1 > 0 {
            self.layout = dims;
            self.vr.resize(dims.0, dims.1);
            let _ = SetWindowPos(
                self.canvas,
                HWND_BOTTOM,
                0,
                0,
                dims.0,
                dims.1,
                SWP_NOACTIVATE,
            );
            self.ui.layout(dims.0, dims.1, dims.2 as f32 / 96.);
        }
    }

    fn reconnect(&mut self) {
        self.session = None;
        self.last_sound = now();
        self.status.state = State::Connecting;
        if self.source.enabled() && !self.suspended {
            self.session = Some(if self.synthetic {
                Session::synthetic(self.input.clone())
            } else {
                Session::listen(self.input.clone(), self.source.clone())
            });
        }
    }

    unsafe fn graphics(&mut self) {
        self.renderer = None;
        self.renderer = std::panic::catch_unwind(|| WindowRenderer::open(self.canvas.0))
            .ok()
            .and_then(|r| r.ok());
        self.preparing = self.renderer.is_some();
    }

    unsafe fn fullscreen(&mut self) {
        let h = self.window;
        let flags = SWP_NOOWNERZORDER | SWP_NOZORDER | SWP_FRAMECHANGED;
        if let Some(old) = self.placement.take() {
            set_cursor_hidden(h, false);
            SetWindowLongPtrW(
                h,
                GWL_STYLE,
                GetWindowLongPtrW(h, GWL_STYLE) | WS_OVERLAPPEDWINDOW.0 as isize,
            );
            let _ = SetWindowPlacement(h, &old);
            let _ = SetWindowPos(h, None, 0, 0, 0, 0, flags | SWP_NOMOVE | SWP_NOSIZE);
            let _ = SetWindowTextW(self.ui.full, w!("Full Screen"));
        } else {
            let mut old = WINDOWPLACEMENT {
                length: size_of::<WINDOWPLACEMENT>() as u32,
                ..Default::default()
            };
            let mut screen = MONITORINFO {
                cbSize: size_of::<MONITORINFO>() as u32,
                ..Default::default()
            };
            if GetWindowPlacement(h, &mut old).is_err()
                || !GetMonitorInfoW(MonitorFromWindow(h, MONITOR_DEFAULTTONEAREST), &mut screen)
                    .as_bool()
            {
                return;
            }
            let r = screen.rcMonitor;
            self.placement = Some(old);
            SetWindowLongPtrW(
                h,
                GWL_STYLE,
                GetWindowLongPtrW(h, GWL_STYLE) & !(WS_OVERLAPPEDWINDOW.0 as isize),
            );
            let _ = SetWindowPos(
                h,
                None,
                r.left,
                r.top,
                r.right - r.left,
                r.bottom - r.top,
                flags,
            );
            let _ = SetWindowTextW(self.ui.full, w!("Exit Full Screen"));
        }
        let _ = SetFocus(h);
        self.resize();
    }

    unsafe fn source_menu(&mut self) {
        set_cursor_hidden(self.window, false);
        let Ok(popup) = CreatePopupMenu() else { return };
        let item = |id: usize, text: &str, checked: bool| {
            let check = if checked { MF_CHECKED } else { MF_UNCHECKED };
            let _ = AppendMenuW(popup, MF_STRING | check, id, &HSTRING::from(text));
        };
        let mut r = RECT::default();
        let _ = GetWindowRect(self.ui.source, &mut r);
        let room = self.source.room;
        if self.source.enabled() {
            item(
                1,
                "Follow Windows Output",
                !room && self.source.pinned.is_none(),
            );
        } else {
            item(2, "Enable System Audio", false);
        }
        item(3, "Listen to the Room", room);
        if self.source.enabled() {
            let _ = AppendMenuW(popup, MF_SEPARATOR, 0, None);
            for (i, output) in self.status.devices.iter().enumerate() {
                item(
                    10 + i,
                    &output.name.replace('&', "&&"),
                    !room && self.source.pinned.as_ref() == Some(&output.id),
                );
            }
            if let Some(id) = &self.source.pinned {
                if !room && !self.status.devices.iter().any(|d| &d.id == id) {
                    let _ = AppendMenuW(popup, MF_GRAYED | MF_CHECKED, 0, w!("Unavailable Output"));
                }
            }
            let _ = AppendMenuW(popup, MF_SEPARATOR, 0, None);
            item(
                2,
                if room {
                    "Retry Microphone"
                } else {
                    "Retry System Audio"
                },
                false,
            );
        }
        let choice = TrackPopupMenu(
            popup,
            TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_BOTTOMALIGN,
            r.left,
            r.top - 8,
            0,
            self.window,
            None,
        )
        .0 as usize;
        let _ = DestroyMenu(popup);
        match choice {
            3 => {
                self.source.room = !self.source.room;
                self.apply_source();
            }
            2 => self.enable_audio(),
            1 | 10.. => {
                self.source.room = false;
                self.source.pinned = if choice == 1 {
                    None
                } else {
                    Some(self.status.devices[choice - 10].id.clone())
                };
                save(w!("sourceUID"), self.source.pinned.as_deref().unwrap_or(""));
                self.enable_audio();
            }
            _ => (),
        }
        let _ = SetFocus(self.window);
    }

    unsafe fn hue_menu(&mut self) {
        let Some(hue) = &mut self.hue else { return };
        if hue.busy {
            return;
        }
        let view = &hue.view;
        if !view.prompt.is_empty() {
            self.ui.show_pairing(true);
            return;
        }
        let choice = {
            let Ok(popup) = CreatePopupMenu() else { return };
            for (index, row) in view.rows.iter().enumerate() {
                if row.text.is_empty() {
                    let _ = AppendMenuW(popup, MF_SEPARATOR, 0, None);
                } else {
                    let check = if row.checked {
                        MF_CHECKED
                    } else {
                        MF_UNCHECKED
                    };
                    let _ = AppendMenuW(
                        popup,
                        MF_STRING | check,
                        index + 1,
                        &HSTRING::from(row.text.replace('&', "&&")),
                    );
                }
            }
            let mut r = RECT::default();
            let _ = GetWindowRect(self.ui.hue, &mut r);
            let id = TrackPopupMenu(
                popup,
                TPM_RETURNCMD | TPM_BOTTOMALIGN,
                r.left,
                r.top - 8,
                0,
                self.window,
                None,
            )
            .0;
            let _ = DestroyMenu(popup);
            (id as usize).checked_sub(1)
        };
        if let Some(i) = choice {
            hue.choose(i);
            self.ui.hue_state(hue.view.active, hue.busy);
        }
        self.ui.last_use = now();
        let _ = SetFocus(self.window);
    }

    unsafe fn poll_hue(&mut self) {
        let Some(hue) = &mut self.hue else { return };
        if !hue.poll() {
            return;
        }
        let view = &hue.view;
        self.ui.show_pairing(false);
        self.ui.hue_state(view.active, false);
        if GetForegroundWindow() != self.window {
            return;
        }
        if !view.message.is_empty() {
            self.hue_notice_until = now() + 6.;
        } else if view.popup || !view.prompt.is_empty() {
            self.show_controls_for_navigation();
            self.hue_menu();
        }
    }

    unsafe fn enable_audio(&mut self) {
        if !self.source.room {
            self.source.system_enabled = true;
            save(w!("requestedCapture"), "1");
        }
        self.apply_source();
    }

    unsafe fn apply_source(&mut self) {
        self.ui.last_use = now();
        let _ = EnableWindow(self.ui.hue, self.source.enabled());
        self.ui.room_mode(self.source.room);
        self.reconnect();
        if !self.source.enabled() {
            self.hue = None;
            self.ui.show_pairing(false);
            self.ui.hue_state(false, false);
        }
    }

    unsafe fn action(&mut self, id: usize) {
        match id {
            ENABLE if !self.source.enabled() => {
                self.enable_audio();
            }
            RETRY if self.renderer.is_none() => self.graphics(),
            RETRY => self.reconnect(),
            FULL => self.fullscreen(),
            IMMERSION if self.ui.detected => {
                self.vr
                    .menu(self.window, self.ui.immersion, self.source.enabled())
            }
            CONNECT | CANCEL if self.ui.pairing_open => {
                self.ui.show_pairing(false);
                if id == CONNECT {
                    if let Some(hue) = &mut self.hue {
                        hue.choose(0);
                        self.ui.hue_state(false, hue.busy);
                    }
                }
            }
            HUE if self.source.enabled() && !self.synthetic => {
                self.hue_restore_pending = false;
                self.hue_notice_until = 0.;
                if self
                    .hue
                    .as_ref()
                    .is_none_or(|h| !h.busy && h.view.rows.is_empty())
                {
                    self.hue = Some(tide::hue::Controller::open(&self.input));
                    self.ui.hue_state(false, true);
                } else {
                    self.hue_menu();
                    if self.ui.pairing_open {
                        return;
                    }
                }
            }
            SOURCE if !self.synthetic => self.source_menu(),
            _ => (),
        }
        let _ = SetFocus(self.window);
    }

    unsafe fn update_controls(&mut self, at: f64, active: bool) {
        if self.hue.as_ref().is_some_and(|h| h.busy) {
            self.ui.last_use = at;
        }
        self.ui.update(at, self.source.enabled(), self.reduced);
        set_cursor_hidden(
            self.window,
            active && self.placement.is_some() && self.ui.bar_hidden(),
        );
    }

    unsafe fn frame(&mut self, at: f64) {
        self.resize();
        let (w, h, _) = self.layout;
        if let Some(status) = self.session.as_ref().and_then(Session::latest) {
            self.status = status;
            if self.hue_restore_pending && matches!(self.status.state, State::Running(_)) {
                self.hue_restore_pending = false;
                self.hue = Some(tide::hue::Controller::resume(&self.input));
            }
        }
        let meter = tide::tide_meter(&self.input);
        if meter.left.max(meter.right) > 0.0001 {
            self.last_sound = at;
        }
        self.update_controls(at, GetForegroundWindow() == self.window);
        self.style.motion = if self.reduced { 0. } else { 1. };
        if self.vr.active() || self.vr.was_active {
            self.time = self.vr.phase();
        } else {
            self.time += ((at - self.last).min(0.1) as f32)
                * (0.23 + 0.96 * meter.energy)
                * self.style.motion;
            self.vr.set_phase(self.time);
        }
        self.last = at;
        let in_vr = self.vr.active();
        if let Some(stats) = &mut self.stats {
            if in_vr != self.vr.was_active {
                self.vr.diagnostics();
                *stats = Stats {
                    start: at,
                    frames: 0,
                    age: 0.,
                    drops: meter.dropped,
                };
                self.ui.report(if in_vr {
                    "VR started"
                } else {
                    "Desktop resumed"
                });
            } else if in_vr && at - stats.start >= 2. {
                let (submissions, percent) = self.vr.diagnostics();
                let rate = f64::from(submissions) / (at - stats.start);
                let drops = meter.dropped - stats.drops;
                self.ui.report(&format!(
                    "VR   ·   {rate:.1} pairs/s   ·   {percent}% scale   ·   {drops} dropped"
                ));
                stats.start = at;
                stats.drops = meter.dropped;
            }
        }
        self.vr.was_active = in_vr;
        if let Some(renderer) = self
            .renderer
            .as_mut()
            .filter(|_| !self.vr.was_active && !IsIconic(self.window).as_bool())
        {
            let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                renderer.draw(&self.input, w as u32, h as u32, self.time, self.style)
            }));
            match result {
                Ok(Ok(Some(stamp))) => {
                    if let Some(stats) = &mut self.stats {
                        if self.preparing {
                            stats.start = at;
                        }
                        stats.frames += 1;
                        if stamp > 0. {
                            stats.age += 1000. * (now() - stamp).max(0.);
                        }
                        if at - stats.start >= 2. {
                            let fps = stats.frames as f64 / (at - stats.start);
                            let age = stats.age / stats.frames as f64;
                            let drops = meter.dropped - stats.drops;
                            self.ui.report(&format!("{fps:.1} fps    ·    {age:.1} ms audio age    ·    {drops} dropped"));
                            println!(
                                "fps={fps:.2} age_ms={age:.2} drops={drops} frames={}",
                                meter.frames
                            );
                            *stats = Stats {
                                start: at,
                                frames: 0,
                                age: 0.,
                                drops: meter.dropped,
                            };
                        }
                    }
                    self.preparing = false;
                }
                Ok(Ok(None)) => overture(self.canvas, at, meter, self.reduced),
                _ => {
                    self.renderer = None;
                    self.preparing = false;
                }
            }
        }
        if at < self.vr.failure_until {
            self.ui.notice(
                "VR unavailable. Check the active OpenXR runtime and headset.",
                false,
            );
        } else if self.vr.starting() {
            self.ui.notice("Preparing VR…    Esc to cancel", false);
        } else if self.renderer.is_none() && !self.vr.was_active {
            self.ui
                .notice("Graphics unavailable. Check the display driver.", true);
        } else if at < self.hue_notice_until {
            if let Some(hue) = &self.hue {
                self.ui.notice(&hue.view.message, false);
            }
        } else if !self.source.enabled() {
            self.ui.notice("", false);
        } else if self.vr.mirror_unavailable() {
            self.ui
                .notice("Display mirror unavailable. VR is still running.", false);
        } else if self.preparing && !self.vr.was_active {
            self.ui.notice("Preparing visuals…", false);
        } else if self.synthetic {
            self.ui
                .notice("Synthetic audio  ·  Playback disabled", false);
        } else {
            match &self.status.state {
                State::Missing if self.source.room => self.ui.notice(
                    "Choose a default microphone in Windows Sound settings.",
                    true,
                ),
                State::Failed if self.source.room => self.ui.notice(
                    "Check microphone access for desktop apps in Settings.",
                    true,
                ),
                State::Connecting if self.source.room => {
                    self.ui.notice("Connecting to the microphone…", false)
                }
                State::Missing => self
                    .ui
                    .notice("Output disconnected. Choose another in System Audio.", true),
                State::Failed => self
                    .ui
                    .notice("Couldn’t open system audio. Check the output.", true),
                State::Connecting => self.ui.notice("Connecting to system audio…", false),
                State::Running(name) if at - self.last_sound > 2. => self
                    .ui
                    .notice(&format!("Waiting for audio on {name}"), false),
                State::Running(_) => self.ui.notice("", false),
            }
        }
    }

    unsafe fn show_controls_for_navigation(&mut self) {
        let at = now();
        self.ui.last_use = at;
        self.update_controls(at, GetForegroundWindow() == self.window);
    }

    unsafe fn dispatch(&mut self, msg: &MSG) {
        match msg.message {
            ACTION => {
                self.action(msg.wParam.0);
                return;
            }
            SLEEP | WAKE => {
                self.suspended = msg.message == SLEEP;
                if self.suspended {
                    self.vr.leave();
                    if let Some(hue) = &mut self.hue {
                        hue.suspend();
                    }
                }
                self.reconnect();
                return;
            }
            // Fading a layered child can generate WM_MOUSEMOVE without motion.
            // MSG.pt stays in screen coordinates even when the target changes.
            WM_MOUSEMOVE if msg.pt == self.last_pointer => (),
            WM_MOUSEMOVE | WM_LBUTTONDOWN | WM_LBUTTONDBLCLK | WM_RBUTTONDOWN | WM_MBUTTONDOWN
            | WM_XBUTTONDOWN | WM_MOUSEWHEEL | WM_MOUSEHWHEEL => {
                self.last_pointer = msg.pt;
                self.ui.last_use = now();
                set_cursor_hidden(self.window, false);
            }
            _ => (),
        }
        if msg.hwnd == self.canvas {
            match msg.message {
                WM_LBUTTONDBLCLK => {
                    self.fullscreen();
                    return;
                }
                WM_LBUTTONDOWN => {
                    let _ = SetFocus(self.window);
                }
                _ => (),
            }
        }
        if msg.message == WM_KEYDOWN {
            let key = VIRTUAL_KEY(msg.wParam.0 as u16);
            let ctrl = GetKeyState(VK_CONTROL.0 as i32) < 0;
            match key {
                VK_ESCAPE if self.vr.active() || self.vr.starting() => {
                    self.vr.leave();
                    return;
                }
                VK_R if ctrl && self.vr.active() => {
                    self.vr.recenter();
                    return;
                }
                VK_ESCAPE if self.ui.pairing_open => {
                    self.action(CANCEL);
                    return;
                }
                VK_ESCAPE if self.placement.is_some() => {
                    self.fullscreen();
                    return;
                }
                VK_F11 => {
                    self.fullscreen();
                    return;
                }
                VK_RETURN if GetFocus() != self.window => {
                    SendMessageW(GetFocus(), BM_CLICK, WPARAM(0), LPARAM(0));
                    return;
                }
                VK_K if ctrl && !self.synthetic => {
                    self.show_controls_for_navigation();
                    let _ = SetFocus(self.ui.source);
                    return;
                }
                VK_TAB => {
                    self.show_controls_for_navigation();
                    if IsDialogMessageW(self.window, msg).as_bool() {
                        return;
                    }
                }
                _ => (),
            }
        }
        let _ = TranslateMessage(msg);
        DispatchMessageW(msg);
    }

    unsafe fn apply_startup_mode(&mut self, mut args: impl Iterator<Item = std::ffi::OsString>) {
        if args.any(|arg| arg == "-fullscreen" || arg == "--fullscreen") {
            self.fullscreen();
        }
    }

    unsafe fn run(&mut self) {
        let _ = ShowWindow(self.window, SW_SHOW);
        self.apply_startup_mode(std::env::args_os().skip(1));
        if !self.source.enabled() {
            let _ = SetFocus(self.ui.enable);
        }
        // Finish painting the controls before graphics initialization can block.
        let _ = RedrawWindow(
            self.window,
            None,
            None,
            RDW_INVALIDATE | RDW_ALLCHILDREN | RDW_UPDATENOW,
        );
        self.reconnect();
        self.graphics();
        let mut next = now();
        let mut refresh = next;
        let mut msg = MSG::default();
        loop {
            for _ in 0..128 {
                if !PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                    break;
                }
                if msg.message == WM_QUIT {
                    return;
                }
                self.dispatch(&msg);
            }
            let at = now();
            if at >= refresh {
                self.reduced = reduced_motion();
                refresh = at + 1.;
            }
            if at >= next {
                self.vr.poll(
                    &mut self.ui,
                    self.layout,
                    at,
                    self.source.enabled() && !self.suspended,
                    self.reduced,
                );
                let idle = self.suspended
                    || (IsIconic(self.window).as_bool()
                        && !self.vr.active()
                        && !self.vr.starting()
                        && !self.vr.was_active);
                if !idle {
                    self.poll_hue();
                    self.frame(now());
                }
                let interval = if idle {
                    0.2
                } else if self.preparing || self.renderer.is_none() {
                    1. / 30.
                } else {
                    1. / 60.
                };
                next = (next + interval).max(at);
            }
            let delay = ((next - now()) * 1000.).ceil().max(0.) as u32;
            if delay > 0 {
                MsgWaitForMultipleObjectsEx(None, delay, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
            }
        }
    }
}

impl Drop for App {
    fn drop(&mut self) {
        unsafe { set_cursor_hidden(self.window, false) };
        self.vr.shutdown();
        self.hue = None;
        self.session = None;
        self.renderer = None;
        unsafe {
            let _ = DestroyWindow(self.window);
        }
    }
}

fn main() {
    unsafe {
        match App::new(flag("--synthetic")) {
            Ok(mut app) => app.run(),
            Err(_) => {
                MessageBoxW(
                    None,
                    w!("Couldn’t create the visualizer window."),
                    CLASS,
                    MB_ICONERROR,
                );
            }
        }
    }
}

#[test]
fn toolbar_stays_hidden_under_a_stationary_pointer() {
    unsafe {
        let mut app = App::new(true).unwrap();
        let bar = GetParent(app.ui.full).unwrap();
        let shown = || GetWindowLongPtrW(bar, GWL_STYLE) as u32 & WS_VISIBLE.0 != 0;
        let mut movement = MSG {
            hwnd: app.ui.full,
            message: WM_MOUSEMOVE,
            pt: POINT { x: 480, y: 310 },
            ..Default::default()
        };
        app.dispatch(&movement);
        app.ui.last_use -= 4.;
        app.ui.update(now(), true, false);
        assert!(!shown());

        // Hiding the button exposes the canvas at the same screen position.
        movement.hwnd = app.canvas;
        movement.lParam = LPARAM(0x0010_0020);
        app.dispatch(&movement);
        app.ui.update(now(), true, false);
        assert!(!shown(), "the fade triggered its own reveal");

        app.dispatch(&MSG {
            hwnd: app.window,
            message: WM_KEYDOWN,
            wParam: WPARAM(VK_SHIFT.0 as usize),
            ..Default::default()
        });
        app.ui.update(now(), true, false);
        assert!(!shown());

        movement.pt.x += 1;
        app.dispatch(&movement);
        app.ui.update(now(), true, false);
        assert!(shown());
        app.ui.last_use -= 4.;
        app.ui.update(now(), true, true);
        assert!(!shown());
        for message in [WM_LBUTTONDOWN, WM_MOUSEWHEEL] {
            app.dispatch(&MSG {
                message,
                ..movement
            });
            app.ui.update(now(), true, true);
            assert!(shown());
            app.ui.last_use -= 4.;
            app.ui.update(now(), true, true);
            assert!(!shown());
        }
        app.dispatch(&MSG {
            hwnd: app.window,
            message: WM_KEYDOWN,
            wParam: WPARAM(VK_TAB.0 as usize),
            ..Default::default()
        });
        assert!(shown());
    }
}

#[test]
fn fullscreen_cursor_follows_the_toolbar() {
    unsafe {
        let mut app = App::new(true).unwrap();
        app.reduced = false;
        let start = app.ui.last_use;
        app.ui.last_use -= 4.;
        app.update_controls(start, true);
        assert!(app.ui.bar_hidden());
        assert!(!cursor_hidden(app.window), "windowed mode");

        app.fullscreen();
        app.ui.last_use = start;
        app.update_controls(start + 2.8, true);
        assert!(!cursor_hidden(app.window), "still fading");
        app.update_controls(start + 3.1, true);
        assert!(cursor_hidden(app.window));
        let mut movement = MSG {
            hwnd: app.canvas,
            message: WM_MOUSEMOVE,
            pt: app.last_pointer,
            ..Default::default()
        };
        app.dispatch(&movement);
        assert!(cursor_hidden(app.window), "stationary pointer");
        movement.pt.y += 1;
        app.dispatch(&movement);
        assert!(!cursor_hidden(app.window), "real movement");
        app.update_controls(now(), true);
        assert!(!app.ui.bar_hidden());

        app.reduced = true;
        let idle = app.ui.last_use + 2.8;
        app.update_controls(idle, false);
        assert!(!cursor_hidden(app.window), "another app is active");
        app.update_controls(idle, true);
        assert!(cursor_hidden(app.window));
        app.dispatch(&MSG {
            message: WM_KEYDOWN,
            wParam: WPARAM(VK_ESCAPE.0 as usize),
            ..Default::default()
        });
        assert!(!cursor_hidden(app.window), "leaving fullscreen");
    }
}

#[test]
fn first_panel_paint_includes_buttons() {
    unsafe {
        let mut app = App::new(true).unwrap();
        check_panels(&mut app.ui);
    }
}

#[cfg(test)]
unsafe fn check_panels(ui: &mut Controls) {
    check_panel(
        GetParent(ui.source).unwrap(),
        &[ui.hue, ui.source, ui.full],
        "bar",
    );
    assert_eq!(
        GetWindowLongPtrW(ui.immersion, GWL_STYLE) as u32 & WS_VISIBLE.0,
        0
    );
    ui.detected = true;
    ui.layout(1100, 700, scale(ui.source));
    check_panel(
        GetParent(ui.source).unwrap(),
        &[ui.hue, ui.source, ui.full, ui.immersion],
        "bar-vr",
    );
    ui.detected = false;
    ui.layout(1100, 700, scale(ui.source));
    ui.hue_state(true, false);
    ui.room_mode(true);
    assert_eq!(title(ui.source), "Microphone");
    let _ = SetWindowTextW(ui.full, w!("Exit Full Screen"));
    check_panel(
        GetParent(ui.source).unwrap(),
        &[ui.hue, ui.source, ui.full],
        "bar-active",
    );
    ui.hue_state(false, false);
    ui.room_mode(false);
    assert_eq!(title(ui.source), "System Audio");
    let _ = SetWindowTextW(ui.full, w!("Full Screen"));
    check_panel(
        GetParent(ui.connect).unwrap(),
        &[ui.cancel, ui.connect],
        "pairing",
    );
    ui.update(now(), false, true);
    check_panel(GetParent(ui.enable).unwrap(), &[ui.enable], "welcome");
    ui.notice("Output disconnected.", true);
    check_panel(GetParent(ui.retry).unwrap(), &[ui.retry], "status");
    ui.notice("", false);
}

#[test]
#[ignore = "Hidden Win32 window with a real swap chain and silent synthetic input"]
fn window_smoke() {
    unsafe {
        let mut app = App::new(true).unwrap();
        assert!(app.session.is_none());
        app.source.system_enabled = false;
        app.reconnect();
        check_panels(&mut app.ui);
        assert!(app.session.is_none());
        assert_ne!(
            GetWindowLongPtrW(GetParent(app.ui.enable).unwrap(), GWL_STYLE) as u32 & WS_VISIBLE.0,
            0
        );
        app.source.system_enabled = true;
        app.apply_startup_mode(["--synthetic", "-fullscreen"].into_iter().map(Into::into));
        assert!(app.placement.is_some());
        app.reconnect();
        app.graphics();
        let start = now();
        let mut frames = 0;
        let mut ready = None;
        let mut msg = MSG::default();
        loop {
            for _ in 0..128 {
                if !PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                    break;
                }
                app.dispatch(&msg);
            }
            let t = now();
            assert!(t - start < 180., "graphics startup timed out");
            app.frame(t);
            assert!(app.renderer.is_some(), "failed to present the window");
            if !app.preparing {
                let first = *ready.get_or_insert(t);
                frames += 1;
                if frames == 2 {
                    app.dispatch(&MSG {
                        message: WM_KEYDOWN,
                        wParam: WPARAM(VK_ESCAPE.0 as usize),
                        ..Default::default()
                    });
                    assert!(app.placement.is_none());
                }
                if frames == 4 {
                    SetWindowPos(
                        app.window,
                        None,
                        0,
                        0,
                        850,
                        550,
                        SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE,
                    )
                    .unwrap();
                }
                if frames >= 8 && t - first >= 1. {
                    break;
                }
            }
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        let meter = tide::tide_meter(&app.input);
        assert!(meter.frames > 0 && meter.energy > 0.);
        assert_eq!(app.layout.0, client(app.canvas).right);
        println!(
            "window frames={frames} startup_ms={:.1} dropped={}",
            (ready.unwrap() - start) * 1000.,
            meter.dropped
        );
    }
}

// Render only our own controls offscreen. No desktop content or audio is read.
#[cfg(test)]
unsafe fn check_panel(panel: HWND, buttons: &[HWND], name: &str) {
    // The real WM_PAINT device context must include the button rectangles.
    assert_eq!(
        GetWindowLongPtrW(panel, GWL_STYLE) as u32 & WS_CLIPCHILDREN.0,
        0
    );
    let r = client(panel);
    let dc = CreateCompatibleDC(None);
    let info = BITMAPINFO {
        bmiHeader: BITMAPINFOHEADER {
            biSize: size_of::<BITMAPINFOHEADER>() as u32,
            biWidth: r.right,
            biHeight: -r.bottom,
            biPlanes: 1,
            biBitCount: 32,
            ..Default::default()
        },
        ..Default::default()
    };
    let mut bits = std::ptr::null_mut();
    let bitmap = CreateDIBSection(dc, &info, DIB_RGB_COLORS, &mut bits, None, 0).unwrap();
    let old = SelectObject(dc, bitmap);
    // Inspect the first composite without a separate repaint of each button.
    SendMessageW(
        panel,
        WM_PRINTCLIENT,
        WPARAM(dc.0 as usize),
        LPARAM(PRF_CLIENT as isize),
    );
    let _ = GdiFlush();
    let bytes = std::slice::from_raw_parts(bits.cast::<u8>(), (r.right * r.bottom * 4) as usize);
    for &button in buttons {
        let mut pos = [POINT::default()];
        MapWindowPoints(button, panel, &mut pos);
        let p = pos[0];
        let rect = client(button);
        assert!(
            p.x >= 0 && p.y >= 0 && p.x + rect.right <= r.right && p.y + rect.bottom <= r.bottom
        );
        let ink = (p.y..p.y + rect.bottom)
            .map(|y| {
                let start = ((y * r.right + p.x) * 4) as usize;
                bytes[start..start + rect.right as usize * 4]
                    .chunks_exact(4)
                    .filter(|pixel| pixel[1] > 140)
                    .count()
            })
            .sum::<usize>();
        assert!(ink > 40, "empty button {}", GetDlgCtrlID(button));
    }
    if let Some(folder) = std::env::var_os("PANEL_DIR") {
        let path =
            std::path::PathBuf::from(folder).join(format!("{name}-{}x{}.bgra", r.right, r.bottom));
        std::fs::write(path, bytes).unwrap();
    }
    assert!(
        bytes.chunks_exact(4).filter(|rgb| rgb[1] > 140).count() > 100,
        "{name} painted no text"
    );
    SelectObject(dc, old);
    let _ = DeleteObject(bitmap);
    let _ = DeleteDC(dc);
}
