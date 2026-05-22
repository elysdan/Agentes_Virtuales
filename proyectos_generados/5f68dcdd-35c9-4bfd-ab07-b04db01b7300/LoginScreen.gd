extends Control

## URL base del servidor de autenticación de forma segura
@export var api_base_url: String = "https://api.cybermainframe.internal/v1"

# Enlaces tipados estáticos (Godot 4 Type-Safe)
@onready var email_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/EmailInput
@onready var password_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/PasswordInput
@onready var captcha_texture: TextureRect = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CaptchaHBox/CaptchaTexture
@onready var captcha_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CaptchaInput
@onready var submit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SubmitButton
@onready var refresh_captcha_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CaptchaHBox/RefreshCaptchaButton
@onready var status_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/StatusLabel
@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer

# Clientes HTTP aislados
var _captcha_client: HTTPRequest
var _auth_client: HTTPRequest
var _refresh_client: HTTPRequest

# Almacenamiento aislado en memoria RAM (No persistido en disco)
var _access_token: String = ""
var _current_captcha_id: String = ""
var _session_cookie: String = ""

# El nombre exacto de la cookie que buscamos para evitar colisiones con proxys/load balancers
const TARGET_SESSION_COOKIE_NAME = "refreshToken"

# Semáforo de control con setters reactivos para la UI
var _is_submitting: bool = false:
	set(value):
		_is_submitting = value
		_update_ui_interaction_state()

func _ready() -> void:
	_setup_visual_styles()
	_instantiate_network_clients()
	
	refresh_captcha_btn.pressed.connect(get_new_captcha)
	submit_button.pressed.connect(_on_submit_pressed)
	
	# Carga inicial segura
	get_new_captcha()

## Inicializa y blinda los clientes de red con Timeouts estrictos
func _instantiate_network_clients() -> void:
	_captcha_client = HTTPRequest.new()
	_auth_client = HTTPRequest.new()
	_refresh_client = HTTPRequest.new()
	
	# Solución 3.B: Fijamos límites de tiempo estrictos (en segundos)
	_captcha_client.timeout = 8.0
	_auth_client.timeout = 12.0  # bcrypt requiere más tolerancia, pero jamás infinito
	_refresh_client.timeout = 8.0
	
	add_child(_captcha_client)
	add_child(_auth_client)
	add_child(_refresh_client)
	
	# Desacoplamiento total de señales
	_captcha_client.request_completed.connect(_on_captcha_response_received)
	_auth_client.request_completed.connect(_on_auth_response_received)
	_refresh_client.request_completed.connect(_on_refresh_response_received)

func _setup_visual_styles() -> void:
	status_label.text = ""
	panel_container.pivot_offset = panel_container.size / 2.0

## Bloquea o desbloquea interacciones para evitar Double-Submit y Race Conditions
func _update_ui_interaction_state() -> void:
	var allowed = !_is_submitting
	submit_button.disabled = _is_submitting
	refresh_captcha_btn.disabled = _is_submitting
	email_input.editable = allowed
	password_input.editable = allowed
	captcha_input.editable = allowed
	
	if _is_submitting:
		submit_button.text = "ESTABLISHING ENCRYPTED LINK..."
	else:
		submit_button.text = "INITIALIZE SYSTEM ACCESS"

# --- MÓDULO CAPTCHA CON PARSER ROBUSTO (QA 4.C) ---

func get_new_captcha() -> void:
	if _is_submitting: return
	
	status_label.text = "Generating dynamic handshake..."
	status_label.add_theme_color_override("font_color", Color("85929e"))
	
	var headers = ["Accept: application/json"]
	var error = _captcha_client.request(
		api_base_url + "/auth/captcha", 
		headers, 
		HTTPClient.METHOD_GET
	)
	
	if error != OK:
		_show_ui_error("Network Dispatch Error")

