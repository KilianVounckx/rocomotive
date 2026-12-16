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
const maxDirectionalLights = 8;
const floatsPerVertex = 6;
const floatsPerLight = 6;
const bytesPerFloat = 4;
const positionAttribute = 0;
const normalAttribute = 1;

const vertexShader = `#version 300 es
layout(location = ${positionAttribute}) in vec3 position;
layout(location = ${normalAttribute}) in vec3 normal;
uniform mat4 view_projection;
uniform mat4 model;
out vec3 world_normal;
void main() {
  world_normal = transpose(inverse(mat3(model))) * normal;
  gl_Position = view_projection * model * vec4(position, 1.0);
}`;

const fragmentShader = `#version 300 es
precision highp float;
in vec3 world_normal;
uniform vec3 color;
uniform vec3 ambient;
uniform int light_count;
uniform vec3 light_directions[${maxDirectionalLights}];
uniform vec3 light_colors[${maxDirectionalLights}];
out vec4 fragment_color;
void main() {
  // Planes are lit from both sides, so a back face uses the flipped normal.
  vec3 surface = normalize(gl_FrontFacing ? world_normal : -world_normal);
  vec3 light = ambient;
  for (int i = 0; i < light_count; i++) {
    light += light_colors[i] * max(dot(surface, -normalize(light_directions[i])), 0.0);
  }
  fragment_color = vec4(color * light, 1.0);
}`;

function compileProgram(gl) {
  const compile = (type, source) => {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
      throw new Error(`Rocomotive: shader failed to compile: ${gl.getShaderInfoLog(shader)}`);
    }
    return shader;
  };
  const program = gl.createProgram();
  gl.attachShader(program, compile(gl.VERTEX_SHADER, vertexShader));
  gl.attachShader(program, compile(gl.FRAGMENT_SHADER, fragmentShader));
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    throw new Error(`Rocomotive: shaders failed to link: ${gl.getProgramInfoLog(program)}`);
  }
  return program;
}

export async function run(wasmUrl) {
  let memory, canvas, ctx, gl, uniforms;
  const meshes = new Map();
  const text = (ptr, len) =>
    new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, len));
  const floats = (ptr, count) => new Float32Array(memory.buffer, ptr, count);

  const imports = {
    canvas: {
      create: (idPtr, idLen, width, height, deep) => {
        const elementId = text(idPtr, idLen);
        const container = document.getElementById(elementId);
        if (container === null) {
          throw new Error(`Rocomotive: no element with id "${elementId}" to put the canvas in`);
        }
        canvas = document.createElement("canvas");
        canvas.width = width;
        canvas.height = height;
        container.append(canvas);
        if (!deep) {
          ctx = canvas.getContext("2d");
          return;
        }
        gl = canvas.getContext("webgl2");
        if (gl === null) {
          throw new Error("Rocomotive: this browser cannot draw 3D scenes, because it has no WebGL 2");
        }
        const program = compileProgram(gl);
        gl.useProgram(program);
        uniforms = Object.fromEntries(
          ["view_projection", "model", "color", "ambient", "light_count", "light_directions", "light_colors"].map(
            (name) => [name, gl.getUniformLocation(program, name)],
          ),
        );
        gl.enable(gl.DEPTH_TEST);
        gl.clearColor(1, 1, 1, 1);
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
    webgl: {
      upload_mesh: (mesh, ptr, floatCount) => {
        const vertexArray = gl.createVertexArray();
        gl.bindVertexArray(vertexArray);
        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
        gl.bufferData(gl.ARRAY_BUFFER, floats(ptr, floatCount), gl.STATIC_DRAW);
        const stride = floatsPerVertex * bytesPerFloat;
        gl.enableVertexAttribArray(positionAttribute);
        gl.vertexAttribPointer(positionAttribute, 3, gl.FLOAT, false, stride, 0);
        gl.enableVertexAttribArray(normalAttribute);
        gl.vertexAttribPointer(normalAttribute, 3, gl.FLOAT, false, stride, 3 * bytesPerFloat);
        meshes.set(mesh, { vertexArray, vertexCount: floatCount / floatsPerVertex });
      },
      begin_frame: (viewProjectionPtr, ambientR, ambientG, ambientB, lightsPtr, lightCount) => {
        gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
        gl.uniformMatrix4fv(uniforms.view_projection, false, floats(viewProjectionPtr, 16));
        gl.uniform3f(uniforms.ambient, ambientR, ambientG, ambientB);
        gl.uniform1i(uniforms.light_count, lightCount);
        if (lightCount === 0) return;
        const lights = floats(lightsPtr, lightCount * floatsPerLight);
        const directions = lights.filter((_, i) => i % floatsPerLight < 3);
        const colors = lights.filter((_, i) => i % floatsPerLight >= 3);
        gl.uniform3fv(uniforms.light_directions, directions);
        gl.uniform3fv(uniforms.light_colors, colors);
      },
      draw_mesh: (mesh, modelPtr, r, g, b, mirrored) => {
        const { vertexArray, vertexCount } = meshes.get(mesh);
        gl.frontFace(mirrored ? gl.CW : gl.CCW);
        gl.uniformMatrix4fv(uniforms.model, false, floats(modelPtr, 16));
        gl.uniform3f(uniforms.color, r, g, b);
        gl.bindVertexArray(vertexArray);
        gl.drawArrays(gl.TRIANGLES, 0, vertexCount);
      },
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
