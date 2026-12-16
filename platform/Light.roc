import Color
import Vector3

## Light that falls on a 3D scene. Shapes are only as bright as the lights on
## them, so a scene without lights is black:
##
## ```roc
## lighting: [Ambient(Color.gray(0.2)), Directional({ color: Color.white, direction: Vector3.forward })]
## ```
Light := [
	## Light from everywhere at once, falling equally on every side of every
	## shape.
	Ambient(Color),
	## Parallel light shining in one direction, like the sun. A side is lit
	## fully when it faces against the direction, and not at all when it faces
	## away. The direction does not need length 1. Only the first 8 directional
	## lights are used.
	Directional({ color : Color, direction : Vector3 }),
].{
	## A gray ambient light plus a gray directional light shining away from the
	## viewer, the same as `lights()` in p5.js.
	default : List(Light)
	default = [
		Ambient(Color.gray(0.5)),
		Directional({ color: Color.gray(0.5), direction: Vector3.forward }),
	]
}
