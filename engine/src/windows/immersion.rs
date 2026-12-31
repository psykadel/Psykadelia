//! Native controls and connection policy. The display is a sibling of the
//! desktop canvas, so neither presentation path replaces its swapchain.
use super::*;
use tide::immersion::Headset;

pub(super) struct Mode {
    headset: Option<Headset>,
    shade: HWND,
    display: HWND,
    automatic: bool,
    mirror: bool,
    attempted: bool,
    aspect: f32,
    pub was_active: bool,
    pub failure_until: f64,
}

impl Mode {
    pub unsafe fn new(parent: HWND, input: &Arc<Input>, synthetic: bool) -> Result<Self> {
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
        let headset = (!synthetic).then(|| Headset::new(input.clone(), display.0 as isize));
        Ok(Self {
            headset,
            shade,
            display,
            automatic: preference(w!("automaticVR")).as_deref() == Some("1"),
            mirror: preference(w!("mirrorVR")).as_deref() == Some("1"),
            attempted: false,
            aspect: 1.,
            was_active: false,
            failure_until: 0.,
        })
    }
    pub fn shutdown(&mut self) {
        // DXGI can synchronously send window messages during teardown.
        // Joining first would deadlock the worker against the owning thread.
        if let Some(headset) = self.headset.take() {
            headset.stop();
            let mut msg = MSG::default();
            while !headset.finished() {
                unsafe {
                    let _ = PeekMessageW(&mut msg, None, 0, 0, PM_NOREMOVE);
                    MsgWaitForMultipleObjectsEx(None, 10, QS_SENDMESSAGE, MWMO_INPUTAVAILABLE);
                }
            }
        }
    }
    pub fn active(&self) -> bool {
        self.headset.as_ref().is_some_and(Headset::active)
    }
    pub fn starting(&self) -> bool {
        self.headset
            .as_ref()
            .is_some_and(|h| h.requested() && !h.active())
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
    pub fn recenter(&self) {
        if let Some(h) = &self.headset {
            h.recenter();
        }
    }
    pub fn leave(&mut self) {
        self.attempted = true;
        if let Some(h) = &self.headset {
            h.request(false);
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
        ui: &mut Controls,
        (w, h, dpi): (i32, i32, u32),
        at: f64,
        enabled: bool,
        reduced: bool,
    ) {
        let Some(headset) = &self.headset else { return };
        let connected = headset.connected();
        if connected != ui.detected {
            ui.detected = connected;
            ui.last_use = at;
            ui.layout(w, h, dpi as f32 / 96.);
        }
        if headset.failed() {
            self.failure_until = at + 6.;
        }
        headset.settings(
            self.mirror && !IsIconic(GetParent(self.shade).unwrap_or_default()).as_bool(),
            reduced,
        );
        if !connected {
            self.attempted = false;
        }
        if connected && self.automatic && !self.attempted && enabled {
            self.attempted = true;
            headset.request(true);
        }
        let aspect = headset.mirror_aspect();
        if headset.active() && aspect > 0. && self.aspect != aspect {
            self.aspect = aspect;
            self.fit(w, h);
        }
        visible(self.display, headset.active() && self.mirror && aspect > 0.);
        visible(self.shade, headset.active());
    }
    pub fn mirror_unavailable(&self) -> bool {
        self.mirror
            && self
                .headset
                .as_ref()
                .is_some_and(|h| h.active() && h.mirror_aspect() == 0.)
    }
    pub unsafe fn menu(&mut self, parent: HWND, button: HWND, enabled: bool) {
        let Some(h) = &self.headset else { return };
        let Ok(popup) = CreatePopupMenu() else { return };
        let item = |id, text: &str, checked: bool, available: bool| {
            let check = if checked { MF_CHECKED } else { MF_UNCHECKED };
            let state = if available { MF_ENABLED } else { MF_GRAYED };
            let _ = AppendMenuW(popup, MF_STRING | check | state, id, &HSTRING::from(text));
        };
        let leave = h.requested() || h.active();
        item(
            1,
            if leave { "Exit VR\tEsc" } else { "Enter VR" },
            false,
            leave || enabled,
        );
        item(
            2,
            "Automatically Enter When Connected",
            self.automatic,
            true,
        );
        item(3, "Mirror to Display", self.mirror, true);
        item(4, "Recenter View\tCtrl+R", false, h.active());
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
            1 => {
                self.attempted = true;
                self.failure_until = 0.;
                h.request(!leave);
            }
            2 => {
                self.automatic = !self.automatic;
                save(w!("automaticVR"), if self.automatic { "1" } else { "0" });
            }
            3 => {
                self.mirror = !self.mirror;
                save(w!("mirrorVR"), if self.mirror { "1" } else { "0" });
            }
            4 => h.recenter(),
            _ => (),
        }
    }
}
