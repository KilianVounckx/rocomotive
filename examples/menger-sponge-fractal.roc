app [main] {
	rocomotive: platform "../platform/main.roc",
}

import rocomotive.App
import rocomotive.Camera
import rocomotive.Color
import rocomotive.Event
import rocomotive.Light
import rocomotive.Shape3D
import rocomotive.Vector3

main : App(Model)
main = { init: Model.init, update: Model.update, render: Deep(Model.render) }

width = 400

height = 400

Model := {
	rotate_x : F64,
	rotate_y : F64,
	rotate_z : F64,
	cubes : List(Cube),
}.{
	init : { model : Model, config : App.Config }
	init = {
		model: {
			rotate_x: 0,
			rotate_y: 0,
			rotate_z: 0,
			cubes: [
				{
					position: Vector3.zero,
					side_length: 200,
				},
			],
		},
		config: {
			element_id: "app",
			size: { width, height },
		},
	}

	update : Model, Event -> Model
	update = |model, event| {
		match event {
			Tick({ delta_seconds }) => {
				..model,
				rotate_x: model.rotate_x + F64.tau / 11 * delta_seconds,
				rotate_y: model.rotate_y + F64.tau / 7 * delta_seconds,
				rotate_z: model.rotate_z + F64.tau / 5 * delta_seconds,
			}
			Key({ key: Special(Space), state: Down, modifiers: _ }) => {
				..model,
				cubes: model.cubes.join_map(Cube.split),
			}
			_ => model
		}
	}

	render : Model -> App.Scene
	render = |model| {
		{
			camera: Camera.perspective({ fov: F64.tau / 6 }),
			lighting: Light.default,
			shape: Combine(model.cubes.map(Cube.render))
				|> Rotate({ axis: Vector3.right, radians: model.rotate_x })
				|> Rotate({ axis: Vector3.up, radians: model.rotate_y })
				|> Rotate({ axis: Vector3.forward, radians: model.rotate_z }),
		}
	}
}

Cube := {
	position : Vector3,
	side_length : F64,
}.{
	split : Cube -> List(Cube)
	split = |cube| {
		new_side_length = cube.side_length / 3
		List.from_iter((-1..=1).iter()).join_map(
			|x| {
				List.from_iter((-1..=1).iter()).join_map(
					|y| {
						List.from_iter((-1..=1).iter()).keep_oks(
							|z| {
								if x == 0 and y == 0 or x == 0 and z == 0 or y == 0 and z == 0 {
									return Err(Center)
								}
								offset = Vector3.{ x, y, z } * Vector3.splat(new_side_length)
								new_position = cube.position + offset
								Ok({
									position: new_position,
									side_length: new_side_length,
								})
							},
						)
					},
				)
			},
		)
	}

	render : Cube -> Shape3D
	render = |cube| {
		Cube
			|> Scale(Vector3.splat(cube.side_length))
			|> Translate(cube.position)
			|> Color(Color.blue)
	}
}
