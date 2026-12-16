app [main] {
	rand: "https://github.com/kili-ilo/roc-random/releases/download/0.10.0/DEXPx4NGqzcbSio29GeFZBtCQkNJzQDRxwafsB8k8H2C.tar.zst",
	rocomotive: platform "../platform/main.roc",
}

import rand.Random
import rocomotive.App
import rocomotive.Color
import rocomotive.Event
import rocomotive.Shape
import rocomotive.Vector2

main : App(Model)
main = { init: Model.init, update: Model.update, render: Flat(Model.render) }

width : F64
width = 600

height : F64
height = 600

rows : I64
rows = 20

columns : I64
columns = 20

steps_per_second : F64
steps_per_second = 8

cell_size : Vector2
cell_size = {
	x: width / columns.to_f64(),
	y: height / rows.to_f64(),
}

Model := {
	random_state : Random.State,
	snake : Snake,
	input_queue : List(Coordinate),
	food : Coordinate,
	state : [Alive, Dead],
	steps_taken : I64,
	total_time : F64,
}.{
	init : { model : Model, config : App.Config }
	init = {
		{
			model: {
				random_state: Random.init({ seed: 0 }),
				snake: Snake.new,
				input_queue: [],
				food: { x: columns / 4, y: rows / 4 },
				state: Alive,
				steps_taken: 0,
				total_time: 0,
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
			Tick({ delta_seconds }) => {
				model.tick(delta_seconds)
			}
			Key({ key: Special(Left), state: Down, modifiers: _ }) => {
				model.push_input({ x: -1, y: 0 })
			}
			Key({ key: Special(Right), state: Down, modifiers: _ }) => {
				model.push_input({ x: 1, y: 0 })
			}
			Key({ key: Special(Up), state: Down, modifiers: _ }) => {
				model.push_input({ x: 0, y: 1 })
			}
			Key({ key: Special(Down), state: Down, modifiers: _ }) => {
				model.push_input({ x: 0, y: -1 })
			}
			_ => model
		}
	}

	tick : Model, F64 -> Model
	tick = |var $model, delta_seconds| {
		total_time = $model.total_time + delta_seconds
		var $steps_taken = $model.steps_taken
		while $steps_taken < ((total_time * steps_per_second).floor_to_i64_try() ?? I64.highest) {
			$steps_taken = $steps_taken + 1
			$model = $model.step()
		}
		{
			..$model,
			steps_taken: $steps_taken,
			total_time,
		}
	}

	step : Model -> Model
	step = |var $model| {
		if $model.state == Dead {
			return $model
		}
		$model = $model.pop_input()
		$model = { ..$model, snake: $model.snake.step() }
		if $model.snake.eats($model.food) {
			$model = { ..$model, snake: $model.snake.grow() }
			$model = $model.spawn_food()
		}
		if $model.snake.eats_wall() or $model.snake.eats_self() {
			$model = { ..$model, state: Dead }
		}
		$model
	}

	spawn_food : Model -> Model
	spawn_food = |model| {
		{ value: food, state: random_state } = Random.step(model.random_state, Coordinate.generator)
		{ ..model, random_state, food }
	}

	push_input : Model, Coordinate -> Model
	push_input = |model, direction| {
		if direction == model.snake.direction or direction == -model.snake.direction {
			model
		} else {
			{ ..model, input_queue: model.input_queue.append(direction) }
		}
	}

	pop_input : Model -> Model
	pop_input = |model| {
		match model.input_queue {
			[] => model
			[direction, .. as rest] => {
				..model,
				snake: model.snake.with_direction(direction),
				input_queue: rest,
			}
		}
	}

	render : Model -> Shape
	render = |model| {
		background = Square |> Scale({ x: width, y: height }) |> Color(Color.gray(0.2))
		snake = model.snake.render()

		food = Square
			|> Color(Color.red)
			|> StrokeWeight(3)
			|> Stroke(Color.black)
			|> (model.food.shape_transformation())

		Combine([
			background,
			snake,
			food,
		])
	}
}

Snake := {
	head : Coordinate,
	tail : List(Coordinate),
	direction : Coordinate,
}.{
	eats_wall : Snake -> Bool
	eats_wall = |snake| {
		snake.head.x < 0 or snake.head.x >= columns
			or snake.head.y < 0 or snake.head.y >= rows
	}

	eats_self : Snake -> Bool
	eats_self = |snake| snake.tail.any(|segment| snake.eats(segment))

	eats : Snake, Coordinate -> Bool
	eats = |snake, food| snake.head == food

	grow : Snake -> Snake
	grow = |snake| { ..snake, tail: snake.tail.append(snake.tail.last() ?? snake.head) }

	new : Snake
	new = {
		head: { x: 2, y: 0 },
		tail: [{ x: 0, y: 0 }, { x: 1, y: 0 }],
		direction: { x: 1, y: 0 },
	}

	with_direction : Snake, Coordinate -> Snake
	with_direction = |snake, direction| { ..snake, direction }

	step : Snake -> Snake
	step = |var $snake| {
		$snake = { ..$snake, tail: $snake.tail.append($snake.head).drop_first(1) }
		$snake = { ..$snake, head: $snake.head + $snake.direction }
		$snake
	}

	render : Snake -> Shape
	render = |snake| {
		head =
			Square
				|> Color(Color.green)
				|> StrokeWeight(1)
				|> Stroke(Color.black)
				|> (snake.head.shape_transformation())
		tail = Combine(
			snake.tail.map(
				|segment|
					Square
						|> Color(Color.green * Color.gray(0.9))
						|> StrokeWeight(2)
						|> Stroke(Color.black)
						|> (segment.shape_transformation()),
			),
		)
		Combine([tail, head])
	}
}

Coordinate := {
	x : I64,
	y : I64,
}.{
	is_eq : _

	plus : Coordinate, Coordinate -> Coordinate
	plus = |l, r| {
		x: l.x + r.x,
		y: l.y + r.y,
	}

	negate : Coordinate -> Coordinate
	negate = |c| {
		x: -c.x,
		y: -c.y,
	}

	to_vector2 : Coordinate -> Vector2
	to_vector2 = |coordinate| {
		x: coordinate.x.to_f64(),
		y: coordinate.y.to_f64(),
	}

	generator : Random.Generator
	generator = {
		x: Random.bounded_i64(0, columns - 1),
		y: Random.bounded_i64(0, rows - 1),
	}.Random

	shape_transformation : Coordinate -> (Shape -> Shape)
	shape_transformation = |coordinate| |shape| {
		shape
			|> Scale(cell_size)
			|> Translate(cell_size * coordinate.to_vector2())
			|> Translate(-Vector2.{ x: width, y: height } / 2)
			|> Translate(cell_size / 2)
	}
}

map_range : F64, { from : { start : F64, end : F64 }, to : { start : F64, end : F64 } } -> F64
map_range = |x, { from, to }|
	(x - from.start) / (from.end - from.start) * (to.end - to.start) + to.start
