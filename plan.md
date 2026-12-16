# 3D rendering plan

A second renderer next to the 2D one, using WebGL instead of Canvas 2D.
Shaders come later.

## 1. Choosing a mode

`App.render` becomes a tag, so the type checker makes every app pick a mode:

```roc
render : [Flat(model -> Shape), Deep(model -> Scene)]
```

The 3D render function returns a `Scene`:

```roc
Scene : { shape : Shape3D, camera : Camera, lighting : List(Light) }
```

Not in the first version: a 2D overlay drawn in screen space for a HUD, a score
or a crosshair. It can be added later as an `overlay : Shape` field.

## 2. Camera

`Camera` is one opaque type. Separate builders set the projection, where the
camera looks from, where it looks at, and which way is up, so changing one never
touches the others:

```roc
Camera.perspective({ fov: F64.tau / 6 })
|> Camera.look_from({ x: 0, y: 0, z: 500 })
|> Camera.look_at(Vector3.zero)
|> Camera.with_up_direction(Vector3.up)
```

The target defaults to the origin and the up direction to `Vector3.up`. Without
`look_from`, the camera sits in front of its target toward positive z, where
1 unit is 1 pixel at the target's depth. Only that default depends on the
canvas size, so the host works it out.

The host supplies the aspect ratio from the canvas size, so users never pass it.

The first version has no other helpers: no picking ray, no getters, no
projecting points to the screen, no blending between cameras. They are added as
they are needed.

## 3. Lighting

`Scene.lighting` is a `List(Light)`, positioned in world space and kept apart
from the shape tree. A light attached to a moving object takes its position
from the model, the same value the object uses.

The first version has ambient and directional light. Point and spot lights
come later.

Lights are always added explicitly, so an empty list draws lit materials black.
`Light.default` matches p5.js's `lights()`: a grey ambient light plus a grey
directional light shining away from the viewer.

```roc
Light.default : List(Light)
```

## 4. Material

The first version has no materials and no textures. A shape has one opaque
colour, lit by the scene's lights, so there is no transparency to sort. There
are no strokes either. Materials and textures are tracked in a GitHub issue.

## 5. Vector3

`Vector3 := { x : F64, y : F64, z : F64 }`, the 3D counterpart of `Vector2`.
`Shape3D` uses it wherever `Shape` uses `Vector2`.

Both conversions live in `Vector3`, so `Vector2` never depends on it:

```roc
Vector3.xy : Vector3 -> Vector2
Vector3.expand_2d : Vector2, F64 -> Vector3
```

`xy` drops `z`. It does not project through a camera.

These carry over from `Vector2`: the operators, `from_numeral`, `splat`,
`is_eq`, `zero`, `dot`, `length`, `distance` and their squared versions. The unit
vectors gain `forward = { x: 0, y: 0, z: -1 }`, into the screen the way the
camera faces, and `back = { x: 0, y: 0, z: 1 }`, toward the viewer. This
matches Godot, which uses the same axes. The doc comment says `forward` points
to negative z.

`cross` returns a `Vector3`, perpendicular to both inputs, unlike the `F64`
from `Vector2.cross`. The doc comment points this out.

Polar coordinates and angles are left out.

`normalize`, which scales a vector to length 1, is added to both `Vector2` and
`Vector3`. It divides by the length the way Roc's `F64` division does, so
normalizing `zero` gives NaN components.

## 6. Rotation

`Shape3D` has one rotate variant, an axis and an angle, like the 2D
`Rotate(Shape, { radians })`. Nesting rotations gives any orientation:

```roc
Rotate(Shape3D, { axis : Vector3, radians : F64 })
```

The axis does not have to be of length 1; the host normalizes it.

## 7. Coordinates

x points right, y up and z toward the viewer, matching 2D Rocomotive and
OpenGL. Unlike p5.js, y points up.

The default camera sits where 1 unit is 1 pixel at z = 0, so sizes and positions
mean the same in 2D and 3D.

Not in the first version: a `Flat(Shape)` variant that places 2D shapes on the
z = 0 plane.

## 8. Event

Events keep using `Vector2` for positions, because those come from the screen,
not from the world. Only the doc comment of the `Mouse` variant in `Event.roc`
changes. It now reads:

```roc
## The mouse did something over the canvas. Its position is in the same
## coordinates as shapes.
Mouse(Event.Mouse),
```

and becomes:

```roc
## The mouse did something over the canvas. Its position is in pixels from the
## middle of the canvas, with `y` pointing up. In 2D these are the coordinates
## of shapes; in 3D they are a point on the screen, not in the world.
Mouse(Event.Mouse),
```

## 9. Primitives and performance

The first version has three primitives, each 1 unit across and centred on the
origin, like `Square` and `Circle` in 2D:

- `Sphere`
- `Cube`, named after `Square` and not `Box`, which is a Roc builtin
- `Plane`, lying flat in the x-z plane, so it is horizontal by default. It is
  visible and lit from both sides, as in p5.js.

The host builds each primitive's mesh once, at unit size and at a fixed level
of detail, and keeps it on the GPU. Transforms only change the matrix it is
drawn with, so animating never rebuilds a mesh and scaling never adds
triangles. Large shapes may look faceted; a detail parameter can be added if
that becomes visible.

Not in the first version: custom meshes, which would send their vertices every
frame.

## 10. Shape3D

```roc
Shape3D := [
	Blank,
	Sphere,
	Cube,
	Plane,
	Scale(Shape3D, Vector3),
	Translate(Shape3D, Vector3),
	Rotate(Shape3D, { axis : Vector3, radians : F64 }),
	Combine(List(Shape3D)),
	Color(Shape3D, Color),
]
```

`Blank`, `Combine` and `Color` work exactly as in 2D: `Blank` draws nothing,
`Combine` draws its shapes in a list, and the innermost `Color` wins. Since
`Vector3` has `from_numeral`, `Scale(50)` scales equally in all three
directions.

`Polyline`, `Polygon`, `Stroke` and `StrokeWeight` only exist in 2D.

