extends Node
## Mapa de ações do jogo (autoload "GameInput", carrega antes dos demais).
##
## Registra no InputMap ações que funcionam com teclado, mouse/toque (o joystick
## virtual escreve direto em Player.touch_move) e gamepad:
##   - mover: WASD / setas / analógico esquerdo (eixos 0 e 1, analógico) / D-pad
##   - atacar: Espaço / botão A (0)
##   - interagir: E / botão B (1)
##   - poção: Q / botão Y (3)
##   - habilidades 1..8: teclas 1..8 / X (2), LB (9), RB (10), LT (eixo 4),
##     RT (eixo 5), L3 (7), R3 (8), Back (4)
##   - pausa: Esc / Start (6)
## O analógico usa deadzone de 0.25 (o valor é reescalado pelo Godot, então
## meia inclinação = meia velocidade). Eventos de gamepad usam device = -1,
## ou seja, valem para qualquer controle conectado.

const ACTIONS := [
	["move_left", 0.25], ["move_right", 0.25], ["move_up", 0.25], ["move_down", 0.25],
	["attack", 0.5], ["interact", 0.5], ["potion", 0.5], ["pause", 0.5],
	["skill_1", 0.5], ["skill_2", 0.5], ["skill_3", 0.5], ["skill_4", 0.5],
	["skill_5", 0.5], ["skill_6", 0.5], ["skill_7", 0.5], ["skill_8", 0.5],
]

## Botões do gamepad por ação (padrão Xbox/XInput: A=0, B=1, X=2, Y=3, Back=4,
## Start=6, L3=7, R3=8, LB=9, RB=10, D-pad = 11..14).
const PAD_BUTTONS := {
	"attack": JOY_BUTTON_A,
	"interact": JOY_BUTTON_B,
	"potion": JOY_BUTTON_Y,
	"pause": JOY_BUTTON_START,
	"skill_1": JOY_BUTTON_X,
	"skill_2": JOY_BUTTON_LEFT_SHOULDER,
	"skill_3": JOY_BUTTON_RIGHT_SHOULDER,
	"skill_6": JOY_BUTTON_LEFT_STICK,
	"skill_7": JOY_BUTTON_RIGHT_STICK,
	"skill_8": JOY_BUTTON_BACK,
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"move_up": JOY_BUTTON_DPAD_UP,
	"move_down": JOY_BUTTON_DPAD_DOWN,
}

## Gatilhos analógicos (eixo, direção) para habilidades 4 e 5.
const PAD_TRIGGERS := {
	"skill_4": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"skill_5": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}

## Analógico esquerdo: (eixo X negativo, X positivo, Y negativo, Y positivo).
const PAD_STICK := [
	["move_left", JOY_AXIS_LEFT_X, -1.0],
	["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_up", JOY_AXIS_LEFT_Y, -1.0],
	["move_down", JOY_AXIS_LEFT_Y, 1.0],
]

## Teclas de cada ação (physical_keycode: funciona em qualquer layout).
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_SPACE],
	"interact": [KEY_E],
	"potion": [KEY_Q],
	"pause": [KEY_ESCAPE],
	"skill_1": [KEY_1], "skill_2": [KEY_2], "skill_3": [KEY_3], "skill_4": [KEY_4],
	"skill_5": [KEY_5], "skill_6": [KEY_6], "skill_7": [KEY_7], "skill_8": [KEY_8],
}


func _enter_tree() -> void:
	register_actions()


func register_actions() -> void:
	for spec in ACTIONS:
		var action_name: String = spec[0]
		var deadzone: float = spec[1]
		if InputMap.has_action(action_name):
			InputMap.erase_action(action_name)
		InputMap.add_action(action_name, deadzone)
		for code in KEYS.get(action_name, []):
			InputMap.action_add_event(action_name, _key_event(code))
		if PAD_BUTTONS.has(action_name):
			InputMap.action_add_event(action_name, _button_event(int(PAD_BUTTONS[action_name])))
		if PAD_TRIGGERS.has(action_name):
			var trig: Array = PAD_TRIGGERS[action_name]
			InputMap.action_add_event(action_name, _axis_event(int(trig[0]), float(trig[1])))
	for row in PAD_STICK:
		InputMap.action_add_event(str(row[0]), _axis_event(int(row[1]), float(row[2])))
	_register_ui_actions()


