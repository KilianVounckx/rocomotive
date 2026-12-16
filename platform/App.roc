import Camera
import Event
import Light
import Shape
import Shape3D

## What `main` must be: a model of your own choosing, a way to change it when
## something happens, and a way to draw it.
##
## ```roc
## main = {
## 	init: {
## 		model: { rotation: 0 },
## 		config: { element_id: "app", size: { width: 600, height: 400 } },
## 	},
## 	update: |model, event|
## 		match event {
## 			Tick({ delta_seconds }) => { rotation: model.rotation + delta_seconds }
## 			_ => model
## 		},
## 	render: Flat(|model| Square |> Scale({ x: 100, y: 100 }) |> Rotate({ radians: model.rotation })),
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
	## Returns the picture to draw for a model. It is called again after every
	## `update`. `Flat` draws a 2D `Shape`, and `Deep` draws a 3D `App.Scene`.
	render : [Flat(model -> Shape), Deep(model -> App.Scene)],
}.{
	Config := {
		## The id of the HTML element that the canvas is added to.
		element_id : Str,
		## The canvas size in pixels.
		size : { width : F64, height : F64 },
	}

	## A 3D picture with the camera it is seen through and the lights on it:
	##
	## ```roc
	## render: Deep(|model| {
	## 	shape: Cube |> Scale(100) |> Rotate({ axis: Vector3.up, radians: model.rotation }),
	## 	camera: Camera.perspective({ fov: F64.tau / 6 }),
	## 	lighting: Light.default,
	## })
	## ```
	Scene := {
		## What to draw.
		shape : Shape3D,
		## Where the scene is seen from.
		camera : Camera,
		## The lights on the scene. Without any, the scene is black.
		lighting : List(Light),
	}
}