func _on_captcha_response_received(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_TIMEOUT:
		_show_ui_error("Captcha request timed out.")
		return
		
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_show_ui_error("Failed to query Security Engine.")
		return
		
	var body_string = body.get_string_from_utf8()
	var response = JSON.parse_string(body_string)
	
	if response is Dictionary and response.has("captchaId") and response.has("captchaImage"):
		_current_captcha_id = response["captchaId"]
		_render_captcha_svg_data(response["captchaImage"])
		status_label.text = ""
	else:
		_show_ui_error("Invalid visual security response structure.")

## Solución 4.C: Preprocesa el SVG antes de enviarlo al motor gráfico de Godot
func _render_captcha_svg_data(svg_string: String) -> void:
	# svg-captcha utiliza elementos de estilo inline y ruido vectorial que rompen a Godot.
	# Hacemos una limpieza básica regex para estandarizar el SVG en memoria antes de cargarlo.
	var clean_svg = svg_string
	
	# Reemplazamos filtros de distorsión complejos incompatibles por trazos crudos definidos
	clean_svg = clean_svg.replace("filter: url(#linearGrey);", "")
	clean_svg = clean_svg.replace("filter:url(#alpha);", "")
	
	var img = Image.new()
	var error = img.load_svg_from_string(clean_svg, 1.2) # Escalamos un poco el raster para ganar legibilidad
	
	if error == OK:
		var texture = ImageTexture.create_from_image(img)
		captcha_texture.texture = texture
		captcha_input.text = "" 
	else:
		# Fallback visual de emergencia en caso de fallo crítico en el parser de Godot
		_show_ui_error("Rasterization Error: Retrying vector compilation...")
		get_new_captcha()

# --- MÓDULO AUTENTICACIÓN ---

func _on_submit_pressed() -> void:
	if _is_submitting: return
	
	var email = email_input.text.strip_edges()
	var password = password_input.text
	var captcha_solution = captcha_input.text.strip_edges()
	
	if email.is_empty() or password.is_empty() or captcha_solution.is_empty():
		_trigger_shake_animation()
		_show_ui_error("All credentials and verifications required")
		return
		
	_is_submitting = true
	status_label.text = "Synchronizing keys with mainframe..."
	status_label.add_theme_color_override("font_color", Color("3498db"))
	
	var payload = {
		"email": email,
		"password": password,
		"captchaId": _current_captcha_id,
		"captchaSolution": captcha_solution
	}
	
	var headers = [
		"Content-Type: application/json",
		"Accept: application/json"
	]
	
	if not _session_cookie.is_empty():
		headers.append("Cookie: " + _session_cookie)
		
	var error = _auth_client.request(
		api_base_url + "/auth/login", 
		headers, 
		HTTPClient.METHOD_POST, 
		JSON.stringify(payload)
	)
	
	if error != OK:
		_is_submitting = false
		_show_ui_error("Hardware Dispatch Link Failure")

func _on_auth_response_received(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_submitting = false
	
	# Solución 3.B: Manejo de errores de transporte de bajo nivel y sockets zombies
	if result == HTTPRequest.RESULT_TIMEOUT:
		_trigger_shake_animation()
		_show_ui_error("Mainframe timeout: Server took too long to respond.")
		return
	elif result != HTTPRequest.RESULT_SUCCESS:
		_trigger_shake_animation()
		_show_ui_error("Loss of signal: Network route inaccessible.")
		return
		
	var body_string = body.get_string_from_utf8()
	var response = JSON.parse_string(body_string)
	
	# Interceptamos y validamos la cookie de forma ultra-segura
	_intercept_and_parse_cookies(headers)
	
	match response_code:
		200, 201:
			_handle_success_sequence(response)
		400:
			_trigger_shake_animation()
			var msg = "Verification solution rejected."
			if response is Dictionary and response.has("error"):
				msg = response["error"]
			_show_ui_error(msg)
			get_new_captcha()
		401:
			_trigger_shake_animation()
			_show_ui_error("Access Denied: Invalid parameters.")
			get_new_captcha()
		_:
			_trigger_shake_animation()
			_show_ui_error("Server Error: Anomaly Code " + str(response_code))
			get_new_captcha()

func _handle_success_sequence(response: Variant) -> void:
	if response is Dictionary and response.has("accessToken"):
		_access_token = response["accessToken"]
	
	status_label.add_theme_color_override("font_color", Color("2ecc71"))
	status_label.text = "Access Authorized. Mounting mainframe..."
	
	# Transición premium: escalado y fade con tweens nativos
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel_container, "modulate:a", 0.0, 0.45)
	tween.tween_property(panel_container, "scale", Vector2(0.96, 0.96), 0.45)
	
	await tween.finished
	print("[SYSTEM] Token loaded safely into runtime RAM. Initializing scene transition.")

# --- PARSER DE COOKIES ULTRA DEFENSIVO (QA 3.A) ---

## Solución 3.A: Evita la sobrescritura destructiva de cookies por proxys o firewalls externos
func _intercept_and_parse_cookies(headers: PackedStringArray) -> void:
	var regex = RegEx.new()
	# Buscamos de forma estricta la cookie correspondiente a nuestro token de sesión
	var pattern = "(?i)^set-cookie:\\s*(" + TARGET_SESSION_COOKIE_NAME + ")=([^;]+)"
	var err = regex.compile(pattern)
	
	if err != OK:
		print("[ERROR] Fallo al compilar el motor regex de seguridad de cookies.")
		return

	for header in headers:
		var match_data = regex.search(header)
		if match_data:
			# Extraemos la clave y el valor exacto de la cookie autorizada
			var cookie_name = match_data.get_string(1)
			var cookie_value = match_data.get_string(2)
			
			_session_cookie = cookie_name + "=" + cookie_value
			print("[SECURITY] Captured authorized session cookie safely: ", cookie_name)
			return # Ya encontramos la cookie legítima, podemos salir.

# --- MICRO-INTERACCIONES VISUALES (JUICE) ---

func _show_ui_error(msg: String) -> void:
	status_label.add_theme_color_override("font_color", Color("e74c3c"))
	status_label.text = msg

## Efecto de rebote elástico dinámico ante fallos de autorización
func _trigger_shake_animation() -> void:
	var original_pos = panel_container.position
	var tween = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	for i in range(5):
		var displacement = Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 4.0))
		tween.tween_property(panel_container, "position", original_pos + displacement, 0.04)
		
	tween.tween_property(panel_container, "position", original_pos, 0.04)