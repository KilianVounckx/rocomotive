platform ""
    requires {
        [Model : model] for main : {
            init : model,
            render : model -> [Circle, Square],
        }
    }
    exposes []
    packages {}
    provides { "roc_init": init_for_host, "roc_render": render_for_host }
    hosted {}
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["start"],
        },
    }

init_for_host : () -> Box(Model)
init_for_host = || Box.box(main.init)

render_for_host : Box(Model) -> [Circle, Square]
render_for_host = |boxed_model| (main.render)(Box.unbox(boxed_model))
