extends Node
## Configuración persistente de vídeo, audio e interfaz.

signal settings_changed

const Frame := preload("res://Scripts/UI/window_frame.gd")
const SAVE_PATH := "user://settings.cfg"
const UNFOCUSED_FPS := 15
## Por encima, la barra del ejército y los botones ya no caben bien sobre el campo.
const UI_SCALE_MIN := 80
const UI_SCALE_MAX := 120
enum WindowMode { VENTANA, PANTALLA_COMPLETA, SIN_BORDES }
const WINDOW_MODE_NAMES := ["Ventana", "Pantalla completa", "Ventana sin bordes"]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1280, 800), Vector2i(1680, 1050), Vector2i(1920, 1200), Vector2i(2560, 1600), Vector2i(2560, 1080), Vector2i(3440, 1440)]
const FPS_LIMITS: Array[int] = [30, 60, 75, 90, 120, 144, 165, 240, -1, 0]

var window_mode: int = WindowMode.VENTANA
var resolution: Vector2i = Vector2i(1280, 720)
var monitor: int = 0
var vsync: bool = true
var vsync_mode: int = 1
var max_fps: int = 0
var ui_scale: int = 100
var show_fps: bool = false
var background_saver: bool = false   ## Baja a UNFOCUSED_FPS mientras se usa otra ventana
var master_volume: int = 100
var music_volume: int = 100
var sfx_volume: int = 100
var persist: bool = true
var _previous_video: Dictionary = {}
var _resize_timer: Timer
var _audio_save_timer: Timer
var _fps_label: Label
var _fps_elapsed: float = 0.0
var frame: Frame                     ## Barra propia del modo «Ventana» (solo en Windows); null si no hay
var _keep_width := false             ## El combate pide 16:9 con franjas negras
var _applying: bool = false
var _applied_size := Vector2i.ZERO ## El último tamaño conocido: si no cambia, no hay nada que recordar
var _window_focused: bool = true
var _last_fullscreen_mode: int = WindowMode.SIN_BORDES

func _ready() -> void:
	load_settings()
	if not _is_headless():
		DisplayServer.screen_set_keep_on(true)
		if OS.has_feature("mobile"):
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_resize_timer = Timer.new()
	_resize_timer.one_shot = true
	_resize_timer.wait_time = 0.5
	_resize_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_resize_timer)
	_resize_timer.timeout.connect(_remember_size)
	_audio_save_timer = Timer.new()
	_audio_save_timer.one_shot = true
	_audio_save_timer.wait_time = 0.35
	_audio_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_audio_save_timer.timeout.connect(_save_if_confirmed)
	add_child(_audio_save_timer)
	get_window().size_changed.connect(_on_size_changed)
	var layer := CanvasLayer.new()
	layer.layer = 128
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_fps_label = UiKit.label("", 17, UiKit.TEXT)
	_fps_label.position = Vector2(8, 8)
	layer.add_child(_fps_label)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if persist:
		apply()
	else:
		set_process(show_fps)


func _exit_tree() -> void:
	if _audio_save_timer and not _audio_save_timer.is_stopped():
		_save_if_confirmed()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_window_focused = false
			_apply_fps_limit()
			_apply_mouse.call_deferred()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_window_focused = true
			_apply_fps_limit()
			_apply_mouse.call_deferred()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if not _previous_video.is_empty():
				revert_video_change()
			elif persist:
				_remember_size()
				save_settings()
		NOTIFICATION_APPLICATION_PAUSED:
			if persist and _previous_video.is_empty():
				save_settings()


func _input(event: InputEvent) -> void:
	if not has_own_window() or not _previous_video.is_empty():
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	var is_f11: bool = key.keycode == KEY_F11 and not key.alt_pressed and not key.ctrl_pressed and not key.shift_pressed
	var is_alt_enter: bool = key.alt_pressed and not key.ctrl_pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER]
	if is_f11 or is_alt_enter:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


## Alterna entre ventana y pantalla completa (F11 / Alt+Enter en PC).
func toggle_fullscreen() -> void:
	if not has_own_window():
		return
	if window_mode == WindowMode.VENTANA:
		set_window_mode(_last_fullscreen_mode)
	else:
		_last_fullscreen_mode = window_mode
		set_window_mode(WindowMode.VENTANA)
	settings_changed.emit()


