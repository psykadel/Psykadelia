//! Native buttons keep keyboard and accessibility support. Layered child
//! windows composite above the swap chain without painting over GPU frames.
use tide::Meter;
use windows::{
    core::{w, Result, HSTRING, PCWSTR},
    Win32::{
        Foundation::*,
        Graphics::Gdi::*,
        UI::{
            Controls::{DRAWITEMSTRUCT, ODS_FOCUS, ODS_SELECTED},
            HiDpi::GetDpiForWindow,
            Input::KeyboardAndMouse::*,
            WindowsAndMessaging::*,
        },
    },
};

pub const SOURCE: usize = 101;
pub const FULL: usize = 102;
pub const ENABLE: usize = 103;
pub const RETRY: usize = 104;
pub const HUE: usize = 105;
pub const CONNECT: usize = 106;
pub const CANCEL: usize = 107;
pub const IMMERSION: usize = 108;
const BAR: usize = 201;
const WELCOME: usize = 202;
const STATUS: usize = 203;
const STATS: usize = 204;
const PAIRING: usize = 205;
const PANEL: PCWSTR = w!("PsykadeliaPanel");
const INK: COLORREF = COLORREF(0x261920);
const WHITE: COLORREF = COLORREF(0xfff5f5);
const TEAL: COLORREF = COLORREF(0xdde765);

pub unsafe fn scale(hwnd: HWND) -> f32 {
    GetDpiForWindow(hwnd) as f32 / 96.
}
pub fn px(scale: f32, n: i32) -> i32 {
    (scale * n as f32).round() as i32
}

pub unsafe fn client(hwnd: HWND) -> RECT {
    let mut r = RECT::default();
    let _ = GetClientRect(hwnd, &mut r);
    r
}
pub(super) unsafe fn title(hwnd: HWND) -> String {
    let mut buf = [0u16; 512];
    let n = GetWindowTextW(hwnd, &mut buf);
    String::from_utf16_lossy(&buf[..n as usize])
}

unsafe fn fill(dc: HDC, r: RECT, c: COLORREF) {
    let brush = CreateSolidBrush(c);
    FillRect(dc, &r, brush);
    let _ = DeleteObject(brush);
}
unsafe fn label(dc: HDC, r: RECT, text: &str, height: i32, weight: i32, c: COLORREF) {
    draw_text(dc, r, text, height, weight, c, false);
}

unsafe fn draw_text(
    dc: HDC,
    mut r: RECT,
    text: &str,
    height: i32,
    weight: i32,
    c: COLORREF,
    icon: bool,
) {
    if text.is_empty() {
        return;
    }
    let font = CreateFontW(
        -height,
        0,
        0,
        0,
        weight,
        0,
        0,
        0,
        1,
        0,
        0,
        if icon {
            ANTIALIASED_QUALITY.0 as u32
        } else {
            CLEARTYPE_QUALITY.0 as u32
        },
        0,
        if icon {
            w!("Segoe Fluent Icons")
        } else {
            w!("Segoe UI")
        },
    );
    let old = SelectObject(dc, font);
    SetBkMode(dc, TRANSPARENT);
    SetTextColor(dc, c);
    let mut glyphs: Vec<_> = text.encode_utf16().chain([0]).collect();
    let len = glyphs.len() - 1;
    DrawTextW(
        dc,
        &mut glyphs[..len],
        &mut r,
        DT_SINGLELINE | DT_CENTER | DT_VCENTER | DT_NOPREFIX | DT_END_ELLIPSIS,
    );
    SelectObject(dc, old);
    let _ = DeleteObject(font);
}

