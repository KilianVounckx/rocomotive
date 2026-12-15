mod canvas;
mod roc;

use std::ffi::c_void;
use std::f64::consts::TAU;
use std::ptr;
use std::sync::atomic::{AtomicPtr, Ordering};

use roc::{RocList, RocStr};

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

/// The affine map (x, y) -> (a*x + c*y + e, b*x + d*y + f), with y pointing up.
#[repr(C)]
#[derive(Clone, Copy)]
struct Transform {
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    e: f64,
    f: f64,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
#[derive(Clone, Copy)]
struct Color {
    b: f64,
    g: f64,
    r: f64,
}

impl Color {
    /// Channels run from 0 to 1 in Roc; the canvas clamps any outside that.
    fn css(self) -> String {
        format!("rgb({} {} {})", self.r * 255.0, self.g * 255.0, self.b * 255.0)
    }
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
#[derive(Clone, Copy)]
struct Drawing {
    color: Color,
    transform: Transform,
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
    drawings: RocList<Drawing>,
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
    draw(frame.drawings.as_slice());
}

fn draw(drawings: &[Drawing]) {
    let (w, h) = (canvas::width(), canvas::height());
    fill_background(w, h, "white");
    for &Drawing { color, transform, primitive } in drawings {
        set_transform(transform, w, h);
        canvas::set_fill_style(&color.css());
        match primitive {
            Primitive::Circle => draw_circle(),
            Primitive::Square => draw_square(),
        }
        canvas::reset_transform();
    }
}

/// Shapes have their origin at the canvas centre with y pointing up, while the
/// canvas has it in the top-left corner with y pointing down.
fn set_transform(Transform { a, b, c, d, e, f }: Transform, w: f64, h: f64) {
    canvas::set_transform(a, -b, c, -d, e + w / 2.0, h / 2.0 - f);
}

fn fill_background(w: f64, h: f64, color: &str) {
    canvas::set_fill_style(color);
    canvas::fill_rect(0.0, 0.0, w, h);
}

fn draw_circle() {
    canvas::begin_path();
    canvas::arc(0.0, 0.0, 0.5, 0.0, TAU);
    canvas::fill();
}

fn draw_square() {
    canvas::fill_rect(-0.5, -0.5, 1.0, 1.0);
}