func _apply_fps_limit() -> void:
	var target: int = max_fps
	if target == -1:
		var refresh: float = 60.0 if _is_headless() else DisplayServer.screen_get_refresh_rate(clampi(monitor, 0, get_screen_count() - 1))
		target = roundi(refresh) if refresh > 0 else 60
	if background_saver and not _window_focused and not _is_headless() and not OS.has_feature("mobile"):
		Engine.max_fps = UNFOCUSED_FPS if target == 0 else mini(target, UNFOCUSED_FPS)
	else:
		Engine.max_fps = target


func _update_fps_position() -> void:
	if _fps_label == null or not is_inside_tree():
		return
	var m := UiKit.safe_margins(get_viewport())
	_fps_label.position = Vector2(8.0 + float(m.left), 8.0 + float(m.top))

func _process(delta: float) -> void:
	_fps_elapsed += delta
	if _fps_elapsed >= 0.5:
		_fps_elapsed = 0.0
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

## En el móvil y dentro del panel de juego de Godot, el tamaño no lo decide el juego.
func has_own_window() -> bool:
	return not (_is_headless() or OS.has_feature("mobile") or Engine.is_embedded_in_editor())

func get_screen_count() -> int:
	return 1 if _is_headless() else maxi(1, DisplayServer.get_screen_count())

## La resolución del monitor elegido: la que se usa a pantalla completa.
func get_native_resolution() -> Vector2i:
	return Vector2i(1920, 1080) if _is_headless() else DisplayServer.screen_get_size(clampi(monitor, 0, get_screen_count() - 1))

## Tamaños de ventana que caben en el monitor con su barra de título, y al final el del propio monitor (maximizada).
func get_resolutions() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if _is_headless():
		result.assign(RESOLUTIONS)
		return result
	for r: Vector2i in RESOLUTIONS:
		if fits_window(r):
			result.append(r)
	result.erase(get_native_resolution())
	result.append(get_native_resolution())
	return result

## Alto de la barra de título (0 si ahora mismo no hay).
func _title_height() -> int:
	if OS.has_feature("windows") and has_own_window():
		return Frame.height(clampi(monitor, 0, get_screen_count() - 1))
	return get_window().position.y - get_window().get_position_with_decorations().y

func fits_window(size: Vector2i) -> bool:
	var room := DisplayServer.screen_get_usable_rect(clampi(monitor, 0, get_screen_count() - 1)).size
	return size.x <= room.x and size.y + _title_height() <= room.y

func apply() -> void:
	get_window().content_scale_factor = float(ui_scale) / 100.0
	_apply_fps_display()
	_apply_audio("Master", master_volume)
	_apply_audio("Music", music_volume)
	_apply_audio("SFX", sfx_volume)
	_apply_fps_limit()
	_apply_vsync()
	_apply_window()


func _apply_fps_display() -> void:
	if _fps_label:
		_fps_label.visible = show_fps
		_update_fps_position()
	set_process(show_fps)


func _apply_vsync() -> void:
	if not _is_headless():
		DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE][vsync_mode])


## Tamaño de la zona de juego: la ventana sin su barra. Es lo que Ajustes llama «resolución».
func game_size() -> Vector2i:
	return get_window().size - Vector2i(0, frame.bar if frame else 0)

## Encuadre fijo de 16:9 con franjas negras (combate) o pantalla llena (todo lo demás).
func set_keep_width(enabled: bool) -> void:
	var win := get_window()
	if frame:
		_keep_width = enabled
		frame.fit(enabled)
	elif win.content_scale_aspect == (Window.CONTENT_SCALE_ASPECT_EXPAND if enabled else Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH):
		_keep_width = enabled
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH if enabled else Window.CONTENT_SCALE_ASPECT_EXPAND