unsafe fn draw_button(info: &DRAWITEMSTRUCT) {
    let s = scale(info.hwndItem);
    let dc = info.hDC;
    let r = info.rcItem;
    let accent = matches!(info.CtlID as usize, ENABLE | RETRY | CONNECT);
    let pressed = info.itemState.0 & ODS_SELECTED.0 != 0;
    fill(dc, r, INK);
    if accent || pressed {
        let color = match (accent, pressed) {
            (true, false) => TEAL,
            (true, true) => COLORREF(0xbaba45),
            _ => COLORREF(0x57434d),
        };
        let brush = CreateSolidBrush(color);
        let old = SelectObject(dc, brush);
        let pen = SelectObject(dc, GetStockObject(NULL_PEN));
        let _ = RoundRect(dc, 0, 0, r.right + 1, r.bottom + 1, px(s, 17), px(s, 17));
        SelectObject(dc, old);
        SelectObject(dc, pen);
        let _ = DeleteObject(brush);
    }
    let text = title(info.hwndItem);
    let mut caption = r;
    if !accent && info.CtlID as usize != CANCEL {
        // Native Fluent glyphs use the same DPI and baseline as their labels.
        let icon = |x, size, glyph: &str, color| {
            let bounds = RECT {
                left: px(s, x - 14),
                right: px(s, x + 14),
                ..r
            };
            draw_text(dc, bounds, glyph, px(s, size), 400, color, true);
        };
        let muted = COLORREF(0xd6c7cc);
        match info.CtlID as usize {
            IMMERSION => {
                icon(96, 11, "\u{e70d}", muted);
                caption.right -= px(s, 14);
            }
            HUE => {
                let lit = GetWindowLongPtrW(info.hwndItem, GWLP_USERDATA) != 0;
                if lit {
                    icon(21, 18, "\u{e706}", TEAL); // Brightness
                } else {
                    icon(21, 18, "\u{ea80}", WHITE); // Lightbulb
                }
                if text == "Hue" {
                    icon(82, 11, "\u{e70d}", muted); // ChevronDown
                }
                caption.left += px(s, 4);
            }
            SOURCE => {
                if GetWindowLongPtrW(info.hwndItem, GWLP_USERDATA) != 0 {
                    icon(21, 18, "\u{e720}", TEAL); // Microphone
                } else {
                    icon(21, 18, "\u{e995}", TEAL); // Volume3
                }
                icon(138, 11, "\u{e70d}", muted);
                caption.left += px(s, 6);
            }
            FULL => {
                if text.starts_with("Exit") {
                    icon(21, 18, "\u{e73f}", WHITE); // BackToWindow
                } else {
                    icon(36, 18, "\u{e740}", WHITE); // FullScreen
                }
                caption.left += px(s, 20);
            }
            _ => (),
        }
    }
    label(
        dc,
        caption,
        &text,
        px(s, 14),
        if accent { 600 } else { 500 },
        if accent { INK } else { WHITE },
    );
    if info.itemState.0 & ODS_FOCUS.0 != 0 {
        let _ = DrawFocusRect(dc, &r);
    }
}

// A layered panel can be composited before its child windows receive WM_PAINT.
// Include their native owner-draw output in the panel's own paint pass.
unsafe fn paint_button(panel: HWND, dc: HDC, id: usize) -> bool {
    let Ok(button) = GetDlgItem(panel, id as i32) else {
        return false;
    };
    if GetWindowLongPtrW(button, GWL_STYLE) as u32 & WS_VISIBLE.0 == 0 {
        return false;
    }
    let mut origin = [POINT::default()];
    MapWindowPoints(button, panel, &mut origin);
    let saved = SaveDC(dc);
    if saved != 0 {
        let _ = OffsetViewportOrgEx(dc, origin[0].x, origin[0].y, None);
        let rect = client(button);
        IntersectClipRect(dc, 0, 0, rect.right, rect.bottom);
        SendMessageW(
            button,
            WM_PRINTCLIENT,
            WPARAM(dc.0 as usize),
            LPARAM(PRF_CLIENT as isize),
        );
        let _ = RestoreDC(dc, saved);
    }
    true
}

