platform ""
    requires {
        [Model : model] for main : {
            init : { model : model, config : Config },
            update : model, Event -> model,
            render : model -> Shape,
        }
    }
    exposes [Color, Event]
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

import Color
import Event
import HostEvent

Config : { elementId : Str, size : { width : U64, height : U64 } }

Shape := [
    Blank,
    Circle,
    Square,
    Scale(Shape, { x : F64, y : F64 }),
    Translate(Shape, { x : F64, y : F64 }),
    Rotate(Shape, F64),
    Combine(List(Shape)),
    Color(Shape, Color),
]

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
Drawing : { primitive : [Circle, Square], color : Color, transform : Transform }

default_color : Color
default_color = Color.black

flatten : Shape, Color -> List(Drawing)
flatten = |shape, inherited_color|
    match shape {
        Blank => []
        Circle => [{ primitive: Circle, color: inherited_color, transform: identity }]
        Square => [{ primitive: Square, color: inherited_color, transform: identity }]
        Scale(inner, by) => transformed(inner, inherited_color, { a: by.x, b: 0.0, c: 0.0, d: by.y, e: 0.0, f: 0.0 })
        Translate(inner, by) => transformed(inner, inherited_color, { a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: by.x, f: by.y })
        Rotate(inner, degrees) => {
            radians = degrees * F64.pi / 180.0
            cos = F64.cos(radians)
            sin = F64.sin(radians)
            transformed(inner, inherited_color, { a: cos, b: -sin, c: sin, d: cos, e: 0.0, f: 0.0 })
        }
        Combine(shapes) => List.join_map(shapes, |inner| flatten(inner, inherited_color))
        Color(inner, color) => flatten(inner, color)
    }

transformed : Shape, Color, Transform -> List(Drawing)
transformed = |shape, color, outer|
    List.map(
        flatten(shape, color),
        |drawing| { primitive: drawing.primitive, color: drawing.color, transform: compose(outer, drawing.transform) },
    )

## Roc consumes every argument, so rendering a boxed model would free it. The
## model goes back to the host alongside the drawings so it can be updated again.
Frame : { model : Box(Model), drawings : List(Drawing) }

frame : Model -> Frame
frame = |model| { model: Box.box(model), drawings: flatten((main.render)(model), default_color) }

Start : { config : Config, frame : Frame }

init_for_host : () -> Start
init_for_host = || { config: main.init.config, frame: frame(main.init.model) }

update_for_host : Box(Model), HostEvent -> Frame
update_for_host = |boxed_model, host_event| frame((main.update)(Box.unbox(boxed_model), HostEvent.to_event(host_event)))
