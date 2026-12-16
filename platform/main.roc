platform ""
    requires {
        [Model : model] for main : App(model)
    }
    exposes [App, Camera, Color, Event, Light, Shape, Shape3D, Vector2, Vector3]
    packages {}
    provides { "roc_init": init_for_host, "roc_update": update_for_host }
    hosted {}
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["start", "text_buffer", "key", "mouse_button", "mouse_motion", "scroll", "tick"],
        },
    }

import App
import Camera
import Color
import Event
import HostEvent
import Light
import Matrix
import Shape
import Shape3D
import Vector2
import Vector3

## Named after the arguments of the canvas's `setTransform`.
Transform : { a : F64, b : F64, c : F64, d : F64, e : F64, f : F64 }

identity : Transform
identity = { a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: 0.0, f: 0.0 }

compose : Transform, Transform -> Transform
compose = |outer, inner| {
    a: outer.a * inner.a + outer.c * inner.b,
    b: outer.b * inner.a + outer.d * inner.b,
    c: outer.a * inner.c + outer.c * inner.d,
    d: outer.b * inner.c + outer.d * inner.d,
    e: outer.a * inner.e + outer.c * inner.f + outer.e,
    f: outer.b * inner.e + outer.d * inner.f + outer.f,
}

## Flat, so the host never has to walk the recursive `Shape`.
Drawing : {
    primitive : [Circle, Square, Polyline(List(Vector2), [ConnectEnds, OpenEnds]), Polygon(List(Vector2))],
    style : Style,
    transform : Transform,
}

Style : { fill : Color, stroke : Color, stroke_weight : F64 }

## The weight stays unset until a `StrokeWeight`, so each primitive can pick its own default.
InheritedStyle : { fill : Color, stroke : Color, stroke_weight : [Unset, Set(F64)] }

default_style : InheritedStyle
default_style = { fill: Color.black, stroke: Color.black, stroke_weight: Unset }

drawn_with_default_weight : InheritedStyle, F64 -> Style
drawn_with_default_weight = |{ fill, stroke, stroke_weight }, default_weight| {
    fill,
    stroke,
    stroke_weight: match stroke_weight {
        Unset => default_weight
        Set(weight) => weight
    },
}

flatten : Shape, InheritedStyle -> List(Drawing)
flatten = |shape, style|
    match shape {
        Blank => []
        Circle => [{ primitive: Circle, style: drawn_with_default_weight(style, 0.0), transform: identity }]
        Square => [{ primitive: Square, style: drawn_with_default_weight(style, 0.0), transform: identity }]
        Polyline(points, ends) => [{ primitive: Polyline(points, ends), style: drawn_with_default_weight(style, 1.0), transform: identity }]
        Polygon(points) => [{ primitive: Polygon(points), style: drawn_with_default_weight(style, 0.0), transform: identity }]
        Scale(inner, by) => transformed(inner, style, { a: by.x, b: 0.0, c: 0.0, d: by.y, e: 0.0, f: 0.0 })
        Translate(inner, by) => transformed(inner, style, { a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: by.x, f: by.y })
        Rotate(inner, { radians }) => {
            cos = F64.cos(radians)
            sin = F64.sin(radians)
            transformed(inner, style, { a: cos, b: sin, c: -sin, d: cos, e: 0.0, f: 0.0 })
        }
        Combine(shapes) => List.join_map(shapes, |inner| flatten(inner, style))
        Color(inner, fill) => flatten(inner, { ..style, fill })
        Stroke(inner, stroke) => flatten(inner, { ..style, stroke })
        StrokeWeight(inner, weight) => flatten(inner, { ..style, stroke_weight: Set(weight) })
    }

transformed : Shape, InheritedStyle, Transform -> List(Drawing)
transformed = |shape, style, outer|
    List.map(
        flatten(shape, style),
        |drawing| { ..drawing, transform: compose(outer, drawing.transform) },
    )

## Roc consumes every argument, so rendering a boxed model would free it. The
## model goes back to the host alongside the drawings so it can be updated again.
##
## One record carries both modes, because the host cannot read Roc tag unions
## with payloads. The fields of the other mode are left empty.
Frame : {
    model : Box(Model),
    deep : Bool,
    drawings : List(HostDrawing),
    points : List(Vector2),
    meshes : List(HostMesh),
    camera : HostCamera,
    ambient : Color,
    directional_lights : List(HostDirectionalLight),
}

HostMesh : { primitive : [Cube, Plane, Sphere], color : Color, transform : Matrix }

## The default eye depends on the canvas height, which only the host knows.
HostCamera : { orthographic : Bool, fov : F64, has_eye : Bool, eye : Vector3, target : Vector3, up : Vector3 }

