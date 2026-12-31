//! Native controls and connection policy. The display is a sibling of the
//! desktop canvas, so neither presentation path replaces its swapchain.
use super::*;
use tide::immersion::Headset;

#[test]
fn headset_checkbox_is_available_without_a_runtime_and_off_does_no_work() {
    unsafe {
        let mut app = App::new(false).unwrap();
        assert!(app.ui.show_immersion);
        assert!(!app.vr.look_for_headset);
        app.vr.poll(&app.input, app.layout, now(), true, false);
        assert!(app.vr.headset.is_none());
        for checked in [true, false] {
            // No setting writes or actual headset access during this test.
            app.vr.look_for_headset = checked;
            let menu = app.vr.popup().unwrap();
            assert_eq!(GetMenuItemCount(menu), 5);
            let mut text = [0u16; 64];
            let n = GetMenuStringW(menu, 0, Some(&mut text), MF_BYPOSITION);
            assert_eq!(
                String::from_utf16_lossy(&text[..n as usize]),
                "Look for Headset"
            );
            let flags = GetMenuState(menu, 0, MF_BYPOSITION);
            assert_eq!(flags & MF_CHECKED.0 != 0, checked);
            assert_eq!(flags & MF_GRAYED.0, 0);
            DestroyMenu(menu).unwrap();
            app.vr.poll(&app.input, app.layout, now(), !checked, false);
            assert!(app.vr.headset.is_none());
        }
    }
}

#[test]
#[ignore = "Requires an awake, tracked OpenXR headset. Silent input and hidden window."]
fn headset_start_and_close() {
    headset_check(false);
}

#[test]
#[ignore = "Requires an OpenXR connection. Can run with the headset asleep."]
fn headset_auto_retry() {
    headset_check(true);
}

#[cfg(test)]
fn headset_check(retry: bool) {
    unsafe {
        let mut app = App::new(true).unwrap();
        app.vr.look_for_headset = true;
        app.reconnect();
        app.graphics();
        let start = now();
        let mut entered = false;
        let mut previous = "";
        let mut msg = MSG::default();
        let mut frames = 0;
        let mut retried = false;
        while now() - start < 40. {
            while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                app.dispatch(&msg);
            }
            app.vr
                .poll(&app.input, app.layout, now(), true, app.reduced);
            app.frame(now());
            let headset = app.vr.headset.as_ref().unwrap();
            if retry && entered && !headset.connected() {
                break;
            }
            if !entered {
                if headset.requested() {
                    entered = true;
                    if retry {
                        // Simulate a timed-out request without a physical
                        // disconnect or unchecking Look for Headset.
                        headset.request(false);
                    }
                } else if now() - start > 6. {
                    break;
                }
            }
            if entered {
                if retry {
                    if headset.requested() {
                        retried = true;
                        break;
                    }
                } else if !headset.requested() {
                    break;
                } else if headset.active() {
                    frames += headset.diagnostics().0;
                    if frames >= 90 {
                        break;
                    }
                } else if previous != headset.progress() {
                    previous = headset.progress();
                    eprintln!("{:.2}s {previous}", now() - start);
                }
            }
            MsgWaitForMultipleObjectsEx(None, 10, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
        }
        let close = now();
        let clean = app.vr.shutdown();
        eprintln!(
            "{frames} stereo frames in {:.2}s, shutdown {:.2}s",
            close - start,
            now() - close
        );
        if !clean {
            std::mem::forget(app);
            panic!("VR worker did not stop");
        }
        assert!(entered, "no connected headset");
        if retry {
            assert!(retried, "did not re-enter on the same connection");
        } else {
            assert!(frames >= 90, "last stage: {previous}");
        }
    }
}

// A headset can remain connected to Link for hours while asleep.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
enum AutoEntry {
    #[default]
    Ready,
    Requested,
    RetryAt(f64),
}

