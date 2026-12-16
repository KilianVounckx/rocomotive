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
const STATIC_REFCOUNT: isize = 0;
const UNIQUE_REFCOUNT: isize = 1;
const INLINE_LENGTH_MASK: u8 = 0b0111_1111;
const INLINE_FLAG: u8 = !INLINE_LENGTH_MASK;
const CAPACITY_SHIFT: u32 = 1;

#[repr(C)]
pub struct RocStr {
    bytes: *mut u8,
    capacity_or_alloc_ptr: usize,
    length: usize,
}

impl RocStr {
    pub fn from_str(text: &str) -> RocStr {
        if text.len() < size_of::<Self>() {
            Self::inline(text)
        } else {
            Self::allocated(text)
        }
    }

    fn inline(text: &str) -> RocStr {
        let mut raw = [0u8; size_of::<Self>()];
        raw[..text.len()].copy_from_slice(text.as_bytes());
        raw[size_of::<Self>() - 1] = text.len() as u8 | INLINE_FLAG;
        unsafe { std::mem::transmute(raw) }
    }

    fn allocated(text: &str) -> RocStr {
        let length = text.len();
        unsafe {
            let refcount = roc_alloc(size_of::<isize>() + length, align_of::<isize>()).cast::<isize>();
            refcount.write(UNIQUE_REFCOUNT);
            let bytes = refcount.add(1).cast::<u8>();
            bytes.copy_from_nonoverlapping(text.as_ptr(), length);
            RocStr { bytes, capacity_or_alloc_ptr: length << CAPACITY_SHIFT, length }
        }
    }

    fn is_stored_inline(&self) -> bool {
        self.length & SMALL_STR_BIT != 0
    }

    pub fn as_str(&self) -> &str {
        let (ptr, len) = if self.is_stored_inline() {
            let ptr = (self as *const Self).cast::<u8>();
            let inline_length_byte = unsafe { ptr.add(size_of::<Self>() - 1).read() };
            (ptr, (inline_length_byte & INLINE_LENGTH_MASK) as usize)
        } else {
            (self.bytes.cast_const(), self.length)
        };
        str::from_utf8(unsafe { slice::from_raw_parts(ptr, len) }).unwrap()
    }
}

impl Drop for RocStr {
    fn drop(&mut self) {
        if self.is_stored_inline() {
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
            match refcount.read() {
                STATIC_REFCOUNT => {}
                UNIQUE_REFCOUNT => roc_dealloc(refcount.cast(), align_of::<usize>()),
                n => refcount.write(n - 1),
            }
        }
    }
}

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
            match refcount.read() {
                STATIC_REFCOUNT => {}
                UNIQUE_REFCOUNT => roc_dealloc(data.sub(alignment).cast(), alignment),
                n => refcount.write(n - 1),
            }
        }
    }
}
