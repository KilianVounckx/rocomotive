mod canvas;
mod roc;
mod scene;
mod webgl;

use std::cell::RefCell;
use std::ffi::c_void;
use std::f64::consts::TAU;
use std::ptr;
use std::sync::atomic::{AtomicPtr, Ordering};

use roc::{RocList, RocStr};
use scene::{Camera, DirectionalLight, Mesh, Scene};

/// Only Roc constructs primitives, which Rust cannot see.
#[repr(u8)]
#[derive(Clone, Copy)]
#[allow(dead_code)]
enum Primitive {
    Circle = 0,
    ClosedPolyline = 1,
    OpenPolyline = 2,
    Polygon = 3,
    Square = 4,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Point {
    x: f64,
    y: f64,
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
struct Style {
    fill: Color,
    stroke: Color,
    stroke_weight: f64,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
#[derive(Clone, Copy)]
struct Drawing {
    first_point: u64,
    point_count: u64,
    style: Style,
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
    delta_seconds: f64,
    scroll_x: f64,
    scroll_y: f64,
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
            delta_seconds: 0.0,
            scroll_x: 0.0,
            scroll_y: 0.0,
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

/// Roc orders record fields by alignment, then name.
#[repr(C)]
struct Frame {
    ambient: Color,
    camera: Camera,
    directional_lights: RocList<DirectionalLight>,
    drawings: RocList<Drawing>,
    meshes: RocList<Mesh>,
    model: *mut c_void,
    points: RocList<Point>,
    deep: bool,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
struct Size {
    height: f64,
    width: f64,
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
    canvas::create(config.element_id.as_str(), width, height, frame.deep);
    if frame.deep {
        scene::upload_meshes();
    }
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

/// The deltas follow the browser, where positive `delta_y_pixels` scrolls down.
#[unsafe(no_mangle)]
pub extern "C" fn scroll(
    delta_x_pixels: f64,
    delta_y_pixels: f64,
    x: f64,
    y: f64,
    shift: bool,
    ctrl: bool,
    alt: bool,
    meta: bool,
) {
    let event = HostEvent { scroll_x: delta_x_pixels, scroll_y: -delta_y_pixels, ..HostEvent::new(EventKind::Scroll) };
    handle(event.at_canvas_pixel(x, y).with_modifiers(shift, ctrl, alt, meta));
}

#[unsafe(no_mangle)]
pub extern "C" fn tick(delta_seconds: f64) {
    handle(HostEvent { delta_seconds, ..HostEvent::new(EventKind::Tick) });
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
    if frame.deep {
        scene::draw(Scene {
            meshes: frame.meshes.as_slice(),
            camera: &frame.camera,
            ambient: frame.ambient,
            directional_lights: &frame.directional_lights,
        });
    } else {
        draw(frame.drawings.as_slice(), frame.points.as_slice());
    }
}

fn draw(drawings: &[Drawing], points: &[Point]) {
    let (w, h) = (canvas::width(), canvas::height());
    fill_background(w, h, "white");
    for &Drawing { first_point, point_count, style, transform, primitive } in drawings {
        let polyline = &points[first_point as usize..][..point_count as usize];
        canvas::begin_path();
        set_transform(transform, w, h);
        match primitive {
            Primitive::Circle => canvas::arc(0.0, 0.0, 0.5, 0.0, TAU),
            Primitive::Square => canvas::rect(-0.5, -0.5, 1.0, 1.0),
            Primitive::OpenPolyline => trace_polyline(polyline),
            Primitive::ClosedPolyline | Primitive::Polygon => {
                trace_polyline(polyline);
                canvas::close_path();
            }
        }
        // The path keeps its transformed points, so resetting first makes the
        // stroke weight pixels instead of being scaled with the shape.
        canvas::reset_transform();
        let filled = matches!(primitive, Primitive::Circle | Primitive::Polygon | Primitive::Square);
        paint(style, filled);
    }
}

fn trace_polyline(points: &[Point]) {
    if let Some((first, rest)) = points.split_first() {
        canvas::move_to(first.x, first.y);
        for point in rest {
            canvas::line_to(point.x, point.y);
        }
    }
}

fn paint(Style { fill, stroke, stroke_weight }: Style, filled: bool) {
    if filled {
        canvas::set_fill_style(&fill.css());
        canvas::fill();
    }
    // The canvas ignores a line width of 0, keeping the previous one.
    if stroke_weight > 0.0 {
        canvas::set_stroke_style(&stroke.css());
        canvas::set_line_width(stroke_weight);
        canvas::stroke();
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
