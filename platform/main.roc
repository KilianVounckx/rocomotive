platform ""
    requires {
        [Model : model] for main : {
            init : model,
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

Shape : [Circle, Square]

Key : [Space]

Event : [Keydown(Key), Keyup(Key)]

## Roc consumes every argument, so rendering a boxed model would free it. The
## model goes back to the host alongside the shape so it can be updated again.
Frame : { model : Box(Model), shape : Shape }

frame : Model -> Frame
frame = |model| { model: Box.box(model), shape: (main.render)(model) }

init_for_host : () -> Frame
init_for_host = || frame(main.init)

update_for_host : Box(Model), Event -> Frame
update_for_host = |boxed_model, event| frame((main.update)(Box.unbox(boxed_model), event))