unsafe extern "system" fn panel_proc(h: HWND, m: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    match m {
        WM_COMMAND => {
            if let Ok(parent) = GetParent(h) {
                let _ = PostMessageW(parent, WM_COMMAND, w, l);
            }
        }
        WM_DRAWITEM if l.0 != 0 => {
            draw_button(&*(l.0 as *const DRAWITEMSTRUCT));
            return LRESULT(1);
        }
        WM_PAINT | WM_PRINTCLIENT => {
            let mut ps = PAINTSTRUCT::default();
            let dc = if m == WM_PAINT {
                BeginPaint(h, &mut ps)
            } else {
                HDC(w.0 as *mut _)
            };
            let r = client(h);
            let s = scale(h);
            let p = |n| px(s, n);
            let row = |y, height| RECT {
                left: p(12),
                top: p(y),
                right: r.right - p(12),
                bottom: p(y + height),
            };
            fill(dc, r, INK);
            match GetDlgCtrlID(h) as usize {
                WELCOME => {
                    label(dc, row(12, 44), "❉", p(36), 500, TEAL);
                    label(dc, row(57, 37), "Psykadelia", p(26), 600, WHITE);
                    for (i, line) in [
                        "Play music on this PC to bring the scenes to life.",
                        "Audio stays in memory. The microphone is optional.",
                    ]
                    .iter()
                    .enumerate()
                    {
                        label(dc, row(106 + i as i32 * 21, 21), line, p(14), 400, WHITE);
                    }
                    paint_button(h, dc, ENABLE);
                }
                PAIRING => {
                    label(dc, row(20, 32), "Connect Philips Hue", p(22), 600, WHITE);
                    label(
                        dc,
                        row(62, 21),
                        "Press the round button on your Hue Bridge.",
                        p(14),
                        400,
                        WHITE,
                    );
                    label(
                        dc,
                        row(83, 21),
                        "Then choose Connect to see your Entertainment areas.",
                        p(14),
                        400,
                        WHITE,
                    );
                    paint_button(h, dc, CANCEL);
                    paint_button(h, dc, CONNECT);
                }
                BAR => {
                    for x in [115, 284] {
                        fill(
                            dc,
                            RECT {
                                left: p(x),
                                right: p(x + 1).max(p(x) + 1),
                                top: p(16),
                                bottom: p(36),
                            },
                            COLORREF(0x665359),
                        );
                    }
                    paint_button(h, dc, HUE);
                    paint_button(h, dc, SOURCE);
                    paint_button(h, dc, FULL);
                    paint_button(h, dc, IMMERSION);
                }
                STATUS => {
                    let mut text = row(0, 48);
                    if paint_button(h, dc, RETRY) {
                        text.right -= p(80);
                    }
                    label(dc, text, &title(h), p(13), 500, WHITE);
                }
                STATS => label(dc, r, &title(h), p(12), 500, TEAL),
                _ => (),
            }
            if m == WM_PAINT {
                let _ = EndPaint(h, &ps);
            }
        }
        _ => return DefWindowProcW(h, m, w, l),
    }
    LRESULT(0)
}

pub struct Controls {
    bar: HWND,
    welcome: HWND,
    status: HWND,
    stats: HWND,
    pub source: HWND,
    pub hue: HWND,
    pub immersion: HWND,
    pub show_immersion: bool,
    pub connect: HWND,
    pub cancel: HWND,
    pairing: HWND,
    pub pairing_open: bool,
    pub full: HWND,
    pub enable: HWND,
    pub retry: HWND,
    pub last_use: f64,
    alpha: u8,
    previous: String,
}

unsafe fn place(h: HWND, x: i32, y: i32, w: i32, height: i32, radius: i32) {
    let _ = SetWindowPos(h, None, x, y, w, height, SWP_NOZORDER | SWP_NOACTIVATE);
    if radius > 0 {
        let region = CreateRoundRectRgn(0, 0, w + 1, height + 1, radius * 2, radius * 2);
        if SetWindowRgn(h, region, true) == 0 {
            let _ = DeleteObject(region);
        }
    }
}

pub unsafe fn visible(h: HWND, show: bool) {
    if (GetWindowLongPtrW(h, GWL_STYLE) as u32 & WS_VISIBLE.0 != 0) != show {
        let _ = ShowWindow(h, if show { SW_SHOWNA } else { SW_HIDE });
    }
}

