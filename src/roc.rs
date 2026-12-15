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

const SMALL_STR_BIT: usize = isize::MIN as usize;
const SEAMLESS_SLICE_TAG: usize = 1;

/// A string owned by the host, laid out like Roc's `Str`.
#[repr(C)]
pub struct RocStr {
    bytes: *mut u8,
    capacity_or_alloc_ptr: usize,
    length: usize,
}

impl RocStr {
    // Short strings are stored inline, with their length in the last byte.
    fn is_small(&self) -> bool {
        self.length & SMALL_STR_BIT != 0
    }

    pub fn as_str(&self) -> &str {
        let (ptr, len) = if self.is_small() {
            let ptr = (self as *const Self).cast::<u8>();
            let last = unsafe { ptr.add(size_of::<Self>() - 1).read() };
            (ptr, (last & 0b0111_1111) as usize)
        } else {
            (self.bytes.cast_const(), self.length)
        };
        str::from_utf8(unsafe { slice::from_raw_parts(ptr, len) }).unwrap()
    }
}

impl Drop for RocStr {
    fn drop(&mut self) {
        if self.is_small() {
            return;
        }
        let data = if self.capacity_or_alloc_ptr & SEAMLESS_SLICE_TAG != 0 {
            (self.capacity_or_alloc_ptr & !SEAMLESS_SLICE_TAG) as *mut u8
        } else {
            self.bytes
        };
        if data.is_null() {
            return;
        }
        unsafe {
            let refcount = data.cast::<isize>().sub(1);
            // A refcount of 0 marks a literal in static memory.
            match refcount.read() {
                0 => {}
                1 => roc_dealloc(refcount.cast(), align_of::<usize>()),
                n => refcount.write(n - 1),
            }
        }
    }
}

/// A list owned by the host, laid out like Roc's `List`. Its elements must not
/// own heap memory, since dropping the list does not drop them.
#[repr(C)]
pub struct RocList<T: Copy> {
    elements: *mut T,
    length: usize,
    capacity_or_alloc_ptr: usize,
}

impl<T: Copy> RocList<T> {
    pub fn as_slice(&self) -> &[T] {
        if self.elements.is_null() {
            return &[];
        }
        unsafe { slice::from_raw_parts(self.elements, self.length) }
    }
}

impl<T: Copy> Drop for RocList<T> {
    fn drop(&mut self) {
        let data = if self.capacity_or_alloc_ptr & SEAMLESS_SLICE_TAG != 0 {
            (self.capacity_or_alloc_ptr & !SEAMLESS_SLICE_TAG) as *mut u8
        } else {
            self.elements.cast::<u8>()
        };
        if data.is_null() {
            return;
        }
        // Roc pads the refcount in front of the elements up to their alignment.
        let alignment = align_of::<T>().max(align_of::<usize>());
        unsafe {
            let refcount = data.cast::<isize>().sub(1);
            // A refcount of 0 marks a literal in static memory.
            match refcount.read() {
                0 => {}
                1 => roc_dealloc(data.sub(alignment).cast(), alignment),
                n => refcount.write(n - 1),
            }
        }
    }
}
