## Something that happened, passed to `update`.
##
## ```roc
## update = |model, event|
## 	match event {
## 		Tick({ delta_seconds }) => { ..model, x: model.x + speed * delta_seconds }
## 		Key({ key: Special(Space), state: Down, .. }) => { ..model, jumping: Bool.true }
## 		_ => model
## 	}
## ```
Event := [
	## Arrives once per frame of the browser. `delta_seconds` is the time since
	## the previous frame, so multiplying speeds by it gives the same motion at any
	## frame rate.
	Tick({ delta_seconds : F64 }),
	## A key was pressed or released. Holding a key does not repeat the event.
	Key({ key : Event.Key, state : Event.State, modifiers : Event.Modifiers }),
	## The mouse did something over the canvas.
	Mouse(Event.Mouse),
].{
	is_eq : _
	to_hash : _

	Mouse := [
		## The mouse moved over the canvas.
		Motion(Event.Mouse.Position),
		## A button was pressed or released. A release is reported even outside
		## the canvas, if the press started on it.
		Button({ button : Event.Mouse.Button, position : Event.Mouse.Position, state : Event.State, modifiers : Event.Modifiers }),
		## The wheel turned over the canvas. `delta` is in pixels and is positive
		## when scrolling up.
		Scroll({ delta : F64, position : Event.Mouse.Position, modifiers : Event.Modifiers }),
	].{
		is_eq : _
		to_hash : _

		Button := [
			Left,
			Middle,
			Right,
			## Any other button, numbered as the browser's
			## [`button`](https://developer.mozilla.org/en-US/docs/Web/API/MouseEvent/button).
			Additional(U8),
		].{
			is_eq : _
			to_hash : _
		}

		## Where the mouse is, in the same coordinates as shapes: the origin is the
		## middle of the canvas, `x` points right and `y` points up.
		Position := {
			x : F64,
			y : F64,
		}.{
			is_eq : _
			to_hash : _
		}
	}

	Key := [
		## A key that types a character, such as `Char("a")`.
		Char(Str),
		## A key that does not type a character, such as `Space` or `Enter`.
		Special(Event.Key.Special),
		## Any other key, with the browser's
		## [`code`](https://developer.mozilla.org/en-US/docs/Web/API/KeyboardEvent/code) for it.
		Unknown(Str),
	].{
		is_eq : _
		to_hash : _

		Special := [
			Space,
			Escape,
			F1,
			F2,
			F3,
			F4,
			F5,
			F6,
			F7,
			F8,
			F9,
			F10,
			F11,
			F12,
			F13,
			F14,
			F15,
			F16,
			F17,
			F18,
			F19,
			F20,
			F21,
			F22,
			F23,
			F24,
			Up,
			Down,
			Left,
			Right,
			Tab,
			Enter,
			Backspace,
			Insert,
			NumLock,
			Delete,
			PageUp,
			PageDown,
			Home,
			End,
			ShiftLeft,
			ShiftRight,
			CtrlLeft,
			CtrlRight,
			AltLeft,
			AltRight,
			MetaLeft,
			MetaRight,
			CapsLock,
			ContextMenu,
			PrintScreen,
			ScrollLock,
			Pause,
			NumPad0,
			NumPad1,
			NumPad2,
			NumPad3,
			NumPad4,
			NumPad5,
			NumPad6,
			NumPad7,
			NumPad8,
			NumPad9,
			NumPadDivide,
			NumPadMultiply,
			NumPadSubtract,
			NumPadAdd,
			NumPadDecimal,
			NumPadEqual,
			NumPadEnter,
		].{
			is_eq : _
			to_hash : _
		}
	}

	## Whether a key or button is pressed (`Down`) or released (`Up`).
	State := [
		Up,
		Down,
	].{
		is_eq : _
		to_hash : _
	}

	## Which modifier keys were held when the event happened.
	Modifiers := {
		shift : Event.State,
		ctrl : Event.State,
		alt : Event.State,
		meta : Event.State,
	}.{
		is_eq : _
		to_hash : _
	}
}
