import Color
import Vector2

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
	## Straight lines through the points in order, drawn with the stroke.
	##
	## `ConnectEnds` also joins the last point back to the first:
	##
	## ```roc
	## Polyline([{ x: 0, y: 0 }, { x: 100, y: 50 }], OpenEnds)
	## ```
	Polyline(List(Vector2), [ConnectEnds, OpenEnds]),
	## The filled area enclosed by straight lines through the points in order,
	## with the last point joined back to the first:
	##
	## ```roc
	## Polygon([{ x: 0, y: 0 }, { x: 100, y: 0 }, { x: 50, y: 80 }])
	## ```
	Polygon(List(Vector2)),
	## The shape stretched by `x` horizontally and by `y` vertically. A number
	## stretches it equally both ways, so `Scale(50)` is `Scale({ x: 50, y: 50 })`.
	Scale(Shape, Vector2),
	## The shape moved by `x` and `y` pixels.
	Translate(Shape, Vector2),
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
	## The shape's border drawn in the given color.
	##
	## Borders are black unless you give them a color. Like `Color`, an inner
	## stroke color wins over an outer one.
	Stroke(Shape, Color),
	## The shape's border drawn this many pixels wide, centred on its edge.
	##
	## Unless you give a weight, polylines are 1 pixel wide and other shapes have
	## no border. The weight stays in pixels however the shape is scaled. Like `Color`, an inner weight wins over an outer one:
	##
	## ```roc
	## Circle |> Scale({ x: 50, y: 50 }) |> Stroke(Color.red) |> StrokeWeight(4)
	## ```
	StrokeWeight(Shape, F64),
]
