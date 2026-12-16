mod canvas;
mod roc;

use std::cell::RefCell;
use std::ffi::c_void;
use std::f64::consts::TAU;
use std::ptr;
use std::sync::atomic::{AtomicPtr, Ordering};

use roc::{RocList, RocStr};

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
    /// The canvas clamps channels outside 0 to 255 itself.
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

#[repr(u8)]
#[derive(Clone, Copy)]
enum EventKind {
    Key = 0,
    MouseButton = 1,
    MouseMotion = 2,
    Scroll = 3,
    Tick = 4,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
struct HostEvent {
    delta: f64,
    x: f64,
    y: f64,
    character: RocStr,
    code: RocStr,
    alt: bool,
    button: u8,
    ctrl: bool,
    down: bool,
    kind: EventKind,
    meta: bool,
    shift: bool,
}

impl HostEvent {
    fn new(kind: EventKind) -> HostEvent {
        HostEvent {
            delta: 0.0,
            x: 0.0,
            y: 0.0,
            character: RocStr::from_str(""),
            code: RocStr::from_str(""),
            alt: false,
            button: 0,
            ctrl: false,
            down: false,
            kind,
            meta: false,
            shift: false,
        }
    }

    fn with_modifiers(self, shift: bool, ctrl: bool, alt: bool, meta: bool) -> HostEvent {
        HostEvent { shift, ctrl, alt, meta, ..self }
    }

    fn at_canvas_pixel(self, x: f64, y: f64) -> HostEvent {
        HostEvent { x: x - canvas::width() / 2.0, y: canvas::height() / 2.0 - y, ..self }
    }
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
    fn roc_update(boxed_model: *mut c_void, event: HostEvent) -> Frame;
}

static MODEL: AtomicPtr<c_void> = AtomicPtr::new(ptr::null_mut());

thread_local! {
    static TEXT_BUFFER: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) };
}

#[unsafe(no_mangle)]
pub extern "C" fn start() {
    let Start { config, frame } = unsafe { roc_init() };
    let Size { width, height } = config.size;
    canvas::create(config.element_id.as_str(), width as f64, height as f64);
    show(frame);
}

/// `rocomotive.js` writes a key event's strings here before calling `key`.
#[unsafe(no_mangle)]
pub extern "C" fn text_buffer(length: usize) -> *mut u8 {
    TEXT_BUFFER.with_borrow_mut(|buffer| {
        buffer.resize(length, 0);
        buffer.as_mut_ptr()
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn key(code_length: usize, down: bool, shift: bool, ctrl: bool, alt: bool, meta: bool) {
    let (code, character) = TEXT_BUFFER.with_borrow(|buffer| {
        let (code, character) = buffer.split_at(code_length);
        (roc_str_from_utf8(code), roc_str_from_utf8(character))
    });
    handle(HostEvent { code, character, down, ..HostEvent::new(EventKind::Key) }.with_modifiers(shift, ctrl, alt, meta));
}

#[unsafe(no_mangle)]
pub extern "C" fn mouse_button(
    button: u8,
    down: bool,
    x: f64,
    y: f64,
    shift: bool,
    ctrl: bool,
    alt: bool,
    meta: bool,
) {
    let event = HostEvent { button, down, ..HostEvent::new(EventKind::MouseButton) };
    handle(event.at_canvas_pixel(x, y).with_modifiers(shift, ctrl, alt, meta));
}

#[unsafe(no_mangle)]
pub extern "C" fn mouse_motion(x: f64, y: f64) {
    handle(HostEvent::new(EventKind::MouseMotion).at_canvas_pixel(x, y));
}

/// `delta_pixels` follows the browser, where positive scrolls down.
#[unsafe(no_mangle)]
pub extern "C" fn scroll(delta_pixels: f64, x: f64, y: f64, shift: bool, ctrl: bool, alt: bool, meta: bool) {
    let event = HostEvent { delta: -delta_pixels, ..HostEvent::new(EventKind::Scroll) };
    handle(event.at_canvas_pixel(x, y).with_modifiers(shift, ctrl, alt, meta));
}

#[unsafe(no_mangle)]
pub extern "C" fn tick(delta_seconds: f64) {
    handle(HostEvent { delta: delta_seconds, ..HostEvent::new(EventKind::Tick) });
}

fn roc_str_from_utf8(bytes: &[u8]) -> RocStr {
    RocStr::from_str(std::str::from_utf8(bytes).unwrap())
}

fn handle(event: HostEvent) {
    // `roc_update` takes ownership of the model, so the old pointer is
    // swapped out first; it must not be used again.
    let model = MODEL.swap(ptr::null_mut(), Ordering::Relaxed);
    assert!(!model.is_null(), "event before start");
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