HostDirectionalLight : { color : Color, direction : Vector3 }

flatten_3d : Shape3D, Color -> List(HostMesh)
flatten_3d = |shape, color|
    match shape {
        Blank => []
        Sphere => [{ primitive: Sphere, color, transform: Matrix.identity }]
        Cube => [{ primitive: Cube, color, transform: Matrix.identity }]
        Plane => [{ primitive: Plane, color, transform: Matrix.identity }]
        Scale(inner, by) => transformed_3d(inner, color, Matrix.scale(by))
        Translate(inner, by) => transformed_3d(inner, color, Matrix.translate(by))
        Rotate(inner, rotation) => transformed_3d(inner, color, Matrix.rotate(rotation))
        Combine(shapes) => List.join_map(shapes, |inner| flatten_3d(inner, color))
        Color(inner, inner_color) => flatten_3d(inner, inner_color)
    }

transformed_3d : Shape3D, Color, Matrix -> List(HostMesh)
transformed_3d = |shape, color, outer|
    List.map(
        flatten_3d(shape, color),
        |mesh| { ..mesh, transform: Matrix.compose(outer, mesh.transform) },
    )

host_camera : Camera -> HostCamera
host_camera = |camera| {
    { projection, eye, target, up } = Camera.parts(camera)
    { orthographic, fov } = match projection {
        Perspective({ fov: field_of_view }) => { orthographic: Bool.False, fov: field_of_view }
        Orthographic => { orthographic: Bool.True, fov: 0 }
    }
    match eye {
        Default => { orthographic, fov, has_eye: Bool.False, eye: Vector3.zero, target, up }
        At(position) => { orthographic, fov, has_eye: Bool.True, eye: position, target, up }
    }
}

total_ambient : List(Light) -> Color
total_ambient = |lights|
    List.fold(
        lights,
        Color.black,
        |sum, light|
            match light {
                Ambient(color) => sum + color
                Directional(_) => sum
            },
    )

directional_lights : List(Light) -> List(HostDirectionalLight)
directional_lights = |lights|
    List.join_map(
        lights,
        |light|
            match light {
                Ambient(_) => []
                Directional(directional) => [directional]
            },
    )

## Every polyline's points go into one shared list, because the host cannot
## free lists nested inside the drawings.
HostDrawing : {
    primitive : [Circle, ClosedPolyline, OpenPolyline, Polygon, Square],
    first_point : U64,
    point_count : U64,
    style : Style,
    transform : Transform,
}

frame : Model -> Frame
frame = |model| {
    empty = {
        model: Box.box(model),
        deep: Bool.False,
        drawings: [],
        points: [],
        meshes: [],
        camera: host_camera(Camera.orthographic),
        ambient: Color.black,
        directional_lights: [],
    }
    match main.render {
        Flat(render) => {
            { drawings, points } = for_host(flatten(render(model), default_style))
            { ..empty, drawings, points }
        }
        Deep(render) => {
            { shape, camera, lighting } = render(model)
            {
                ..empty,
                deep: Bool.True,
                meshes: flatten_3d(shape, Color.black),
                camera: host_camera(camera),
                ambient: total_ambient(lighting),
                directional_lights: directional_lights(lighting),
            }
        }
    }
}

for_host : List(Drawing) -> { drawings : List(HostDrawing), points : List(Vector2) }
for_host = |drawings|
    List.fold(
        drawings,
        { drawings: [], points: [] },
        |host, drawing| {
            { primitive, points } = match drawing.primitive {
                Circle => { primitive: Circle, points: [] }
                Square => { primitive: Square, points: [] }
                Polyline(polyline_points, ConnectEnds) => { primitive: ClosedPolyline, points: polyline_points }
                Polyline(polyline_points, OpenEnds) => { primitive: OpenPolyline, points: polyline_points }
                Polygon(polygon_points) => { primitive: Polygon, points: polygon_points }
            }
            host_drawing = {
                primitive,
                first_point: List.len(host.points),
                point_count: List.len(points),
                style: drawing.style,
                transform: drawing.transform,
            }
            { drawings: List.append(host.drawings, host_drawing), points: List.concat(host.points, points) }
        },
    )

Start : { config : App.Config, frame : Frame }

init_for_host : () -> Start
init_for_host = || { config: main.init.config, frame: frame(main.init.model) }

update_for_host : Box(Model), HostEvent -> Frame
update_for_host = |boxed_model, host_event| frame((main.update)(Box.unbox(boxed_model), HostEvent.to_event(host_event)))
