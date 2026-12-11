use std::alloc::{Layout, alloc, dealloc, realloc};
use std::ffi::c_void;
use std::{slice, str};

mod js {
    #[link(wasm_import_module = "console")]
    unsafe extern "C" {
        pub fn error(message: *const u8, len: usize);
    }
}

const LENGTH_SIZE: usize = size_of::<usize>();

fn header_size(alignment: usize) -> usize {
    alignment.max(LENGTH_SIZE)
}

fn layout(length: usize, alignment: usize) -> Layout {
    Layout::from_size_align(header_size(alignment) + length, header_size(alignment)).unwrap()
}

unsafe fn base_of(user: *mut c_void, alignment: usize) -> *mut u8 {
    unsafe { user.cast::<u8>().sub(header_size(alignment)) }
}

unsafe fn length_of(user: *mut c_void) -> usize {
    unsafe { user.cast::<usize>().sub(1).read() }
}

unsafe fn into_user(base: *mut u8, length: usize, alignment: usize) -> *mut c_void {
    unsafe {
        let user = base.add(header_size(alignment));
        user.cast::<usize>().sub(1).write(length);
        user.cast()
    }
}

fn log_error(prefix: &str, bytes: *const u8, len: usize) {
    let message = unsafe { slice::from_raw_parts(bytes, len) };
    let text = format!("{prefix}{}", str::from_utf8(message).unwrap_or("<invalid utf-8>"));
    unsafe { js::error(text.as_ptr(), text.len()) }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_alloc(length: usize, alignment: usize) -> *mut c_void {
    unsafe { into_user(alloc(layout(length, alignment)), length, alignment) }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_dealloc(user: *mut c_void, alignment: usize) {
    if user.is_null() {
        return;
    }
    unsafe { dealloc(base_of(user, alignment), layout(length_of(user), alignment)) }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_realloc(user: *mut c_void, new_length: usize, alignment: usize) -> *mut c_void {
    if user.is_null() {
        return roc_alloc(new_length, alignment);
    }
    unsafe {
        let old_layout = layout(length_of(user), alignment);
        let new_size = layout(new_length, alignment).size();
        into_user(realloc(base_of(user, alignment), old_layout, new_size), new_length, alignment)
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_dbg(bytes: *const u8, len: usize) {
    log_error("dbg: ", bytes, len);
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_expect_failed(bytes: *const u8, len: usize) {
    log_error("expect failed: ", bytes, len);
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_crashed(bytes: *const u8, len: usize) {
    log_error("Roc crashed: ", bytes, len);
    core::arch::wasm32::unreachable()
}