impl Controls {
    pub unsafe fn new(parent: HWND, instance: HINSTANCE, synthetic: bool) -> Result<Self> {
        RegisterClassW(&WNDCLASSW {
            lpfnWndProc: Some(panel_proc),
            hInstance: instance,
            hCursor: LoadCursorW(None, IDC_ARROW)?,
            lpszClassName: PANEL,
            ..Default::default()
        });
        let panel = |id| -> Result<HWND> {
            let h = CreateWindowExW(
                WS_EX_LAYERED | WS_EX_CONTROLPARENT,
                PANEL,
                None,
                WS_CHILD,
                0,
                0,
                1,
                1,
                parent,
                HMENU(id as *mut _),
                instance,
                None,
            )?;
            SetLayeredWindowAttributes(h, COLORREF(0), 237, LWA_ALPHA)?;
            Ok(h)
        };
        let button = |parent: HWND, id: usize, text: PCWSTR| {
            CreateWindowExW(
                WINDOW_EX_STYLE::default(),
                w!("BUTTON"),
                text,
                WS_CHILD | WS_VISIBLE | WS_TABSTOP | WINDOW_STYLE(BS_OWNERDRAW as u32),
                0,
                0,
                1,
                1,
                parent,
                HMENU(id as *mut _),
                instance,
                None,
            )
        };
        let bar = panel(BAR)?;
        let welcome = panel(WELCOME)?;
        let pairing = panel(PAIRING)?;
        let status = panel(STATUS)?;
        let stats = panel(STATS)?;
        let source = button(bar, SOURCE, w!("System Audio"))?;
        let hue = button(bar, HUE, w!("Hue"))?;
        let immersion = button(bar, IMMERSION, w!("Immersion"))?;
        visible(immersion, false);
        if synthetic {
            let _ = EnableWindow(source, false);
            let _ = EnableWindow(hue, false);
        }
        Ok(Self {
            bar,
            welcome,
            status,
            stats,
            source,
            hue,
            immersion,
            show_immersion: !synthetic,
            pairing,
            pairing_open: false,
            cancel: button(pairing, CANCEL, w!("Cancel"))?,
            connect: button(pairing, CONNECT, w!("Connect"))?,
            full: button(bar, FULL, w!("Full Screen"))?,
            enable: button(welcome, ENABLE, w!("Enable System Audio"))?,
            retry: button(status, RETRY, w!("Retry"))?,
            last_use: super::audio::now(),
            alpha: 237,
            previous: String::new(),
        })
    }

