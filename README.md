# Rocomotive

## Dependencies

- [Rust toolchain](https://rustup.rs) with the `wasm32-unknown-unknown` target
- [Roc nightly](https://www.roc-lang.org/install)
- http-server: `cargo install http-server`

## How to run

```sh
cargo build --release
cp target/wasm32-unknown-unknown/release/host.wasm platform/targets/wasm32/host.wasm
roc build --target=wasm32 examples/square-circle-toggle.roc
http-server -p 8080
```

Open http://localhost:8080/index.html
