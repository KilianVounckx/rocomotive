## A point or direction on the canvas, in pixels, with the same axes as `Shape`.
##
## The arithmetic operators work on each component, and a number stands for a
## vector with that number in both components:
##
## ```roc
## position + velocity * 2
## ```
Vector2 := {
	x : F64,
	y : F64,
}.{
	## Whether both components are equal.
	is_eq : _

	## The origin, the middle of the canvas.
	zero : Vector2
	zero = { x: 0, y: 0 }

	## One pixel to the left.
	left : Vector2
	left = { x: -1, y: 0 }

	## One pixel to the right.
	right : Vector2
	right = { x: 1, y: 0 }

	## One pixel down.
	down : Vector2
	down = { x: 0, y: -1 }

	## One pixel up.
	up : Vector2
	up = { x: 0, y: 1 }

	## A vector with the number in both components, useful for scaling by a
	## variable:
	##
	## ```roc
	## velocity * Vector2.splat(speed)
	## ```
	splat : F64 -> Vector2
	splat = |f64| { x: f64, y: f64 }

	## Adds the components, which is what the `+` operator does.
	plus : Vector2, Vector2 -> Vector2
	plus = |l, r| {
		x: l.x + r.x,
		y: l.y + r.y,
	}

	## Subtracts the components, which is what the `-` operator does. The result
	## points from the second vector to the first.
	minus : Vector2, Vector2 -> Vector2
	minus = |l, r| {
		x: l.x - r.x,
		y: l.y - r.y,
	}

	## Multiplies each component by the matching one, which is what the `*`
	## operator does. It is not the dot product; for that, use `dot`.
	times : Vector2, Vector2 -> Vector2
	times = |l, r| {
		x: l.x * r.x,
		y: l.y * r.y,
	}

	## Divides each component by the matching one, which is what the `/` operator does.
	div_by : Vector2, Vector2 -> Vector2
	div_by = |l, r| {
		x: l.x / r.x,
		y: l.y / r.y,
	}

	## The vector pointing the opposite way, which is what unary `-` gives.
	negate : Vector2 -> Vector2
	negate = |v| {
		x: -v.x,
		y: -v.y,
	}

	## Turns a number literal into a vector with that number in both components,
	## so `v * 2` scales `v` by 2.
	from_numeral : Numeral -> Try(Vector2, [InvalidNumeral(Str)])
	from_numeral = |numeral| numeral |> F64.from_numeral()? |> splat |> Ok

	## A vector as a length and a counterclockwise angle from `right`, in radians.
	PolarCoordinates : {
		length : F64,
		angle : F64,
	}

	## The vector with the given length, pointing at the given angle:
	##
	## ```roc
	## Vector2.from_polar_coordinates({ length: 10, angle: F64.tau / 4 }) # { x: 0, y: 10 }
	## ```
	from_polar_coordinates : PolarCoordinates -> Vector2
	from_polar_coordinates = |{ length: r, angle: theta }| {
		x: r * theta.cos(),
		y: r * theta.sin(),
	}

	## A vector of length 1 at the angle, counterclockwise from `right` in radians.
	from_angle : F64 -> Vector2
	from_angle = |theta| from_polar_coordinates({ length: 1, angle: theta })

	## The vector's length and angle, the inverse of `from_polar_coordinates`.
	polar_coordinates : Vector2 -> PolarCoordinates
	polar_coordinates = |v| {
		length: v.length(),
		angle: v.angle(),
	}

	## The counterclockwise angle from `right`, in radians between -τ/2 and τ/2.
	angle : Vector2 -> F64
	angle = |v| F64.atan2({ x: v.x, y: v.y })

	## The straight-line distance between two points, in pixels.
	distance : Vector2, Vector2 -> F64
	distance = |l, r| l.distance_squared(r).sqrt()

	## The square of `distance`. It is faster and orders points the same way, so
	## it is good for finding the nearest point.
	distance_squared : Vector2, Vector2 -> F64
	distance_squared = |l, r| (l - r).length_squared()

	## How long the vector is, in pixels.
	length : Vector2 -> F64
	length = |v| v.length_squared().sqrt()

	## The vector pointing the same way with length 1. Normalizing `zero` divides
	## by zero, which gives NaN components.
	normalize : Vector2 -> Vector2
	normalize = |v| v / splat(v.length())

	## The square of `length`. It is faster and orders vectors the same way, so it
	## is good for comparing lengths.
	length_squared : Vector2 -> F64
	length_squared = |v| v.dot(v)

	## The dot product: positive when both point roughly the same way, 0 when
	## they are perpendicular, negative when they point apart.
	dot : Vector2, Vector2 -> F64
	dot = |l, r| l.x * r.x + l.y * r.y

	## The 2D cross product: positive when the second vector is counterclockwise
	## from the first, negative when it is clockwise.
	cross : Vector2, Vector2 -> F64
	cross = |l, r| l.x * r.y - l.y * r.x
}
