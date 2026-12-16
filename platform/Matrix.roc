import Vector3

## An affine 3D transform. The bottom row is always 0 0 0 1, so it is left out.
## Fields are named after row and column, so Roc's alphabetical field order lays
## them out row by row for the host.
Matrix := {
	r0c0 : F64,
	r0c1 : F64,
	r0c2 : F64,
	r0c3 : F64,
	r1c0 : F64,
	r1c1 : F64,
	r1c2 : F64,
	r1c3 : F64,
	r2c0 : F64,
	r2c1 : F64,
	r2c2 : F64,
	r2c3 : F64,
}.{
	identity : Matrix
	identity = scale(Vector3.splat(1))

	scale : Vector3 -> Matrix
	scale = |{ x, y, z }| {
		r0c0: x, r0c1: 0, r0c2: 0, r0c3: 0,
		r1c0: 0, r1c1: y, r1c2: 0, r1c3: 0,
		r2c0: 0, r2c1: 0, r2c2: z, r2c3: 0,
	}

	translate : Vector3 -> Matrix
	translate = |{ x, y, z }| {
		r0c0: 1, r0c1: 0, r0c2: 0, r0c3: x,
		r1c0: 0, r1c1: 1, r1c2: 0, r1c3: y,
		r2c0: 0, r2c1: 0, r2c2: 1, r2c3: z,
	}

	## Rodrigues' rotation formula, which needs an axis of length 1.
	rotate : { axis : Vector3, radians : F64 } -> Matrix
	rotate = |{ axis, radians }| {
		{ x, y, z } = axis.normalize()
		c = radians.cos()
		s = radians.sin()
		t = 1 - c
		{
			r0c0: t * x * x + c, r0c1: t * x * y - s * z, r0c2: t * x * z + s * y, r0c3: 0,
			r1c0: t * x * y + s * z, r1c1: t * y * y + c, r1c2: t * y * z - s * x, r1c3: 0,
			r2c0: t * x * z - s * y, r2c1: t * y * z + s * x, r2c2: t * z * z + c, r2c3: 0,
		}
	}

	## The transform that applies `inner` first, then `outer`.
	compose : Matrix, Matrix -> Matrix
	compose = |o, i| {
		r0c0: o.r0c0 * i.r0c0 + o.r0c1 * i.r1c0 + o.r0c2 * i.r2c0,
		r0c1: o.r0c0 * i.r0c1 + o.r0c1 * i.r1c1 + o.r0c2 * i.r2c1,
		r0c2: o.r0c0 * i.r0c2 + o.r0c1 * i.r1c2 + o.r0c2 * i.r2c2,
		r0c3: o.r0c0 * i.r0c3 + o.r0c1 * i.r1c3 + o.r0c2 * i.r2c3 + o.r0c3,
		r1c0: o.r1c0 * i.r0c0 + o.r1c1 * i.r1c0 + o.r1c2 * i.r2c0,
		r1c1: o.r1c0 * i.r0c1 + o.r1c1 * i.r1c1 + o.r1c2 * i.r2c1,
		r1c2: o.r1c0 * i.r0c2 + o.r1c1 * i.r1c2 + o.r1c2 * i.r2c2,
		r1c3: o.r1c0 * i.r0c3 + o.r1c1 * i.r1c3 + o.r1c2 * i.r2c3 + o.r1c3,
		r2c0: o.r2c0 * i.r0c0 + o.r2c1 * i.r1c0 + o.r2c2 * i.r2c0,
		r2c1: o.r2c0 * i.r0c1 + o.r2c1 * i.r1c1 + o.r2c2 * i.r2c1,
		r2c2: o.r2c0 * i.r0c2 + o.r2c1 * i.r1c2 + o.r2c2 * i.r2c2,
		r2c3: o.r2c0 * i.r0c3 + o.r2c1 * i.r1c3 + o.r2c2 * i.r2c3 + o.r2c3,
	}
}
