import Vector2

## A point or direction in 3D space, with the same axes as `Shape3D`: `x` points
## right, `y` up and `z` toward the viewer.
##
## The arithmetic operators work on each component, and a number stands for a
## vector with that number in all three components:
##
## ```roc
## position + velocity * 2
## ```
Vector3 := {
	x : F64,
	y : F64,
	z : F64,
}.{
	## Whether all three components are equal.
	is_eq : _

	## The origin, the middle of the canvas at the depth of the screen.
	zero : Vector3
	zero = { x: 0, y: 0, z: 0 }

	## One unit to the left.
	left : Vector3
	left = { x: -1, y: 0, z: 0 }

	## One unit to the right.
	right : Vector3
	right = { x: 1, y: 0, z: 0 }

	## One unit down.
	down : Vector3
	down = { x: 0, y: -1, z: 0 }

	## One unit up.
	up : Vector3
	up = { x: 0, y: 1, z: 0 }

	## One unit into the screen, the way the default camera faces. Note that this
	## is negative `z`.
	forward : Vector3
	forward = { x: 0, y: 0, z: -1 }

	## One unit out of the screen, toward the viewer.
	back : Vector3
	back = { x: 0, y: 0, z: 1 }

	## A vector with the number in all three components, useful for scaling by a
	## variable:
	##
	## ```roc
	## velocity * Vector3.splat(speed)
	## ```
	splat : F64 -> Vector3
	splat = |f64| { x: f64, y: f64, z: f64 }

	## The 2D vector with the same `x` and `y`, dropping `z`. It does not project
	## through a camera.
	xy : Vector3 -> Vector2
	xy = |v| { x: v.x, y: v.y }

	## The 3D vector with the same `x` and `y` as the 2D one, and the given `z`:
	##
	## ```roc
	## Vector3.expand_2d({ x: 10, y: 20 }, 0) # { x: 10, y: 20, z: 0 }
	## ```
	expand_2d : Vector2, F64 -> Vector3
	expand_2d = |v, z| { x: v.x, y: v.y, z }

	## Adds the components, which is what the `+` operator does.
	plus : Vector3, Vector3 -> Vector3
	plus = |l, r| {
		x: l.x + r.x,
		y: l.y + r.y,
		z: l.z + r.z,
	}

	## Subtracts the components, which is what the `-` operator does. The result
	## points from the second vector to the first.
	minus : Vector3, Vector3 -> Vector3
	minus = |l, r| {
		x: l.x - r.x,
		y: l.y - r.y,
		z: l.z - r.z,
	}

	## Multiplies each component by the matching one, which is what the `*`
	## operator does. It is neither the dot nor the cross product; for those, use
	## `dot` and `cross`.
	times : Vector3, Vector3 -> Vector3
	times = |l, r| {
		x: l.x * r.x,
		y: l.y * r.y,
		z: l.z * r.z,
	}

	## Divides each component by the matching one, which is what the `/` operator does.
	div_by : Vector3, Vector3 -> Vector3
	div_by = |l, r| {
		x: l.x / r.x,
		y: l.y / r.y,
		z: l.z / r.z,
	}

	## The vector pointing the opposite way, which is what unary `-` gives.
	negate : Vector3 -> Vector3
	negate = |v| {
		x: -v.x,
		y: -v.y,
		z: -v.z,
	}

	## Turns a number literal into a vector with that number in all three
	## components, so `v * 2` scales `v` by 2.
	from_numeral : Numeral -> Try(Vector3, [InvalidNumeral(Str)])
	from_numeral = |numeral| numeral |> F64.from_numeral()? |> splat |> Ok

	## The straight-line distance between two points.
	distance : Vector3, Vector3 -> F64
	distance = |l, r| l.distance_squared(r).sqrt()

	## The square of `distance`. It is faster and orders points the same way, so
	## it is good for finding the nearest point.
	distance_squared : Vector3, Vector3 -> F64
	distance_squared = |l, r| (l - r).length_squared()

	## How long the vector is.
	length : Vector3 -> F64
	length = |v| v.length_squared().sqrt()

	## The square of `length`. It is faster and orders vectors the same way, so it
	## is good for comparing lengths.
	length_squared : Vector3 -> F64
	length_squared = |v| v.dot(v)

	## The vector pointing the same way with length 1. Normalizing `zero` divides
	## by zero, which gives NaN components.
	normalize : Vector3 -> Vector3
	normalize = |v| v / splat(v.length())

	## The dot product: positive when both point roughly the same way, 0 when
	## they are perpendicular, negative when they point apart.
	dot : Vector3, Vector3 -> F64
	dot = |l, r| l.x * r.x + l.y * r.y + l.z * r.z

	## The cross product: a vector perpendicular to both, following the
	## right-hand rule, so `Vector3.cross(Vector3.right, Vector3.up)` is `back`.
	## Unlike `Vector2.cross`, it returns a vector, not a number.
	cross : Vector3, Vector3 -> Vector3
	cross = |l, r| {
		x: l.y * r.z - l.z * r.y,
		y: l.z * r.x - l.x * r.z,
		z: l.x * r.y - l.y * r.x,
	}
}