impl AutoEntry {
    fn poll(&mut self, at: f64, connected: bool, busy: bool) -> bool {
        if !connected {
            *self = Self::Ready;
            return false;
        }
        if busy {
            return false;
        }
        match *self {
            Self::Requested => {
                // The previous session ended or timed out. Give OpenXR
                // time to release its resources before asking again.
                *self = Self::RetryAt(at + Headset::IDLE_INTERVAL.as_secs_f64());
                return false;
            }
            Self::RetryAt(next) if at < next => return false,
            _ => (),
        }
        *self = Self::Requested;
        true
    }
}

#[test]
fn waking_on_the_same_connection_retries_without_overlapping_sessions() {
    let mut auto = AutoEntry::default();
    assert!(!auto.poll(0., false, false));
    assert!(auto.poll(1., true, false));
    assert!(!auto.poll(31., true, true));
    assert!(!auto.poll(32., true, false));
    assert!(!auto.poll(34., true, false));
    assert!(auto.poll(35., true, false));
    assert!(!auto.poll(90., false, false));
    assert!(auto.poll(91., true, false));
}

pub(super) struct Mode {
    headset: Option<Headset>,
    shade: HWND,
    display: HWND,
    look_for_headset: bool,
    mirror: bool,
    drift: bool,
    entry: AutoEntry,
    aspect: f32,
    pub was_active: bool,
}

