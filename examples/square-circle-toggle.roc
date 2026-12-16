app [main] { train: platform "../platform/main.roc" }

import train.Color

main = {
    init: {
        model: Square,
        config: { elementId: "app", size: { width: 600, height: 400 } },
    },
    update: |shape, event|
        match event {
            Key({ key: Special(Space), state: Down, .. }) => Circle
            Key({ key: Special(Space), state: Up, .. }) => Square
            _ => shape
        },
    render: |shape|
        Combine(
            [
                Color(Translate(Rotate(Scale(shape, { x: 200.0, y: 100.0 }), 30.0), { x: 100.0, y: 50.0 }), Color.blue),
                Translate(
                    Color(
                        Combine([Scale(Square, { x: 60.0, y: 60.0 }), Color(Scale(Circle, { x: 40.0, y: 40.0 }), Color.red), Blank]),
                        Color.green,
                    ),
                    { x: -180.0, y: -100.0 },
                ),
            ],
        ),
}
