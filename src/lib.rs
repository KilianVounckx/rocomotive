use std::f64::consts::TAU;

use wasm_bindgen::prelude::*;
use web_sys::{CanvasRenderingContext2d, HtmlCanvasElement};

#[wasm_bindgen(start)]
pub fn start() -> Result<(), JsValue> {
    let canvas = find_canvas("canvas")?;
    let ctx = context_2d(&canvas)?;
    let (w, h) = (canvas.width() as f64, canvas.height() as f64);

    fill_background(&ctx, w, h, "white");
    draw_circle(&ctx, w / 4.0, h / 2.0, 100.0, "red", "black")?;
    draw_square(&ctx, 3.0 * w / 4.0, h / 2.0, 200.0, "blue");

    Ok(())
}

fn find_canvas(id: &str) -> Result<HtmlCanvasElement, JsValue> {
    let document = web_sys::window()
        .ok_or("no window")?
        .document()
        .ok_or("no document")?;

    Ok(document
        .get_element_by_id(id)
        .ok_or("no canvas element")?
        .dyn_into()?)
}

fn context_2d(canvas: &HtmlCanvasElement) -> Result<CanvasRenderingContext2d, JsValue> {
    Ok(canvas
        .get_context("2d")?
        .ok_or("no 2d context")?
        .dyn_into()?)
}

fn fill_background(ctx: &CanvasRenderingContext2d, w: f64, h: f64, color: &str) {
    ctx.set_fill_style_str(color);
    ctx.fill_rect(0.0, 0.0, w, h);
}

fn draw_circle(
    ctx: &CanvasRenderingContext2d,
    x: f64,
    y: f64,
    radius: f64,
    fill: &str,
    border: &str,
) -> Result<(), JsValue> {
    ctx.begin_path();
    ctx.arc(x, y, radius, 0.0, TAU)?;
    ctx.set_fill_style_str(fill);
    ctx.fill();
    ctx.set_stroke_style_str(border);
    ctx.set_line_width(4.0);
    ctx.stroke();
    Ok(())
}

fn draw_square(ctx: &CanvasRenderingContext2d, center_x: f64, center_y: f64, size: f64, fill: &str) {
    ctx.set_fill_style_str(fill);
    ctx.fill_rect(center_x - size / 2.0, center_y - size / 2.0, size, size);
}