impl Mode {
    pub unsafe fn new(parent: HWND) -> Result<Self> {
        let layer = |parent| {
            CreateWindowExW(
                Default::default(),
                w!("STATIC"),
                None,
                WS_CHILD | WS_CLIPCHILDREN | WS_CLIPSIBLINGS | WINDOW_STYLE(4), /* SS_BLACKRECT */
                0,
                0,
                1,
                1,
                parent,
                None,
                HINSTANCE::from(GetModuleHandleW(None)?),
                None,
            )
        };
        let shade = layer(parent)?;
        let display = layer(shade)?;
        Ok(Self {
            headset: None,
            shade,
            display,
            look_for_headset: false,
            drift: preference(w!("driftVR")).as_deref() == Some("1"),
            mirror: preference(w!("mirrorVR")).as_deref() == Some("1"),
            entry: AutoEntry::Ready,
            aspect: 1.,
            was_active: false,
        })
    }
    /// Only at process exit. A stuck native call must retain its mirror HWND.
    pub fn shutdown(&mut self) -> bool {
        // DXGI can synchronously send window messages during teardown.
        // Joining first would deadlock the worker against the owning thread.
        if let Some(headset) = self.headset.take() {
            headset.stop();
            let deadline = std::time::Instant::now() + std::time::Duration::from_secs(2);
            let mut msg = MSG::default();
            while !headset.finished() {
                if std::time::Instant::now() >= deadline {
                    // Drop would join the blocked worker. Leave the worker and
                    // its window alive for the OS to reclaim at process exit.
                    std::mem::forget(headset);
                    return false;
                }
                unsafe {
                    let _ = PeekMessageW(&mut msg, None, 0, 0, PM_NOREMOVE);
                    MsgWaitForMultipleObjectsEx(None, 10, QS_SENDMESSAGE, MWMO_INPUTAVAILABLE);
                }
            }
        }
        true
    }
    pub fn active(&self) -> bool {
        self.headset.as_ref().is_some_and(Headset::active)
    }
    pub fn diagnostics(&self) -> (u32, u32) {
        self.headset.as_ref().map_or((0, 0), Headset::diagnostics)
    }
    pub fn phase(&self) -> f32 {
        self.headset.as_ref().map_or(0., Headset::phase)
    }
    pub fn set_phase(&self, time: f32) {
        if let Some(h) = &self.headset {
            h.set_phase(time);
        }
    }
    pub fn next_scene(&self) {
        if let Some(h) = &self.headset {
            h.next_scene();
        }
    }
    pub fn recenter(&self) {
        if let Some(h) = &self.headset {
            h.recenter();
        }
    }
    pub unsafe fn set_look_for_headset(&mut self, enabled: bool) {
        self.look_for_headset = enabled;
        if !enabled {
            self.suspend();
        }
    }
    pub unsafe fn suspend(&mut self) {
        self.entry = AutoEntry::Ready;
        if let Some(h) = &self.headset {
            if !h.stopped() {
                h.stop();
                visible(self.display, false);
                visible(self.shade, false);
            }
        }
    }
    pub unsafe fn resize(&self, w: i32, h: i32) {
        let _ = SetWindowPos(self.shade, HWND_BOTTOM, 0, 0, w, h, SWP_NOACTIVATE);
        self.fit(w, h);
    }
    unsafe fn fit(&self, w: i32, h: i32) {
        let width = w.min((h as f32 * self.aspect).round() as i32);
        let height = (width as f32 / self.aspect).round() as i32;
        let _ = SetWindowPos(
            self.display,
            None,
            (w - width) / 2,
            (h - height) / 2,
            width,
            height,
            SWP_NOZORDER | SWP_NOACTIVATE,
        );
    }
    pub unsafe fn poll(
        &mut self,
        input: &Arc<Input>,
        (w, h, _): (i32, i32, u32),
        at: f64,
        enabled: bool,
        reduced: bool,
    ) {
        // Keep the last phase available for the first desktop frame.
        if !self.was_active && self.headset.as_ref().is_some_and(Headset::finished) {
            self.headset = None;
        }
        if !self.look_for_headset || !enabled {
            self.suspend();
            return;
        }
        let headset = self
            .headset
            .get_or_insert_with(|| Headset::new(input.clone(), self.display.0 as isize));
        if headset.stopped() {
            return;
        }
        headset.settings(
            self.mirror && !IsIconic(GetParent(self.shade).unwrap_or_default()).as_bool(),
            reduced,
            self.drift,
        );
        if self.entry.poll(
            at,
            headset.connected(),
            headset.requested() || headset.stopping(),
        ) {
            headset.request(true);
        }
        let aspect = headset.mirror_aspect();
        let active = headset.active();
        if active && aspect > 0. && self.aspect != aspect {
            self.aspect = aspect;
            self.fit(w, h);
        }
        visible(self.display, active && self.mirror && aspect > 0.);
        visible(self.shade, active);
    }
    unsafe fn popup(&self) -> Result<HMENU> {
        let popup = CreatePopupMenu()?;
        let item = |id, text: &str, checked: bool, available: bool| {
            let check = if checked { MF_CHECKED } else { MF_UNCHECKED };
            let state = if available { MF_ENABLED } else { MF_GRAYED };
            let _ = AppendMenuW(popup, MF_STRING | check | state, id, &HSTRING::from(text));
        };
        item(1, "Look for Headset", self.look_for_headset, true);
        item(2, "Mirror to Display", self.mirror, true);
        item(3, "Recenter View\tCtrl+R", false, self.active());
        item(4, "Next VR Scene\tN", false, self.active());
        item(5, "Gentle Drift", self.drift, true);
        Ok(popup)
    }
    pub unsafe fn menu(&mut self, parent: HWND, button: HWND) {
        let Ok(popup) = self.popup() else { return };
        let mut rect = RECT::default();
        let _ = GetWindowRect(button, &mut rect);
        let choice = TrackPopupMenu(
            popup,
            TPM_RETURNCMD | TPM_BOTTOMALIGN,
            rect.left,
            rect.top - 8,
            0,
            parent,
            None,
        )
        .0;
        let _ = DestroyMenu(popup);
        match choice {
            1 => self.set_look_for_headset(!self.look_for_headset),
            2 => {
                self.mirror = !self.mirror;
                save(w!("mirrorVR"), if self.mirror { "1" } else { "0" });
            }
            3 => self.recenter(),
            4 => self.next_scene(),
            5 => {
                self.drift = !self.drift;
                save(w!("driftVR"), if self.drift { "1" } else { "0" });
            }
            _ => (),
        }
    }
}
