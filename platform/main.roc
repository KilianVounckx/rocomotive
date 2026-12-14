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

Shape : [Circle, Square]

Key : [Space]

Event : [Keydown(Key), Keyup(Key)]

## Roc consumes every argument, so rendering a boxed model would free it. The
## model goes back to the host alongside the shape so it can be updated again.
Frame : { model : Box(Model), shape : Shape }

frame : Model -> Frame
frame = |model| { model: Box.box(model), shape: (main.render)(model) }

Start : { config : Config, frame : Frame }

init_for_host : () -> Start
init_for_host = || { config: main.init.config, frame: frame(main.init.model) }

update_for_host : Box(Model), Event -> Frame
update_for_host = |boxed_model, event| frame((main.update)(Box.unbox(boxed_model), event))