func _apply_window() -> void:
	if not has_own_window():
		return
	_applying = true
	var win := get_window()
	var screen := clampi(monitor, 0, get_screen_count() - 1)
	if frame and window_mode != WindowMode.VENTANA:
		frame.detach()
		frame.queue_free()
		frame = null
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH if _keep_width else Window.CONTENT_SCALE_ASPECT_EXPAND
	match window_mode:
		WindowMode.PANTALLA_COMPLETA:
			win.current_screen = screen
			win.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		WindowMode.SIN_BORDES:
			win.current_screen = screen
			win.mode = Window.MODE_FULLSCREEN
		_:
			win.mode = Window.MODE_WINDOWED
			if OS.has_feature("windows") and not frame:
				frame = Frame.new()
				add_child(frame)
			if frame:
				frame.maximized = false
			var usable := DisplayServer.screen_get_usable_rect(screen)
			usable = usable.grow_side(SIDE_TOP, -_title_height()) # la barra de título, siempre a la vista
			var fits := fits_window(resolution)
			var size := resolution if fits else Vector2i(Vector2(usable.size) * 0.8)
			if frame:
				usable = DisplayServer.screen_get_usable_rect(screen)
				size.y += _title_height()
			win.position = usable.position + Vector2i(Vector2(usable.size - size) / 2.0)
			win.size = size
			if not fits: # la del propio monitor no cabe con la barra de tareas: llena todo lo que hay
				if frame:
					frame.maximize()
				else:
					win.mode = Window.MODE_MAXIMIZED
	if frame:
		frame.fit(_keep_width)
	_applied_size = win.size
	_applying = false
	_apply_mouse()

## Lo que distingue los dos modos: en «Pantalla completa» el ratón no sale del juego y sin bordes pasa al otro monitor.
## Al cambiar de ventana (Alt+Tab) se suelta, y al volver se queda otra vez dentro.
func _apply_mouse() -> void:
	if not has_own_window():
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # soltarlo antes: si cambió de monitor, seguiría atado al anterior
	if window_mode == WindowMode.PANTALLA_COMPLETA and _window_focused and get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED

func _apply_audio(bus: String, volume: int) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus)
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_mute(idx, volume == 0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(float(volume) / 100.0))

func _on_size_changed() -> void:
	if frame and not _applying:
		frame.fit(_keep_width)
	_update_fps_position()
	if not _applying and persist and has_own_window() and window_mode == WindowMode.VENTANA and _previous_video.is_empty():
		_resize_timer.start()

## Solo si la persona ha estirado o maximizado la ventana: otros avisos (entrar en combate, la escala) no la cambian.
func _remember_size() -> void:
	_resize_timer.stop()
	var win := get_window()
	if not has_own_window() or window_mode != WindowMode.VENTANA or not _previous_video.is_empty() \
			or win.size == _applied_size or win.mode not in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED]:
		return
	_applied_size = win.size
	var maximized := frame.maximized if frame else win.mode == Window.MODE_MAXIMIZED
	monitor = win.current_screen
	resolution = get_native_resolution() if maximized else game_size()
	save_settings()
	settings_changed.emit()

func begin_video_change() -> void:
	if _resize_timer:
		_resize_timer.stop()
	if _previous_video.is_empty():
		_previous_video = {"mode": window_mode, "resolution": resolution, "monitor": monitor}

func confirm_video_change() -> void:
	_previous_video.clear()
	if persist:
		save_settings()

func revert_video_change() -> void:
	if _previous_video.is_empty():
		return
	window_mode = _previous_video.mode
	resolution = _previous_video.resolution
	monitor = _previous_video.monitor
	_previous_video.clear()
	_commit_window()

func set_window_mode(value: int) -> void:
	window_mode = clampi(value, 0, 2)
	_commit_window()


func set_resolution(value: Vector2i) -> void:
	if value.x > 0 and value.y > 0:
		resolution = value
		_commit_window()


func set_monitor(value: int) -> void:
	monitor = clampi(value, 0, get_screen_count() - 1)
	_commit_window()


func set_vsync_mode(value: int) -> void:
	vsync_mode = clampi(value, 0, 2)
	vsync = vsync_mode != 0
	_apply_vsync()
	_save_if_confirmed()


