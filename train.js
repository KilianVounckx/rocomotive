// Must match the key codes in src/lib.rs.
const keyCodes = { Space: 0 };

export async function run(wasmUrl) {
  let memory, canvas, ctx;
  const text = (ptr, len) =>
    new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, len));

  const imports = {
    canvas: {
      create: (idPtr, idLen, width, height) => {
        const elementId = text(idPtr, idLen);
        const container = document.getElementById(elementId);
        if (container === null) {
          throw new Error(`Train: no element with id "${elementId}" to put the canvas in`);
        }
        canvas = document.createElement("canvas");
        canvas.width = width;
        canvas.height = height;
        container.append(canvas);
        ctx = canvas.getContext("2d");
      },
      width: () => canvas.width,
      height: () => canvas.height,
      set_fill_style: (ptr, len) => (ctx.fillStyle = text(ptr, len)),
      set_stroke_style: (ptr, len) => (ctx.strokeStyle = text(ptr, len)),
      set_line_width: (width) => (ctx.lineWidth = width),
      fill_rect: (x, y, w, h) => ctx.fillRect(x, y, w, h),
      begin_path: () => ctx.beginPath(),
      arc: (x, y, radius, start, end) => ctx.arc(x, y, radius, start, end),
      set_transform: (a, b, c, d, e, f) => ctx.setTransform(a, b, c, d, e, f),
      reset_transform: () => ctx.resetTransform(),
      fill: () => ctx.fill(),
      stroke: () => ctx.stroke(),
    },
    console: {
      error: (ptr, len) => console.error(text(ptr, len)),
    },
  };

  const { instance } = await WebAssembly.instantiateStreaming(fetch(wasmUrl), imports);
  memory = instance.exports.memory;
  instance.exports.start();

  const forwardKey = (handler) => (event) => {
    const key = keyCodes[event.code];
    if (key === undefined || event.repeat) return;
    event.preventDefault();
    handler(key);
  };

  window.addEventListener("keydown", forwardKey(instance.exports.keydown));
  window.addEventListener("keyup", forwardKey(instance.exports.keyup));
}
