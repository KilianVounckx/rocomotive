Color := {
	r : F64,
	g : F64,
	b : F64,
}.{
	gray : F64 -> Color
	gray = |lightness| { r: lightness, g: lightness, b: lightness }

	black : Color
	black = gray(0)

	white : Color
	white = gray(1)

	red : Color
	red = { r: 1, g: 0, b: 0 }

	green : Color
	green = { r: 0, g: 1, b: 0 }

	blue : Color
	blue = { r: 0, g: 0, b: 1 }

	yellow : Color
	yellow = { r: 1, g: 1, b: 0 }

	cyan : Color
	cyan = { r: 0, g: 1, b: 1 }

	magenta : Color
	magenta = { r: 1, g: 0, b: 1 }

	plus : Color, Color -> Color
	plus = |left, right| {
		r: left.r + right.r,
		g: left.g + right.g,
		b: left.b + right.b,
	}

	minus : Color, Color -> Color
	minus = |left, right| {
		r: left.r - right.r,
		g: left.g - right.g,
		b: left.b - right.b,
	}

	times : Color, Color -> Color
	times = |left, right| {
		r: left.r * right.r,
		g: left.g * right.g,
		b: left.b * right.b,
	}

	div_by : Color, Color -> Color
	div_by = |left, right| {
		r: left.r / right.r,
		g: left.g / right.g,
		b: left.b / right.b,
	}

	from_numeral : Numeral -> Try(Color, [InvalidNumeral(Str)])
	from_numeral = |numeral| numeral |> F64.from_numeral()? |> gray |> Ok
}
