extends Node
## Autoload "Game": tiene lo stato, salva in user:// (IndexedDB sul web) e fa avanzare la simulazione.
## Nel gioco online questo nodo diventerà il client che parla con il server autoritativo.

signal changed
signal toast(text: String, ok: bool)

const SAVE_PATH := "user://valfonda_save.json"
const Sim := preload("res://scripts/rules/sim.gd")

var state: Dictionary = {}
var _sim = Sim.new()
var time_offset := 0.0  # solo per i test del prototipo ("salta avanti")
var _save_timer := 0.0
var _tick := 0.0

func now() -> float:
	return Time.get_unix_time_from_system() + time_offset

func has_game() -> bool:
	return not state.is_empty()

func _ready() -> void:
	load_game()

func _process(delta: float) -> void:
	if state.is_empty():
		return
	_tick += delta
	if _tick >= 0.5:
		_tick = 0.0
		Sim.advance(state, now())
		changed.emit()
	_save_timer += delta
	if _save_timer > 10.0:
		_save_timer = 0.0
		save_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()

func new_game(faction: String, village_name: String, speed: float) -> void:
	time_offset = 0.0
	state = Sim.new_state(faction, village_name, now(), randi(), speed)
	save_game()
	changed.emit()

func reset() -> void:
	state = {}
	time_offset = 0.0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	changed.emit()

func save_game() -> void:
	if state.is_empty():
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"state": state, "offset": time_offset}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) == TYPE_DICTIONARY and data.has("state"):
		state = data.state
		time_offset = float(data.get("offset", 0.0))
		Sim.advance(state, now())

## Esegue un comando della simulazione: prima avanza il tempo, poi applica e notifica.
func cmd(method: String, args: Array = []) -> Dictionary:
	Sim.advance(state, now())
	var full := [state] + args + [now()]
	var res: Dictionary = _sim.callv(method, full)
	toast.emit(res.msg, res.ok)
	save_game()
	changed.emit()
	return res

func skip(hours: float) -> void:
	time_offset += hours * 3600.0
	Sim.advance(state, now())
	save_game()
	changed.emit()
