import Event

## Flat, so the host never has to build the nested `Event` itself.
HostEvent := {
	kind : [Key, MouseButton, MouseMotion, Scroll, Tick],
	code : Str,
	character : Str,
	button : U8,
	down : Bool,
	shift : Bool,
	ctrl : Bool,
	alt : Bool,
	meta : Bool,
	x : F64,
	y : F64,
	scroll_x : F64,
	scroll_y : F64,
	delta_seconds : F64,
}.{
	to_event : HostEvent -> Event
	to_event = |host| {
		position = { x: host.x, y: host.y }
		modifiers = {
			shift: state(host.shift),
			ctrl: state(host.ctrl),
			alt: state(host.alt),
			meta: state(host.meta),
		}
		match host.kind {
			Key => Key({ key: key(host.code, host.character), state: state(host.down), modifiers })
			MouseButton => Mouse(Button({ button: mouse_button(host.button), position, state: state(host.down), modifiers }))
			MouseMotion => Mouse(Motion(position))
			Scroll => Mouse(Scroll({ delta: { x: host.scroll_x, y: host.scroll_y }, position, modifiers }))
			Tick => Tick({ delta_seconds: host.delta_seconds })
		}
	}
}

state : Bool -> Event.State
state = |down| if down Down else Up

mouse_button : U8 -> Event.Mouse.Button
mouse_button = |button|
	match button {
		0 => Left
		1 => Middle
		2 => Right
		other => Additional(other)
	}

key : Str, Str -> Event.Key
key = |keyboard_event_code, character|
	match keyboard_event_code {
		"Space" => Special(Space)
		"Escape" => Special(Escape)
		"F1" => Special(F1)
		"F2" => Special(F2)
		"F3" => Special(F3)
		"F4" => Special(F4)
		"F5" => Special(F5)
		"F6" => Special(F6)
		"F7" => Special(F7)
		"F8" => Special(F8)
		"F9" => Special(F9)
		"F10" => Special(F10)
		"F11" => Special(F11)
		"F12" => Special(F12)
		"F13" => Special(F13)
		"F14" => Special(F14)
		"F15" => Special(F15)
		"F16" => Special(F16)
		"F17" => Special(F17)
		"F18" => Special(F18)
		"F19" => Special(F19)
		"F20" => Special(F20)
		"F21" => Special(F21)
		"F22" => Special(F22)
		"F23" => Special(F23)
		"F24" => Special(F24)
		"ArrowUp" => Special(Up)
		"ArrowDown" => Special(Down)
		"ArrowLeft" => Special(Left)
		"ArrowRight" => Special(Right)
		"Tab" => Special(Tab)
		"Enter" => Special(Enter)
		"Backspace" => Special(Backspace)
		"Insert" => Special(Insert)
		"NumLock" => Special(NumLock)
		"Delete" => Special(Delete)
		"PageUp" => Special(PageUp)
		"PageDown" => Special(PageDown)
		"Home" => Special(Home)
		"End" => Special(End)
		"ShiftLeft" => Special(ShiftLeft)
		"ShiftRight" => Special(ShiftRight)
		"ControlLeft" => Special(CtrlLeft)
		"ControlRight" => Special(CtrlRight)
		"AltLeft" => Special(AltLeft)
		"AltRight" => Special(AltRight)
		"MetaLeft" => Special(MetaLeft)
		"MetaRight" => Special(MetaRight)
		"CapsLock" => Special(CapsLock)
		"ContextMenu" => Special(ContextMenu)
		"PrintScreen" => Special(PrintScreen)
		"ScrollLock" => Special(ScrollLock)
		"Pause" => Special(Pause)
		"Numpad0" => Special(NumPad0)
		"Numpad1" => Special(NumPad1)
		"Numpad2" => Special(NumPad2)
		"Numpad3" => Special(NumPad3)
		"Numpad4" => Special(NumPad4)
		"Numpad5" => Special(NumPad5)
		"Numpad6" => Special(NumPad6)
		"Numpad7" => Special(NumPad7)
		"Numpad8" => Special(NumPad8)
		"Numpad9" => Special(NumPad9)
		"NumpadDivide" => Special(NumPadDivide)
		"NumpadMultiply" => Special(NumPadMultiply)
		"NumpadSubtract" => Special(NumPadSubtract)
		"NumpadAdd" => Special(NumPadAdd)
		"NumpadDecimal" => Special(NumPadDecimal)
		"NumpadEqual" => Special(NumPadEqual)
		"NumpadEnter" => Special(NumPadEnter)
		_ => if Str.is_empty(character) Unknown(keyboard_event_code) else Char(character)
	}
