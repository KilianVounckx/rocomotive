# Rocomotive

Draw and animate directly in your browser

## Getting started

You need [Roc nightly](https://www.roc-lang.org/install) and any static file server.

### 1. Write the app

Create `main.roc`:

```roc
app [main] { rocomotive: platform "<latest-release>.tar.gz" }

import rocomotive.Color

main = {
	init: {
		model: { rotation: 0 },
		config: { elementId: "app", size: { width: 600, height: 400 } },
	},
	update: |model, event|
		match event {
			Tick({ delta_seconds }) => { rotation: model.rotation + delta_seconds }
			_ => model
		},
	render: |model|
		Square
			|> Scale({ x: 100, y: 100 })
			|> Rotate({ radians: model.rotation })
			|> Color(Color.blue),
}
```

This draws a blue square of 100 by 100 pixels in the middle of the canvas, turning one radian per second.

### 2. Add a web page

Download `rocomotive.js` from the [latest release](<latest-release>) and put it next to `main.roc`. Then create `index.html`:

```html
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <title>My sketch</title>
  </head>
  <body>
    <div id="app"></div>
    <script type="module">
      import { run } from "./rocomotive.js";
      run("main.wasm");
    </script>
  </body>
</html>
```

The canvas is put inside the element whose id matches `elementId` in your config.

### 3. Build and serve

```sh
roc build --target=wasm32 main.roc
```

This creates `main.wasm`. Serve the folder with any static file server, for example:

```sh
python3 -m http.server 8080
```

Then open http://localhost:8080.

## Learn more

- The [documentation](<latest-release-docs>) describes everything the platform offers. Start with `App` for what `main` must be, then `Shape` for what you can draw and `Event` for what you can react to.
- The [examples](examples) folder has complete apps to read and run.

## Acknowledgements

- [gloss](https://hackage.haskell.org/package/gloss), whose API Rocomotive follows.
- [p5.js](https://p5js.org) and [Processing](https://processing.org), which inspired it.
- [The Coding Train](https://thecodingtrain.com), to which the name pays homage.

## Developing Rocomotive

This section is for working on Rocomotive itself.

### Dependencies

- [Rust toolchain](https://rustup.rs) with the `wasm32-unknown-unknown` target
- [Roc nightly](https://www.roc-lang.org/install)
- http-server: `cargo install http-server`

### How to run the example

```sh
cargo build --release
cp target/wasm32-unknown-unknown/release/host.wasm platform/targets/wasm32/host.wasm
roc build --target=wasm32 examples/square-circle-toggle.roc
http-server -p 8080
```

Open http://localhost:8080/index.html
