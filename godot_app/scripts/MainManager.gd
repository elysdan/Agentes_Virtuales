extends Node2D

@onready var chat_window = $CanvasLayer/ChatWindow
@onready var chat_history = $CanvasLayer/ChatWindow/VBoxContainer/RichTextLabel
@onready var input_text = $CanvasLayer/ChatWindow/VBoxContainer/TextEdit
@onready var send_button = $CanvasLayer/ChatWindow/VBoxContainer/HBoxContainer/Button
@onready var modo_option = $CanvasLayer/ChatWindow/VBoxContainer/HBoxContainer/ModoOption
@onready var http_request = HTTPRequest.new()
@onready var polling_http_request = HTTPRequest.new()
@onready var polling_timer = Timer.new()

var current_active_agent = ""
var current_workflow_id = ""
var last_message_count = 0

func _ready():
    if has_node("OficinaBackground"):
        $OficinaBackground.mouse_filter = Control.MOUSE_FILTER_IGNORE

    # Inicializar UI
    chat_window.hide()
    
    # Configurar el HTTPRequest principal
    add_child(http_request)
    http_request.request_completed.connect(_on_request_completed)
    
    # Configurar HTTPRequest y Timer para el polling
    add_child(polling_http_request)
    polling_http_request.request_completed.connect(_on_polling_completed)
    
    add_child(polling_timer)
    polling_timer.wait_time = 2.0
    polling_timer.timeout.connect(_on_polling_timeout)
    
    # Conectar la UI
    send_button.pressed.connect(_on_send_button_pressed)
    
    modo_option.add_item("Agente Individual")
    modo_option.add_item("Equipo Completo (Colaborativo)")
    
    # Buscar todos los agentes en la escena y conectarlos
    var equipo = $EquipovVirtual
    if equipo:
        for agent in equipo.get_children():
            if agent.has_signal("agent_selected"):
                agent.agent_selected.connect(_on_agent_selected)
                print("Agente conectado: " + agent.agent_name)

func _on_agent_selected(agent_name: String, agent_role: String):
    current_active_agent = agent_name
    chat_window.show()
    modo_option.selected = 0 # Forzar a individual
    chat_history.text += "\n[color=yellow]--- Hablando con " + agent_name + " (" + agent_role + ") ---[/color]\n"
    
func _on_send_button_pressed():
    var prompt = input_text.text.strip_edges()
    if prompt == "":
        return
        
    var is_global = modo_option.selected == 1
        
    if not is_global and current_active_agent == "":
        chat_history.text += "\n[color=red]Error: Selecciona un agente primero.[/color]\n"
        return
        
    # Mostrar el mensaje del usuario
    chat_history.text += "\n[color=blue]Tú:[/color] " + prompt + "\n"
    input_text.text = ""
    
    # Bloquear la UI mientras esperamos
    send_button.disabled = true
    
    if is_global:
        chat_history.text += "[color=gray]Iniciando flujo colaborativo. El Arquitecto está pensando...[/color]\n"
        var url = "http://127.0.0.1:8000/api/workflow/start"
        var body = JSON.stringify({"prompt": prompt})
        var headers = ["Content-Type: application/json"]
        
        var error = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
        if error != OK:
            chat_history.text += "\n[color=red]Error interno al conectar con el servidor.[/color]\n"
            send_button.disabled = false
    else:
        chat_history.text += "[color=gray]El agente está pensando...[/color]\n"
        var url = "http://127.0.0.1:8000/api/chat"
        var body = JSON.stringify({"agent_id": current_active_agent, "prompt": prompt})
        var headers = ["Content-Type: application/json"]
        
        var error = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
        if error != OK:
            chat_history.text += "\n[color=red]Error interno al conectar con el servidor (FastAPI).[/color]\n"
            send_button.disabled = false

func _on_request_completed(result, response_code, headers, body):
    var is_global = modo_option.selected == 1
    
    if not is_global:
        send_button.disabled = false
        if response_code == 200:
            var json = JSON.new()
            var error = json.parse(body.get_string_from_utf8())
            if error == OK:
                var data = json.data
                var agent_id = data.get("agent_id", "Desconocido")
                var response_text = data.get("response", "Sin respuesta")
                chat_history.text += "\n[color=green]" + agent_id + ":[/color] " + response_text + "\n"
            else:
                chat_history.text += "\n[color=red]Error parseando el JSON del servidor.[/color]\n"
        else:
            chat_history.text += "\n[color=red]Error del servidor HTTP " + str(response_code) + ". ¿Está FastAPI encendido?[/color]\n"
    else:
        # Flujo Global
        if response_code == 200:
            var json = JSON.new()
            if json.parse(body.get_string_from_utf8()) == OK:
                var data = json.data
                current_workflow_id = data.get("workflow_id", "")
                last_message_count = 0
                polling_timer.start() # Empezar a preguntar por nuevos mensajes
            else:
                send_button.disabled = false
                chat_history.text += "\n[color=red]Error parseando el JSON del servidor.[/color]\n"
        else:
            send_button.disabled = false
            chat_history.text += "\n[color=red]Error del servidor HTTP " + str(response_code) + ". ¿Está FastAPI encendido?[/color]\n"

func _on_polling_timeout():
    if current_workflow_id == "":
        return
    var url = "http://127.0.0.1:8000/api/workflow/status/" + current_workflow_id
    polling_http_request.request(url)

func _on_polling_completed(result, response_code, headers, body):
    if response_code == 200:
        var json = JSON.new()
        if json.parse(body.get_string_from_utf8()) == OK:
            var data = json.data
            var messages = data.get("messages", [])
            var status = data.get("status", "")
            
            if messages.size() > last_message_count:
                for i in range(last_message_count, messages.size()):
                    var msg = messages[i]
                    var agent = msg.get("agent_id", "")
                    var content = msg.get("content", "")
                    var color = "green"
                    if agent == "Sistema": color = "yellow"
                    elif agent == "QAEngineer": color = "orange"
                    elif agent == "SeniorArchitect": color = "red"
                    
                    chat_history.text += "\n[color=" + color + "]" + agent + ":[/color] " + content + "\n"
                last_message_count = messages.size()
            
            if status == "completed" or status == "failed":
                polling_timer.stop()
                send_button.disabled = false
                current_workflow_id = ""
                chat_history.text += "\n[color=yellow]--- Flujo Terminado ---[/color]\n"
                
                # Desplazar hacia abajo automáticamente
                var scrollbar = chat_history.get_v_scroll_bar()
                if scrollbar:
                    scrollbar.value = scrollbar.max_value
