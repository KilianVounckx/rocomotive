import Vector3

## Where a 3D scene is seen from, and how it is projected onto the canvas.
##
## Start from a projection, then place the camera:
##
## ```roc
## Camera.perspective({ fov: F64.tau / 6 })
## |> Camera.look_from({ x: 0, y: 200, z: 800 })
## |> Camera.look_at(Vector3.zero)
## ```
##
## A camera looks at the origin with `Vector3.up` pointing up on the canvas,
## until told otherwise. Until it is given a place to look from, it sits in
## front of its target, toward positive `z`, where one unit is one pixel at the
## target's depth.
##
## Shapes closer than a tenth of the distance between the camera and its
## target, or further than ten times that distance, are not drawn.
Camera :: {
	projection : [Perspective({ fov : F64 }), Orthographic],
	eye : [Default, At(Vector3)],
	target : Vector3,
	up : Vector3,
}.{
	## A camera where further things look smaller. `fov` is the vertical field
	## of view, in radians.
	perspective : { fov : F64 } -> Camera
	perspective = |field_of_view| {
		projection: Perspective(field_of_view),
		eye: Default,
		target: Vector3.zero,
		up: Vector3.up,
	}

	## A camera where things look the same size however far away they are, with
	## one unit being one pixel.
	orthographic : Camera
	orthographic = {
		projection: Orthographic,
		eye: Default,
		target: Vector3.zero,
		up: Vector3.up,
	}

	## The camera moved to the given position, still facing its target.
	look_from : Camera, Vector3 -> Camera
	look_from = |camera, eye| { ..camera, eye: At(eye) }

	## The camera turned to face the given position. A camera that has no
	## position of its own moves along, staying in front of it.
	look_at : Camera, Vector3 -> Camera
	look_at = |camera, target| { ..camera, target: target }

	## The camera rolled so the given direction points as close to up on the
	## canvas as it can. `Vector3.down` turns the picture upside down. The
	## direction does not need length 1.
	with_up_direction : Camera, Vector3 -> Camera
	with_up_direction = |camera, up| { ..camera, up: up }

	## The camera's projection, position, target and up direction, which the
	## platform reads to draw the scene. Apps do not need it.
	parts : Camera -> {
		projection : [Perspective({ fov : F64 }), Orthographic],
		eye : [Default, At(Vector3)],
		target : Vector3,
		up : Vector3,
	}
	parts = |{ projection, eye, target, up }| { projection: projection, eye: eye, target: target, up: up }
}