func set_max_fps(value: int) -> void:
	max_fps = maxi(-1, value)
	_apply_fps_limit()
	_save_if_confirmed()


func set_ui_scale(value: int) -> void:
	ui_scale = clampi(value, UI_SCALE_MIN, UI_SCALE_MAX)
	get_window().content_scale_factor = float(ui_scale) / 100.0
	_update_fps_position()
	_save_if_confirmed()


func set_show_fps(value: bool) -> void:
	show_fps = value
	_apply_fps_display()
	_save_if_confirmed()


func set_background_saver(value: bool) -> void:
	background_saver = value
	_apply_fps_limit()
	_save_if_confirmed()


## El sonido responde en directo. Agrupamos las escrituras mientras se arrastra el deslizador.
func set_volume(bus: String, value: int) -> void:
	var volume := clampi(value, 0, 100)
	match bus:
		"Master": master_volume = volume
		"Music": music_volume = volume
		"SFX": sfx_volume = volume
		_: return
	_apply_audio(bus, volume)
	if persist:
		_audio_save_timer.start()


func _commit_window() -> void:
	if persist:
		_apply_window()
		_apply_fps_limit()
		_save_if_confirmed()


func _save_if_confirmed() -> void:
	if persist and _previous_video.is_empty():
		save_settings()


func save_settings() -> void:
	if _audio_save_timer:
		_audio_save_timer.stop()
	var cf := ConfigFile.new()
	for key: String in ["window_mode", "resolution", "monitor", "vsync_mode", "max_fps", "show_fps", "background_saver"]:
		cf.set_value("video", key, get(key))
	cf.set_value("video", "vsync", vsync)
	for key: String in ["master_volume", "music_volume", "sfx_volume"]:
		cf.set_value("audio", key, get(key))
	cf.set_value("interface", "ui_scale", ui_scale)
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	var tmp := path + ".tmp"
	var backup := path + ".bak"
	var err := cf.save(SAVE_PATH + ".tmp")
	if err != OK:
		push_error("No se pudo guardar la configuración temporal: %s" % error_string(err))
		return
	var had_previous := FileAccess.file_exists(path)
	if had_previous:
		var copy_err := DirAccess.copy_absolute(path, backup)
		if copy_err != OK:
			push_error("No se pudo crear la copia de seguridad de la configuración: %s" % error_string(copy_err))
			return
		var remove_err := DirAccess.remove_absolute(path)
		if remove_err != OK:
			push_error("No se pudo reemplazar la configuración: %s" % error_string(remove_err))
			return
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("No se pudo guardar la configuración: %s" % error_string(err))
		if had_previous:
			DirAccess.copy_absolute(backup, path)

func load_settings() -> void:
	if not persist:
		return
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		if cf.load(SAVE_PATH + ".bak") != OK:
			return
		push_warning("SettingsManager: configuración principal ilegible; restaurada desde copia de seguridad")
	window_mode = clampi(int(cf.get_value("video", "window_mode", window_mode)), 0, 2)
	var r: Variant = cf.get_value("video", "resolution", resolution)
	if r is Vector2i and r.x > 0 and r.y > 0:
		resolution = r
	monitor = clampi(int(cf.get_value("video", "monitor", monitor)), 0, get_screen_count() - 1)
	vsync_mode = clampi(int(cf.get_value("video", "vsync_mode", 1 if bool(cf.get_value("video", "vsync", true)) else 0)), 0, 2)
	vsync = vsync_mode != 0
	max_fps = maxi(-1, int(cf.get_value("video", "max_fps", max_fps)))
	show_fps = bool(cf.get_value("video", "show_fps", show_fps))
	background_saver = bool(cf.get_value("video", "background_saver", background_saver))
	ui_scale = clampi(int(cf.get_value("interface", "ui_scale", ui_scale)), UI_SCALE_MIN, UI_SCALE_MAX)
	master_volume = clampi(int(cf.get_value("audio", "master_volume", master_volume)), 0, 100)
	music_volume = clampi(int(cf.get_value("audio", "music_volume", music_volume)), 0, 100)
	sfx_volume = clampi(int(cf.get_value("audio", "sfx_volume", sfx_volume)), 0, 100)
