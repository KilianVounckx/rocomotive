const pageScrollingKeys = new Set([
  "Space",
  "ArrowUp",
  "ArrowDown",
  "ArrowLeft",
  "ArrowRight",
  "PageUp",
  "PageDown",
  "Home",
  "End",
]);
const lineHeightPixels = 16;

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
          throw new Error(`Rocomotive: no element with id "${elementId}" to put the canvas in`);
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
      fill_rect: (x, y, w, h) => ctx.fillRect(x, y, w, h),
      begin_path: () => ctx.beginPath(),
      arc: (x, y, radius, start, end) => ctx.arc(x, y, radius, start, end),
      set_transform: (a, b, c, d, e, f) => ctx.setTransform(a, b, c, d, e, f),
      reset_transform: () => ctx.resetTransform(),
      fill: () => ctx.fill(),
      rect: (x, y, w, h) => ctx.rect(x, y, w, h),
      set_stroke_style: (ptr, len) => (ctx.strokeStyle = text(ptr, len)),
      set_line_width: (width) => (ctx.lineWidth = width),
      stroke: () => ctx.stroke(),
      move_to: (x, y) => ctx.moveTo(x, y),
      line_to: (x, y) => ctx.lineTo(x, y),
      close_path: () => ctx.closePath(),
    },
    console: {
      error: (ptr, len) => console.error(text(ptr, len)),
    },
  };

  const { instance } = await WebAssembly.instantiateStreaming(fetch(wasmUrl), imports);
  const { exports } = instance;
  memory = exports.memory;
  exports.start();

  const encoder = new TextEncoder();
  const modifiers = (event) => [event.shiftKey, event.ctrlKey, event.altKey, event.metaKey];
  const canvasPixel = (event) => {
    const rect = canvas.getBoundingClientRect();
    return [event.clientX - rect.left, event.clientY - rect.top];
  };

  const forwardKey = (down) => (event) => {
    if (event.repeat) return;
    if (pageScrollingKeys.has(event.code)) event.preventDefault();
    const character = [...event.key].length === 1 ? event.key : "";
    const code = encoder.encode(event.code);
    const text = encoder.encode(event.code + character);
    new Uint8Array(memory.buffer, exports.text_buffer(text.length), text.length).set(text);
    exports.key(code.length, down, ...modifiers(event));
  };
  window.addEventListener("keydown", forwardKey(true));
  window.addEventListener("keyup", forwardKey(false));

  const buttonsPressedOnCanvas = new Set();
  canvas.addEventListener("mousedown", (event) => {
    buttonsPressedOnCanvas.add(event.button);
    exports.mouse_button(event.button, true, ...canvasPixel(event), ...modifiers(event));
  });
  window.addEventListener("mouseup", (event) => {
    if (!buttonsPressedOnCanvas.delete(event.button)) return;
    exports.mouse_button(event.button, false, ...canvasPixel(event), ...modifiers(event));
  });
  canvas.addEventListener("contextmenu", (event) => event.preventDefault());
  canvas.addEventListener("mousemove", (event) => exports.mouse_motion(...canvasPixel(event)));
  canvas.addEventListener(
    "wheel",
    (event) => {
      event.preventDefault();
      if (event.deltaX === 0 && event.deltaY === 0) return;
      const pixelsPerUnitX = [1, lineHeightPixels, canvas.width][event.deltaMode];
      const pixelsPerUnitY = [1, lineHeightPixels, canvas.height][event.deltaMode];
      exports.scroll(
        event.deltaX * pixelsPerUnitX,
        event.deltaY * pixelsPerUnitY,
        ...canvasPixel(event),
        ...modifiers(event),
      );
    },
    { passive: false },
  );

  const millisecondsPerSecond = 1000;
  const tickEveryFrame = (previousTimestamp) =>
    requestAnimationFrame((timestamp) => {
      exports.tick((timestamp - previousTimestamp) / millisecondsPerSecond);
      tickEveryFrame(timestamp);
    });
  requestAnimationFrame(tickEveryFrame);
}
