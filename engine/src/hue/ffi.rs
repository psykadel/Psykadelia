//! Swift owns the opaque controller. JSON snapshots contain display data only.
use super::{Controller, Input};
use std::ffi::{c_char, CString};

#[no_mangle]
pub extern "C" fn tide_hue_open(input: &Input) -> *mut Controller {
    Box::into_raw(Box::new(Controller::open(input)))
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
