app [main] {
	rand: "https://github.com/kili-ilo/roc-random/releases/download/0.10.0/DEXPx4NGqzcbSio29GeFZBtCQkNJzQDRxwafsB8k8H2C.tar.zst",
	rocomotive: platform "../platform/main.roc",
}

import rocomotive.App
import rocomotive.Color
import rocomotive.Event
import rocomotive.Shape

import rand.Random

main : App(Model)
main = { init: Model.init, update: Model.update, render: Flat(Model.render) }

number_of_stars : U64
number_of_stars = 800

width : F64
width = 800

height : F64
height = 800

depth : F64
depth = 800

Model := {
	random_state : Random.State,
	stars : List(Star),
	speed : F64,
}.{
	init : { model : Model, config : App.Config }
	init = {
		var $random_state = Random.init({ seed: 0 })
		var $initial_stars = List.with_capacity(number_of_stars)
		for _ in 0..<number_of_stars {
			{ value: star, state: $random_state } = Star.random($random_state)
			$initial_stars = $initial_stars.append(star)
		}
		{
			model: {
				random_state: Random.init({ seed: 0 }),
				stars: $initial_stars,
				speed: 2 * depth,
			},
			config: {
				element_id: "app",
				size: { width, height },
			},
		}
	}

	update : Model, Event -> Model
	update = |model, event| {
		match event {
			Tick({ delta_seconds }) =>
				{
					..model,
					stars: model.stars.map(|star| star.update(model.speed * delta_seconds)),
				}
			Mouse(Motion({ x, y: _ })) => {
				{
					..model,
					speed: map_range(
						x,
						{
							from: { start: -width / 2, end: width / 2 },
							to: { start: 0, end: 4 * depth },
						},
					),
				}
			}
			_ => model
		}
	}

	render : Model -> Shape
	render = |model| {
		background = Square |> Scale({ x: width, y: height }) |> Color(Color.black)
		stars = Combine(model.stars.map(Star.render))
		Combine([background, stars])
	}
}

Star := {
	x : F64,
	y : F64,
	z : F64,
	previous_z : F64,
}.{
	random : Random.State -> { value : Star, state : Random.State }
	random = |state| Random.step(state, generator)

	generator : Random.Generator(Star)
	generator = {
		gen = || Ok(
			{
				x: Random.f64(-width / 2, width / 2)?,
				y: Random.f64(-height / 2, height / 2)?,
				z: Random.f64(0, depth)?,
			}.Random,
		)
		Ok(g) = gen()
		|state| {
			{ value: s, state: next } = g(state)
			{
				value: {
					x: s.x,
					y: s.y,
					z: s.z,
					previous_z: s.z,
				},
				state: next,
			}
		}
	}

	update : Star, F64 -> Star
	update = |star, speed| {
		previous_z = star.z
		z = star.z - speed
		if z < 1 {
			{ ..star, z: depth, previous_z: depth }
		} else {
			{ ..star, z, previous_z }
		}
	}

	render : Star -> Shape
	render = |star| {
		sx = map_range(star.x / star.z, { from: { start: 0, end: 1 }, to: { start: 0, end: width } })
		sy = map_range(star.y / star.z, { from: { start: 0, end: 1 }, to: { start: 0, end: height } })

		r = map_range(star.z, { from: { start: 0, end: depth }, to: { start: 12, end: 0 } })

		px = map_range(star.x / star.previous_z, { from: { start: 0, end: 1 }, to: { start: 0, end: width } })
		py = map_range(star.y / star.previous_z, { from: { start: 0, end: 1 }, to: { start: 0, end: height } })

		Combine([
			Circle |> Color(Color.white) |> Scale({ x: r, y: r }) |> Translate({ x: sx, y: sy }),
			Polyline([{ x: px, y: py }, { x: sx, y: sy }], OpenEnds) |> Stroke(Color.white),
		])
	}
}

map_range : F64, { from : { start : F64, end : F64 }, to : { start : F64, end : F64 } } -> F64
map_range = |x, { from, to }|
	(x - from.start) / (from.end - from.start) * (to.end - to.start) + to.start
