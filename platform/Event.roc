Event := [
	Tick({ delta_seconds : F64 }),
	Key({ key : Event.Key, state : Event.State, modifiers : Event.Modifiers }),
	Mouse(Event.Mouse),
].{
	is_eq : _
	to_hash : _

	Mouse := [
		Motion(Event.Mouse.Position),
		Button({ button : Event.Mouse.Button, position : Event.Mouse.Position, state : Event.State, modifiers : Event.Modifiers }),
		Scroll({ delta : F64, position : Event.Mouse.Position, modifiers : Event.Modifiers }),
	].{
		is_eq : _
		to_hash : _

		Button := [
			Left,
			Middle,
			Right,
			Additional(U8),
		].{
			is_eq : _
			to_hash : _
		}

		Position := {
			x : F64,
			y : F64,
		}.{
			is_eq : _
			to_hash : _
		}
	}

	Key := [
		Char(Str),
		Special(Event.Key.Special),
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

	State := [
		Up,
		Down,
	].{
		is_eq : _
		to_hash : _
	}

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
