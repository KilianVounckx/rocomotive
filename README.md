# Circle

## Dependencies

- [Rust toolchain](https://rustup.rs) with the `wasm32-unknown-unknown` target
- wasm-pack: `cargo install wasm-pack`
- http-server: `cargo install http-server`

## How to run

```sh
wasm-pack build --target web
http-server -p 8080
```

Open http://localhost:8080/index.html
