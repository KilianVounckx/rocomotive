import Color

## A picture to draw on the canvas.
##
## Every shape starts centred on the origin, which is the middle of the canvas.
## `x` points right and `y` points up, and one unit is one pixel.
##
## Transformations apply in the order you write them, so with `|>` they read
## from left to right:
##
## ```roc
## Square |> Scale({ x: 50, y: 50 }) |> Rotate({ radians: 0.5 }) |> Translate({ x: 100, y: 0 })
## ```
##
## This makes a 50 by 50 square, turns it, then moves it 100 pixels to the right.
## Moving before rotating would instead swing the square around the origin.
Shape := [
	## Nothing.
	Blank,
	## A circle with diameter 1.
	Circle,
	## A square with side length 1.
	Square,
	## The shape stretched by `x` horizontally and by `y` vertically.
	Scale(Shape, { x : F64, y : F64 }),
	## The shape moved by `x` and `y` pixels.
	Translate(Shape, { x : F64, y : F64 }),
	## The shape turned counterclockwise around the origin.
	Rotate(Shape, { radians : F64 }),
	## All the shapes, later ones drawn on top of earlier ones.
	Combine(List(Shape)),
	## The shape in the given color, made with the `Color` module.
	##
	## Shapes are black unless you give them a color, and the background is white.
	## A color applies to everything inside it that has no color of its own:
	##
	## ```roc
	## Combine([Square, Circle |> Color(Color.red)]) |> Color(Color.green)
	## ```
	##
	## Here the square is green and the circle stays red.
	Color(Shape, Color),
]
