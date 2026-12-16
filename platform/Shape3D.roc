import Color
import Vector3

## A 3D picture, seen through a `Camera` and lit by a list of `Light`s.
##
## Every shape starts centred on the origin. `x` points right, `y` up and `z`
## toward the viewer. With the default camera, one unit is one pixel at `z = 0`.
##
## Transformations apply in the order you write them, so with `|>` they read
## from left to right:
##
## ```roc
## Cube |> Scale(50) |> Rotate({ axis: Vector3.up, radians: 0.5 }) |> Translate({ x: 100, y: 0, z: 0 })
## ```
##
## This makes a cube of 50 units, turns it around the vertical axis, then moves
## it 100 units to the right.
Shape3D := [
	## Nothing.
	Blank,
	## A sphere with diameter 1.
	Sphere,
	## A cube with side length 1.
	Cube,
	## A flat square with side length 1, lying in the x-z plane so it is
	## horizontal, like a floor. It is visible and lit from both sides.
	Plane,
	## The shape stretched by `x`, `y` and `z` along each axis. A number
	## stretches it equally in all three, so `Scale(50)` is
	## `Scale({ x: 50, y: 50, z: 50 })`.
	Scale(Shape3D, Vector3),
	## The shape moved by `x`, `y` and `z`.
	Translate(Shape3D, Vector3),
	## The shape turned around the axis through the origin, counterclockwise
	## when the axis points at you. The axis does not need length 1:
	##
	## ```roc
	## Cube |> Rotate({ axis: { x: 1, y: 1, z: 0 }, radians: F64.tau / 8 })
	## ```
	Rotate(Shape3D, { axis : Vector3, radians : F64 }),
	## All the shapes together.
	Combine(List(Shape3D)),
	## The shape in the given color, made with the `Color` module.
	##
	## Shapes are black unless you give them a color, and the background is
	## white. A color applies to everything inside it that has no color of its
	## own, so an inner color wins over an outer one:
	##
	## ```roc
	## Combine([Cube, Sphere |> Color(Color.red)]) |> Color(Color.green)
	## ```
	##
	## Here the cube is green and the sphere stays red.
	Color(Shape3D, Color),
]
