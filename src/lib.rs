mod canvas;
mod roc;

use std::ffi::c_void;
use std::f64::consts::TAU;
use std::ptr;
use std::sync::atomic::{AtomicPtr, Ordering};

use roc::RocStr;

/// Key codes shared with `index.html`.
const KEY_SPACE: u32 = 0;

/// Only Roc constructs primitives, which Rust cannot see.
#[repr(u8)]
#[derive(Clone, Copy)]
#[allow(dead_code)]
enum Primitive {
    Circle = 0,
    Square = 1,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Scale {
    x: f64,
    y: f64,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
struct Drawing {
    scale: Scale,
    primitive: Primitive,
}

/// `Key` is `[Space]`, which carries no data, so only the tag crosses over.
#[repr(u8)]
#[derive(Clone, Copy)]
enum Event {
    Keydown = 0,
    Keyup = 1,
}

#[repr(C)]
struct Frame {
    drawing: Drawing,
    model: *mut c_void,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
struct Size {
    height: u64,
    width: u64,
}

#[repr(C)]
struct Config {
    size: Size,
    element_id: RocStr,
}

#[repr(C)]
struct Start {
    config: Config,
    frame: Frame,
}

unsafe extern "C" {
    fn roc_init() -> Start;
    fn roc_update(boxed_model: *mut c_void, event: Event) -> Frame;
}

static MODEL: AtomicPtr<c_void> = AtomicPtr::new(ptr::null_mut());

#[unsafe(no_mangle)]
pub extern "C" fn start() {
    let Start { config, frame } = unsafe { roc_init() };
    let Size { width, height } = config.size;
    canvas::create(config.element_id.as_str(), width as f64, height as f64);
    show(frame);
}

#[unsafe(no_mangle)]
pub extern "C" fn keydown(key: u32) {
    handle_key(key, Event::Keydown);
}

#[unsafe(no_mangle)]
pub extern "C" fn keyup(key: u32) {
    handle_key(key, Event::Keyup);
}

fn handle_key(key: u32, event: Event) {
    assert_eq!(key, KEY_SPACE, "unknown key code {key}");
    // `roc_update` takes ownership of the model, so the old pointer is
    // swapped out first; it must not be used again.
    let model = MODEL.swap(ptr::null_mut(), Ordering::Relaxed);
    assert!(!model.is_null(), "key event before start");
    show(unsafe { roc_update(model, event) });
}

fn show(frame: Frame) {
    MODEL.store(frame.model, Ordering::Relaxed);
    draw(frame.drawing);
}

/// Primitives have unit size and are centred on the canvas.
fn draw(Drawing { scale, primitive }: Drawing) {
    let (w, h) = (canvas::width(), canvas::height());
    fill_background(w, h, "white");
    match primitive {
        Primitive::Circle => draw_circle(w / 2.0, h / 2.0, scale, "red", "black"),
        Primitive::Square => draw_square(w / 2.0, h / 2.0, scale, "blue"),
    }
}

fn fill_background(w: f64, h: f64, color: &str) {
    canvas::set_fill_style(color);
    canvas::fill_rect(0.0, 0.0, w, h);
}

fn draw_circle(x: f64, y: f64, scale: Scale, fill: &str, border: &str) {
    canvas::begin_path();
    canvas::ellipse(x, y, scale.x.abs() / 2.0, scale.y.abs() / 2.0, 0.0, 0.0, TAU);
    canvas::set_fill_style(fill);
    canvas::fill();
    canvas::set_stroke_style(border);
    canvas::set_line_width(4.0);
    canvas::stroke();
}

fn draw_square(center_x: f64, center_y: f64, scale: Scale, fill: &str) {
    canvas::set_fill_style(fill);
    canvas::fill_rect(center_x - scale.x / 2.0, center_y - scale.y / 2.0, scale.x, scale.y);
}
