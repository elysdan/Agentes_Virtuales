extends CharacterBody2D

@export var agent_name : String = "BackendDev"
@export var agent_role : String = "Especialista en PHP/Laravel y PostgreSQL"

signal agent_selected(name, role)

func _ready():
    # Asegurarnos de que el input sea procesado
    input_pickable = true
    if has_node("ColorRect"):
        $ColorRect.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input_event(viewport, event, shape_idx):
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        # Emitimos la señal para que la UI principal sepa a quién mostrar
        print("Clic en el agente: " + agent_name)
        emit_signal("agent_selected", agent_name, agent_role)
        _play_greetings_animation()

func _play_greetings_animation():
    if has_node("AnimatedSprite2D"):
        $AnimatedSprite2D.play("wave")
    else:
        print(agent_name + " te saluda! (Falta nodo AnimatedSprite2D)")
