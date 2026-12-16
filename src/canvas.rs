mod js {
    #[link(wasm_import_module = "canvas")]
    unsafe extern "C" {
        pub fn create(element_id: *const u8, len: usize, width: f64, height: f64, deep: bool);
        pub fn width() -> f64;
        pub fn height() -> f64;
        pub fn set_fill_style(color: *const u8, len: usize);
        pub fn fill_rect(x: f64, y: f64, w: f64, h: f64);
        pub fn begin_path();
        pub fn arc(x: f64, y: f64, radius: f64, start: f64, end: f64);
        pub fn set_transform(a: f64, b: f64, c: f64, d: f64, e: f64, f: f64);
        pub fn reset_transform();
        pub fn fill();
        pub fn rect(x: f64, y: f64, w: f64, h: f64);
        pub fn set_stroke_style(color: *const u8, len: usize);
        pub fn set_line_width(width: f64);
        pub fn stroke();
        pub fn move_to(x: f64, y: f64);
        pub fn line_to(x: f64, y: f64);
        pub fn close_path();
    }
}

/// A deep canvas draws with WebGL instead of the 2D context, and only scenes
/// can be drawn on it.
pub fn create(element_id: &str, width: f64, height: f64, deep: bool) {
    unsafe { js::create(element_id.as_ptr(), element_id.len(), width, height, deep) }
}

pub fn width() -> f64 {
    unsafe { js::width() }
}

pub fn height() -> f64 {
    unsafe { js::height() }
}

pub fn set_fill_style(color: &str) {
    unsafe { js::set_fill_style(color.as_ptr(), color.len()) }
}

pub fn fill_rect(x: f64, y: f64, w: f64, h: f64) {
    unsafe { js::fill_rect(x, y, w, h) }
}

pub fn begin_path() {
    unsafe { js::begin_path() }
}

pub fn arc(x: f64, y: f64, radius: f64, start: f64, end: f64) {
    unsafe { js::arc(x, y, radius, start, end) }
}

pub fn set_transform(a: f64, b: f64, c: f64, d: f64, e: f64, f: f64) {
    unsafe { js::set_transform(a, b, c, d, e, f) }
}

pub fn reset_transform() {
    unsafe { js::reset_transform() }
}

pub fn fill() {
    unsafe { js::fill() }
}

pub fn rect(x: f64, y: f64, w: f64, h: f64) {
    unsafe { js::rect(x, y, w, h) }
}

pub fn set_stroke_style(color: &str) {
    unsafe { js::set_stroke_style(color.as_ptr(), color.len()) }
}

pub fn set_line_width(width: f64) {
    unsafe { js::set_line_width(width) }
}

pub fn stroke() {
    unsafe { js::stroke() }
}

pub fn move_to(x: f64, y: f64) {
    unsafe { js::move_to(x, y) }
}

pub fn line_to(x: f64, y: f64) {
    unsafe { js::line_to(x, y) }
}

pub fn close_path() {
    unsafe { js::close_path() }
}
