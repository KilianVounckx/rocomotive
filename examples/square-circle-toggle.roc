app [main] { rocomotive: platform "../platform/main.roc" }

import rocomotive.Color

main = {
	init: {
		model: { shape: Square, rotation: 0 },
		config: { elementId: "app", size: { width: 600, height: 400 } },
	},
	update: |model, event|
		match event {
			Tick({ delta_seconds }) => { ..model, rotation: model.rotation + delta_seconds }
			Key({ key: Special(Space), state: Down, .. }) => { ..model, shape: Circle }
			Key({ key: Special(Space), state: Up, .. }) => { ..model, shape: Square }
			_ => model
		},
	render: |model|
		Combine([
			model.shape |> Scale({ x: 200, y: 100 }) |> Rotate({ radians: model.rotation }) |> Translate({ x: 100, y: 50 }) |> Color(Color.blue),
			Combine([
				Square |> Scale({ x: 60, y: 60 }),
				Circle |> Scale({ x: 40, y: 40 }) |> Color(Color.red),
				Blank,
			])
				|> Color(Color.green)
				|> Translate({ x: -180, y: -100 }),
		]),
}
