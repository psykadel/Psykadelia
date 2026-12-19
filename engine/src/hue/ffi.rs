//! Swift owns the opaque controller. JSON snapshots contain display data only.
use super::{Controller, Input, Preferences};
use std::ffi::{c_char, CStr, CString};

// The host owns the optional input string only for the duration of this call.
// The callback is a static function and copies the output before returning.
#[no_mangle]
pub unsafe extern "C" fn tide_hue_open(
    input: &Input,
    preferences: *const c_char,
    save: extern "C" fn(*const c_char),
) -> *mut Controller {
    let initial = if preferences.is_null() {
        None
    } else {
        serde_json::from_slice::<Preferences>(CStr::from_ptr(preferences).to_bytes()).ok()
    };
    Box::into_raw(Box::new(Controller::open_with(input, initial, Some(save))))
}
#[no_mangle]
pub extern "C" fn tide_hue_poll(hue: &mut Controller) -> *mut c_char {
    if !hue.poll() {
        return std::ptr::null_mut();
    }
    serde_json::to_vec(&hue.view)
        .ok()
        .and_then(|bytes| CString::new(bytes).ok())
        .map_or(std::ptr::null_mut(), CString::into_raw)
}
#[no_mangle]
pub unsafe extern "C" fn tide_hue_release(text: *mut c_char) {
    drop(CString::from_raw(text));
}
#[no_mangle]
pub extern "C" fn tide_hue_choose(hue: &mut Controller, index: usize) {
    hue.choose(index);
}
#[no_mangle]
pub extern "C" fn tide_hue_off(hue: &mut Controller) {
    hue.off()
}
#[no_mangle]
pub unsafe extern "C" fn tide_hue_close(hue: *mut Controller) {
    drop(Box::from_raw(hue));
}