func apply_bindings(bindings: Dictionary) -> void:
	for spec in ACTIONS:
		var action_name: String = spec[0]
		if not InputMap.has_action(action_name):
			continue
		# remove apenas eventos de teclado; gamepad continua com o padrão
		for ev in InputMap.action_get_events(action_name).duplicate():
			if ev is InputEventKey:
				InputMap.action_erase_event(action_name, ev)
		var codes: Array = []
		if bindings.has(action_name):
			var raw = bindings[action_name]
			if typeof(raw) == TYPE_ARRAY:
				codes = raw
			elif typeof(raw) == TYPE_INT:
				codes = [raw]
		else:
			codes = KEYS.get(action_name, [])
		for code in codes:
			InputMap.action_add_event(action_name, _key_event(int(code)))


func rebind_action(action_name: String, keycode: int) -> void:
	if not InputMap.has_action(action_name):
		return
	for ev in InputMap.action_get_events(action_name).duplicate():
		if ev is InputEventKey:
			InputMap.action_erase_event(action_name, ev)
	InputMap.action_add_event(action_name, _key_event(keycode))


func get_binding_text(action_name: String) -> String:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var code := (ev as InputEventKey).physical_keycode
			if code == 0:
				code = (ev as InputEventKey).keycode
			if code != 0:
				return OS.get_keycode_string(code)
	return "—"


func action_label(action_name: String) -> String:
	var names := {
		"pt": {
			"move_left": "Mover à esquerda", "move_right": "Mover à direita",
			"move_up": "Mover para cima", "move_down": "Mover para baixo",
			"attack": "Atacar", "interact": "Interagir", "potion": "Poção", "pause": "Pausa",
			"skill_1": "Habilidade 1", "skill_2": "Habilidade 2", "skill_3": "Habilidade 3",
			"skill_4": "Habilidade 4", "skill_5": "Habilidade 5", "skill_6": "Habilidade 6",
			"skill_7": "Habilidade 7", "skill_8": "Habilidade 8",
		},
		"en": {
			"move_left": "Move left", "move_right": "Move right",
			"move_up": "Move up", "move_down": "Move down",
			"attack": "Attack", "interact": "Interact", "potion": "Potion", "pause": "Pause",
			"skill_1": "Skill 1", "skill_2": "Skill 2", "skill_3": "Skill 3",
			"skill_4": "Skill 4", "skill_5": "Skill 5", "skill_6": "Skill 6",
			"skill_7": "Skill 7", "skill_8": "Skill 8",
		},
	}
	var table: Dictionary = names.get(Loc.lang, names["pt"])
	return str(table.get(action_name, action_name))


func _register_ui_actions() -> void:
	# Permite navegar e ativar controles com gamepad (D-pad + botão A/B).
	var ui_events := {
		"ui_up": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP],
		"ui_down": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN],
		"ui_left": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT],
		"ui_right": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT],
		"ui_accept": [KEY_ENTER, KEY_SPACE, JOY_BUTTON_A],
		"ui_cancel": [KEY_ESCAPE, JOY_BUTTON_B],
	}
	for action in ui_events.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in (ui_events[action] as Array):
			var ev: InputEvent = null
			if code == JOY_BUTTON_A or code == JOY_BUTTON_B or code >= JOY_BUTTON_DPAD_UP:
				var b := InputEventJoypadButton.new()
				b.device = -1
				b.button_index = code
				b.pressed = true
				ev = b
			else:
				var k := InputEventKey.new()
				k.physical_keycode = code
				ev = k
			var exists := false
			for old_ev in InputMap.action_get_events(action):
				if old_ev.get_class() == ev.get_class() and old_ev.as_text() == ev.as_text():
					exists = true
					break
			if not exists:
				InputMap.action_add_event(action, ev)


func _key_event(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	return ev


func _button_event(button_index: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = -1
	ev.button_index = button_index
	ev.pressed = true
	return ev


func _axis_event(axis: int, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.device = -1
	ev.axis = axis
	ev.axis_value = value
	return ev
