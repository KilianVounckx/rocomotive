import Event
import Shape

## What `main` must be: a model of your own choosing, a way to change it when
## something happens, and a way to draw it.
##
## ```roc
## main = {
## 	init: {
## 		model: { rotation: 0 },
## 		config: { elementId: "app", size: { width: 600, height: 400 } },
## 	},
## 	update: |model, event|
## 		match event {
## 			Tick({ delta_seconds }) => { rotation: model.rotation + delta_seconds }
## 			_ => model
## 		},
## 	render: |model| Square |> Scale({ x: 100, y: 100 }) |> Rotate({ radians: model.rotation }),
## }
## ```
##
## This draws a square of 100 by 100 pixels in the middle of the canvas, turning
## one radian per second.
App(model) := {
	## The model to start from, and how to set up the canvas.
	init : { model : model, config : App.Config },
	## Returns the next model after an event.
	update : model, Event -> model,
	## Returns the picture to draw for a model. It is called again after every `update`.
	render : model -> Shape,
}.{
	Config := {
		## The id of the HTML element that the canvas is added to.
		elementId : Str,
		## The canvas size in pixels.
		size : { width : U64, height : U64 },
	}
}
