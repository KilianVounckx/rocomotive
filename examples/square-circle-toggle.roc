app [main] { train: platform "../platform/main.roc" }

main = {
    init: Square,
    update: |_shape, event|
        match event {
            Keydown(Space) => Circle
            Keyup(Space) => Square
        },
    render: |shape| shape,
}