    pub unsafe fn layout(&self, w: i32, h: i32, s: f32) {
        let p = |n| px(s, n);
        let bottom = h - p(80);
        let width = p(if self.show_immersion { 564 } else { 452 });
        place(self.bar, (w - width) / 2, bottom, width, p(52), p(26));
        place(self.immersion, p(446), p(6), p(110), p(40), 0);
        visible(self.immersion, self.show_immersion);
        place(self.hue, p(8), p(6), p(100), p(40), 0);
        place(self.source, p(122), p(6), p(155), p(40), 0);
        place(self.full, p(291), p(6), p(155), p(40), 0);
        place(
            self.welcome,
            (w - p(436)) / 2,
            (h - p(236)) / 2 - p(12),
            p(436),
            p(236),
            p(26),
        );
        place(self.enable, p(119), p(169), p(198), p(42), 0);
        place(
            self.pairing,
            (w - p(436)) / 2,
            (h - p(190)) / 2 - p(12),
            p(436),
            p(190),
            p(26),
        );
        place(self.cancel, p(78), p(125), p(124), p(42), 0);
        place(self.connect, p(214), p(125), p(144), p(42), 0);
        let width = p(510).min(w - p(24));
        place(self.status, (w - width) / 2, p(12), width, p(48), p(17));
        place(self.retry, width - p(84), p(7), p(76), p(34), 0);
        place(
            self.stats,
            (w - p(402)) / 2,
            bottom - p(39),
            p(402),
            p(29),
            p(12),
        );
    }
    pub unsafe fn show_pairing(&mut self, open: bool) {
        self.pairing_open = open;
        visible(self.pairing, open);
        if open {
            let _ = SetFocus(self.connect);
        }
    }
    pub unsafe fn room_mode(&self, room: bool) {
        SetWindowLongPtrW(self.source, GWLP_USERDATA, room as isize);
        let _ = SetWindowTextW(
            self.source,
            if room {
                w!("Microphone")
            } else {
                w!("System Audio")
            },
        );
        let _ = InvalidateRect(self.bar, None, false);
    }
    pub unsafe fn hue_state(&self, active: bool, busy: bool) {
        SetWindowLongPtrW(self.hue, GWLP_USERDATA, active as isize);
        let _ = SetWindowTextW(self.hue, if busy { w!("Hue…") } else { w!("Hue") });
        let _ = InvalidateRect(self.bar, None, false);
    }
    pub unsafe fn notice(&mut self, message: &str, retry: bool) {
        if self.previous != message {
            self.previous = message.to_owned();
            let _ = SetWindowTextW(self.status, &HSTRING::from(message));
            visible(self.retry, retry);
            visible(self.status, !message.is_empty());
            let _ = InvalidateRect(self.status, None, false);
        }
    }
    pub unsafe fn report(&self, message: &str) {
        let _ = SetWindowTextW(self.stats, &HSTRING::from(message));
        visible(self.stats, true);
        let _ = InvalidateRect(self.stats, None, false);
    }
    pub fn bar_hidden(&self) -> bool {
        self.alpha == 0
    }
    pub unsafe fn update(&mut self, now: f64, consent: bool, reduced: bool) {
        visible(self.welcome, !consent);
        let focus = GetFocus();
        if self.pairing_open
            || focus == self.hue
            || focus == self.source
            || focus == self.full
            || focus == self.immersion
        {
            self.last_use = now;
        }
        let delta = now - self.last_use - 2.7;
        let alpha = if !consent || delta <= 0. {
            237
        } else if reduced {
            0
        } else {
            (237. * (1. - delta / 0.35).max(0.)) as u8
        };
        if self.alpha != alpha {
            self.alpha = alpha;
            let _ = SetLayeredWindowAttributes(self.bar, COLORREF(0), alpha, LWA_ALPHA);
        }
        visible(self.bar, alpha > 0);
    }
}

// A small, audio-reactive rosette covers cold pipeline compilation. It never
// reads the swap chain and stops drawing after the first presented frame.
pub unsafe fn overture(hwnd: HWND, time: f64, meter: Meter, reduced: bool) {
    let r = client(hwnd);
    let dc = GetDC(hwnd);
    let back = CreateCompatibleDC(dc);
    let bmp = CreateCompatibleBitmap(dc, r.right, r.bottom);
    let old = SelectObject(back, bmp);
    fill(back, r, COLORREF(0x130604));
    let t = if reduced { 0. } else { time as f32 * 0.72 };
    let radius = r.right.min(r.bottom) as f32 * 0.26;
    let beat = if reduced { 0. } else { meter.bass.min(1.) };
    for j in 0..10 {
        let u = j as f32 / 9.;
        let color = COLORREF((50 + 20 * j) | ((220 - 13 * j) << 8) | (245 << 16));
        let pen = CreatePen(PS_SOLID, if j == 0 || j == 9 { 2 } else { 1 }, color);
        let prev = SelectObject(back, pen);
        let points: [POINT; 337] = std::array::from_fn(|i| {
            let a = i as f32 * std::f32::consts::TAU / 336.;
            let wave = 7. * a + 0.68 * u + t;
            let angle = a + 0.45 * wave.sin() + t * 0.16;
            let d = radius * (0.5 + 0.31 * u + 0.09 * wave.cos() + 0.07 * beat);
            POINT {
                x: r.right / 2 + (angle.cos() * d) as i32,
                y: r.bottom / 2 + (angle.sin() * d) as i32,
            }
        });
        let _ = Polyline(back, &points);
        SelectObject(back, prev);
        let _ = DeleteObject(pen);
    }
    let _ = BitBlt(dc, 0, 0, r.right, r.bottom, back, 0, 0, SRCCOPY);
    SelectObject(back, old);
    let _ = DeleteObject(bmp);
    let _ = DeleteDC(back);
    ReleaseDC(hwnd, dc);
}
