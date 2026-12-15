app [main] { train: platform "../platform/main.roc" }

main = {
    init: {
        model: Square,
        config: { elementId: "app", size: { width: 600, height: 400 } },
    },
    update: |_shape, event|
        match event {
            Keydown(Space) => Circle
            Keyup(Space) => Square
        },
    render: |shape|
        Combine(
            [
                Translate(Rotate(Scale(shape, { x: 200.0, y: 100.0 }), 30.0), { x: 100.0, y: 50.0 }),
                Translate(
                    Combine([Scale(Square, { x: 60.0, y: 60.0 }), Scale(Circle, { x: 40.0, y: 40.0 }), Blank]),
                    { x: -180.0, y: -100.0 },
                ),
            ],
        ),
}
