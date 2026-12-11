platform ""
    requires { main : () -> [Circle, Square] }
    exposes []
    packages {}
    provides { "roc_main": main_for_host }
    hosted {}
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["start"],
        },
    }

main_for_host : () -> [Circle, Square]
main_for_host = main
