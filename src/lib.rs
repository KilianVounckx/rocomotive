mod canvas;
mod roc;

use std::ffi::c_void;
use std::f64::consts::TAU;

const CIRCLE: u8 = 0;
const SQUARE: u8 = 1;

unsafe extern "C" {
    fn roc_init() -> *mut c_void;
    fn roc_render(boxed_model: *mut c_void) -> u8;
}

#[unsafe(no_mangle)]
pub extern "C" fn start() {
    let (w, h) = (canvas::width(), canvas::height());
    fill_background(w, h, "white");
    let shape = unsafe { roc_render(roc_init()) };
    match shape {
        CIRCLE => draw_circle(w / 2.0, h / 2.0, 100.0, "red", "black"),
        SQUARE => draw_square(w / 2.0, h / 2.0, 200.0, "blue"),
        tag => panic!("unknown shape tag {tag}"),
    }
}

fn fill_background(w: f64, h: f64, color: &str) {
    canvas::set_fill_style(color);
    canvas::fill_rect(0.0, 0.0, w, h);
}

fn draw_circle(x: f64, y: f64, radius: f64, fill: &str, border: &str) {
    canvas::begin_path();
    canvas::arc(x, y, radius, 0.0, TAU);
    canvas::set_fill_style(fill);
    canvas::fill();
    canvas::set_stroke_style(border);
    canvas::set_line_width(4.0);
    canvas::stroke();
}

fn draw_square(center_x: f64, center_y: f64, size: f64, fill: &str) {
    canvas::set_fill_style(fill);
    canvas::fill_rect(center_x - size / 2.0, center_y - size / 2.0, size, size);
}
