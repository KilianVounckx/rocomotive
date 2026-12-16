mod js {
    #[link(wasm_import_module = "webgl")]
    unsafe extern "C" {
        pub fn upload_mesh(mesh: u8, vertices: *const f32, float_count: usize);
        pub fn begin_frame(
            view_projection: *const f32,
            ambient_r: f32,
            ambient_g: f32,
            ambient_b: f32,
            lights: *const f32,
            light_count: usize,
        );
        pub fn draw_mesh(mesh: u8, model: *const f32, r: f32, g: f32, b: f32, mirrored: bool);
    }
}

/// Each vertex is a position followed by a normal.
pub fn upload_mesh(mesh: u8, vertices: &[[f32; 6]]) {
    unsafe { js::upload_mesh(mesh, vertices.as_ptr().cast(), vertices.len() * 6) }
}

/// Each light is a direction followed by a color.
pub fn begin_frame(view_projection: &[f32; 16], ambient: [f32; 3], lights: &[[f32; 6]]) {
    let [r, g, b] = ambient;
    unsafe { js::begin_frame(view_projection.as_ptr(), r, g, b, lights.as_ptr().cast(), lights.len()) }
}

pub fn draw_mesh(mesh: u8, model: &[f32; 16], [r, g, b]: [f32; 3], mirrored: bool) {
    unsafe { js::draw_mesh(mesh, model.as_ptr(), r, g, b, mirrored) }
}
