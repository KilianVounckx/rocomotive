platform ""
    requires {
        [Model : model] for main : {
            init : { model : model, config : Config },
            update : model, Event -> model,
            render : model -> Shape,
        }
    }
    exposes []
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

Config : { elementId : Str, size : { width : U64, height : U64 } }

## Modelled on Haskell's gloss. A circle has diameter 1 and a square has side
## length 1, both centred on the origin; `Scale` stretches a shape along each axis.
Shape := [Circle, Square, Scale(Shape, { x : F64, y : F64 })]

Key : [Space]

Event : [Keydown(Key), Keyup(Key)]

## A shape with its scales multiplied out, so the host does not have to walk
## the recursive `Shape`.
Drawing : { primitive : [Circle, Square], scale : { x : F64, y : F64 } }

flatten : Shape -> Drawing
flatten = |shape|
    match shape {
        Circle => { primitive: Circle, scale: { x: 1.0, y: 1.0 } }
        Square => { primitive: Square, scale: { x: 1.0, y: 1.0 } }
        Scale(inner, by) => {
            drawing = flatten(inner)
            { primitive: drawing.primitive, scale: { x: drawing.scale.x * by.x, y: drawing.scale.y * by.y } }
        }
    }

## Roc consumes every argument, so rendering a boxed model would free it. The
## model goes back to the host alongside the drawing so it can be updated again.
Frame : { model : Box(Model), drawing : Drawing }

frame : Model -> Frame
frame = |model| { model: Box.box(model), drawing: flatten((main.render)(model)) }

Start : { config : Config, frame : Frame }

init_for_host : () -> Start
init_for_host = || { config: main.init.config, frame: frame(main.init.model) }

update_for_host : Box(Model), Event -> Frame
update_for_host = |boxed_model, event| frame((main.update)(Box.unbox(boxed_model), event))
