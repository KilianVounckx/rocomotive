app [main] { train: platform "../platform/main.roc" }

main = {
    init: Square,
    render: |shape| shape,
}
