use std::f64::consts::{FRAC_PI_3, PI, TAU};

use crate::roc::RocList;
use crate::{Color, canvas, webgl};

/// The shader has room for this many directional lights.
const MAX_DIRECTIONAL_LIGHTS: usize = 8;
const SPHERE_SEGMENTS: usize = 24;
const SPHERE_RINGS: usize = 16;
const NEAR_FRACTION: f64 = 0.1;
const FAR_FACTOR: f64 = 10.0;

/// Only Roc constructs meshes, which Rust cannot see.
#[repr(u8)]
#[derive(Clone, Copy)]
#[allow(dead_code)]
pub enum Primitive {
    Cube = 0,
    Plane = 1,
    Sphere = 2,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub struct Vector3 {
    x: f64,
    y: f64,
    z: f64,
}

/// An affine transform, row by row, without the constant bottom row.
#[repr(C)]
#[derive(Clone, Copy)]
pub struct Matrix([[f64; 4]; 3]);

/// Roc orders record fields by alignment, then name.
#[repr(C)]
#[derive(Clone, Copy)]
pub struct Mesh {
    color: Color,
    transform: Matrix,
    primitive: Primitive,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
pub struct Camera {
    eye: Vector3,
    fov: f64,
    target: Vector3,
    up: Vector3,
    has_eye: bool,
    orthographic: bool,
}

/// Roc orders record fields by alignment, then name.
#[repr(C)]
#[derive(Clone, Copy)]
pub struct DirectionalLight {
    color: Color,
    direction: Vector3,
}

pub struct Scene<'a> {
    pub meshes: &'a [Mesh],
    pub camera: &'a Camera,
    pub ambient: Color,
    pub directional_lights: &'a RocList<DirectionalLight>,
}

pub fn upload_meshes() {
    webgl::upload_mesh(Primitive::Cube as u8, &cube());
    webgl::upload_mesh(Primitive::Plane as u8, &plane());
    webgl::upload_mesh(Primitive::Sphere as u8, &sphere());
}

pub fn draw(Scene { meshes, camera, ambient, directional_lights }: Scene) {
    let lights: Vec<[f32; 6]> = directional_lights
        .as_slice()
        .iter()
        .take(MAX_DIRECTIONAL_LIGHTS)
        .map(|DirectionalLight { color, direction }| {
            let [r, g, b] = rgb(*color);
            [direction.x as f32, direction.y as f32, direction.z as f32, r, g, b]
        })
        .collect();
    webgl::begin_frame(&view_projection(camera), rgb(ambient), &lights);
    for &Mesh { color, transform, primitive } in meshes {
        let Matrix(rows) = transform;
        webgl::draw_mesh(primitive as u8, &column_major(&rows), rgb(color), determinant(transform) < 0.0);
    }
}

fn rgb(Color { r, g, b }: Color) -> [f32; 3] {
    [r as f32, g as f32, b as f32]
}

/// Mirroring flips which side of each triangle faces the camera.
fn determinant(Matrix(m): Matrix) -> f64 {
    m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1]) - m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0])
        + m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])
}

/// Missing rows are the bottom row of an affine transform.
fn column_major(rows: &[[f64; 4]]) -> [f32; 16] {
    let mut columns = [0.0; 16];
    columns[15] = 1.0;
    for (row, values) in rows.iter().enumerate() {
        for (column, value) in values.iter().enumerate() {
            columns[column * 4 + row] = *value as f32;
        }
    }
    columns
}

type Matrix4 = [[f64; 4]; 4];

fn view_projection(camera: &Camera) -> [f32; 16] {
    let (w, h) = (canvas::width(), canvas::height());
    let fov = if camera.orthographic { FRAC_PI_3 } else { camera.fov };
    let target = camera.target;
    let eye = if camera.has_eye {
        camera.eye
    } else {
        let one_pixel_per_unit_at_target = h / 2.0 / (fov / 2.0).tan();
        Vector3 { z: target.z + one_pixel_per_unit_at_target, ..target }
    };
    let distance = length(minus(eye, target));
    let (near, far) = (distance * NEAR_FRACTION, distance * FAR_FACTOR);
    let projection = if camera.orthographic {
        orthographic(w, h, near, far)
    } else {
        perspective(fov, w / h, near, far)
    };
    column_major(&multiply(projection, look_at(eye, target, camera.up)))
}

fn perspective(fov: f64, aspect: f64, near: f64, far: f64) -> Matrix4 {
    let f = 1.0 / (fov / 2.0).tan();
    [
        [f / aspect, 0.0, 0.0, 0.0],
        [0.0, f, 0.0, 0.0],
        [0.0, 0.0, (far + near) / (near - far), 2.0 * far * near / (near - far)],
        [0.0, 0.0, -1.0, 0.0],
    ]
}

