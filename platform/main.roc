platform ""
    requires {
        [Model : model] for main : {
            init : { model : model, config : Config },
            update : model, Event -> model,
            render : model -> Shape,
        }
    }
    exposes [Color]
    packages {}
    provides { "roc_init": init_for_host, "roc_update": update_for_host }
    hosted {}
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["start", "keydown", "keyup"],
        },
    }

import Color

Config : { elementId : Str, size : { width : U64, height : U64 } }

## Modelled on Haskell's gloss. Shapes start at the origin, the centre of the
## canvas, with y pointing up. A circle has diameter 1 and a square has side
## length 1. `Rotate` turns a shape clockwise by a number of degrees. `Blank`
## draws nothing, and `Combine` draws its shapes in order, later ones on top.
## Shapes are black unless coloured, and the innermost `Color` wins.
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

Key : [Space]

Event : [Keydown(Key), Keyup(Key)]

## The affine map (x, y) -> (a*x + c*y + e, b*x + d*y + f), in the order the
## canvas's `setTransform` takes it.
Transform : { a : F64, b : F64, c : F64, d : F64, e : F64, f : F64 }

identity : Transform
identity = { a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: 0.0, f: 0.0 }

## The transform that applies `inner` first, then `outer`.
compose : Transform, Transform -> Transform
compose = |outer, inner| {
    a: outer.a * inner.a + outer.c * inner.b,
    b: outer.b * inner.a + outer.d * inner.b,
    c: outer.a * inner.c + outer.c * inner.d,
    d: outer.b * inner.c + outer.d * inner.d,
    e: outer.a * inner.e + outer.c * inner.f + outer.e,
    f: outer.b * inner.e + outer.d * inner.f + outer.f,
}

## A primitive with its colour and transforms worked out, so the host does not
## have to walk the recursive `Shape`.
Drawing : { primitive : [Circle, Square], color : Color, transform : Transform }

## `color` is the colour set by the nearest enclosing `Color`.
flatten : Shape, Color -> List(Drawing)
flatten = |shape, color|
    match shape {
        Blank => []
        Circle => [{ primitive: Circle, color, transform: identity }]
        Square => [{ primitive: Square, color, transform: identity }]
        Scale(inner, by) => transformed(inner, color, { a: by.x, b: 0.0, c: 0.0, d: by.y, e: 0.0, f: 0.0 })
        Translate(inner, by) => transformed(inner, color, { a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: by.x, f: by.y })
        Rotate(inner, degrees) => {
            radians = degrees * F64.pi / 180.0
            cos = F64.cos(radians)
            sin = F64.sin(radians)
            transformed(inner, color, { a: cos, b: -sin, c: sin, d: cos, e: 0.0, f: 0.0 })
        }
        Combine(shapes) => List.join_map(shapes, |inner| flatten(inner, color))
        Color(inner, inner_color) => flatten(inner, inner_color)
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
frame = |model| { model: Box.box(model), drawings: flatten((main.render)(model), Color.black) }

Start : { config : Config, frame : Frame }

init_for_host : () -> Start
init_for_host = || { config: main.init.config, frame: frame(main.init.model) }

update_for_host : Box(Model), Event -> Frame
update_for_host = |boxed_model, event| frame((main.update)(Box.unbox(boxed_model), event))