fn orthographic(w: f64, h: f64, near: f64, far: f64) -> Matrix4 {
    [
        [2.0 / w, 0.0, 0.0, 0.0],
        [0.0, 2.0 / h, 0.0, 0.0],
        [0.0, 0.0, -2.0 / (far - near), -(far + near) / (far - near)],
        [0.0, 0.0, 0.0, 1.0],
    ]
}

fn look_at(eye: Vector3, target: Vector3, up: Vector3) -> Matrix4 {
    let backward = normalize(minus(eye, target));
    // Looking straight along `up`, it gives no direction for the camera's right,
    // so it falls back to the world's.
    let right = match normalize(cross(up, backward)) {
        right if right.x.is_finite() => right,
        _ => Vector3 { x: 1.0, y: 0.0, z: 0.0 },
    };
    let camera_up = cross(backward, right);
    [
        [right.x, right.y, right.z, -dot(right, eye)],
        [camera_up.x, camera_up.y, camera_up.z, -dot(camera_up, eye)],
        [backward.x, backward.y, backward.z, -dot(backward, eye)],
        [0.0, 0.0, 0.0, 1.0],
    ]
}

fn multiply(l: Matrix4, r: Matrix4) -> Matrix4 {
    let mut product = [[0.0; 4]; 4];
    for (row, values) in product.iter_mut().enumerate() {
        for (column, value) in values.iter_mut().enumerate() {
            *value = (0..4).map(|k| l[row][k] * r[k][column]).sum();
        }
    }
    product
}

fn minus(l: Vector3, r: Vector3) -> Vector3 {
    Vector3 { x: l.x - r.x, y: l.y - r.y, z: l.z - r.z }
}

fn dot(l: Vector3, r: Vector3) -> f64 {
    l.x * r.x + l.y * r.y + l.z * r.z
}

fn cross(l: Vector3, r: Vector3) -> Vector3 {
    Vector3 { x: l.y * r.z - l.z * r.y, y: l.z * r.x - l.x * r.z, z: l.x * r.y - l.y * r.x }
}

fn length(v: Vector3) -> f64 {
    dot(v, v).sqrt()
}

fn normalize(v: Vector3) -> Vector3 {
    let l = length(v);
    Vector3 { x: v.x / l, y: v.y / l, z: v.z / l }
}

type Vertex = [f32; 6];

fn vertex(position: [f32; 3], normal: [f32; 3]) -> Vertex {
    let [x, y, z] = position;
    let [nx, ny, nz] = normal;
    [x, y, z, nx, ny, nz]
}

/// `u` cross `v` must be `normal`, so the triangles wind counterclockwise seen
/// from the front.
fn square(normal: [f32; 3], u: [f32; 3], v: [f32; 3], on_cube_face: bool) -> [Vertex; 6] {
    let centre = if on_cube_face { normal.map(|n| n / 2.0) } else { [0.0; 3] };
    let corner = |su: f32, sv: f32| -> [f32; 3] {
        [0, 1, 2].map(|i| centre[i] + su * u[i] / 2.0 + sv * v[i] / 2.0)
    };
    let [a, b, c, d] = [corner(-1.0, -1.0), corner(1.0, -1.0), corner(1.0, 1.0), corner(-1.0, 1.0)];
    [a, b, c, a, c, d].map(|position| vertex(position, normal))
}

const X: [f32; 3] = [1.0, 0.0, 0.0];
const Y: [f32; 3] = [0.0, 1.0, 0.0];
const Z: [f32; 3] = [0.0, 0.0, 1.0];

fn negated(v: [f32; 3]) -> [f32; 3] {
    v.map(|c| -c)
}

fn cube() -> Vec<Vertex> {
    [
        (X, Y, Z),
        (negated(X), Z, Y),
        (Y, Z, X),
        (negated(Y), X, Z),
        (Z, X, Y),
        (negated(Z), Y, X),
    ]
    .into_iter()
    .flat_map(|(normal, u, v)| square(normal, u, v, true))
    .collect()
}

fn plane() -> Vec<Vertex> {
    square(Y, Z, X, false).to_vec()
}

fn sphere() -> Vec<Vertex> {
    let point = |ring: usize, segment: usize| -> [f32; 3] {
        let theta = PI * ring as f64 / SPHERE_RINGS as f64;
        let phi = TAU * segment as f64 / SPHERE_SEGMENTS as f64;
        [theta.sin() * phi.cos(), theta.cos(), theta.sin() * phi.sin()].map(|c| c as f32)
    };
    let on_surface = |normal: [f32; 3]| vertex(normal.map(|c| c / 2.0), normal);
    let mut vertices = Vec::with_capacity(SPHERE_RINGS * SPHERE_SEGMENTS * 6);
    for ring in 0..SPHERE_RINGS {
        for segment in 0..SPHERE_SEGMENTS {
            let a = point(ring, segment);
            let b = point(ring + 1, segment);
            let c = point(ring + 1, segment + 1);
            let d = point(ring, segment + 1);
            vertices.extend([a, c, b, a, d, c].map(on_surface));
        }
    }
    vertices
}
