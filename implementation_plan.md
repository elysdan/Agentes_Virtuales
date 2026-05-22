# 🏗️ Arquitectura de "Virtual Dev Studio"

¡Es una idea fantástica y muy innovadora! Usar Godot como frontend interactivo (al estilo de un juego de gestión) para interactuar con un equipo de agentes de IA es un enfoque excelente. 

Dado que estamos creando un proyecto completamente nuevo con múltiples componentes, aquí está el plan arquitectónico y los pasos que propongo seguir para construir este sistema.

## ⚠️ User Review Required

1. **Ubicación del Proyecto**: Actualmente estoy limitado a trabajar en la carpeta `/home/elys/.gemini/antigravity/scratch`. ¿Te parece bien que cree la estructura del proyecto allí, o prefieres deshabilitar la validación de workspace para que lo cree en `/home/elys/Proyectos/virtual_dev_studio`? (Si prefieres la segunda, solo dime "Créalos en Proyectos" y yo te pediré el permiso internamente).
2. **Ejecutable de Godot**: Veo que `godot` no está en el `PATH` global de la terminal. Yo crearé los archivos `.tscn`, `.gd` y `project.godot`, y luego tú podrás abrirlos manualmente desde el ejecutable de Godot que usas normalmente.
3. **LLM Backend**: ¿Para el backend en Python, qué proveedor de IA quieres usar? (OpenAI, Anthropic, Gemini, o modelos locales con Ollama). Esto definirá qué librerías instalo en FastAPI.

## 🏗️ Proposed Changes

El proyecto se dividirá en dos grandes bloques:

### 1. El Cerebro (Backend en Python / FastAPI)
Crearemos una API REST que manejará la orquestación de los agentes.
- **Framework**: `FastAPI` (rápido y soporta asincronismo para las peticiones de los LLMs).
- **Orquestador**: Iniciaremos con un router personalizado que rutee los prompts según el `agent_id` (Arquitecto, Backend, Frontend, QA). Más adelante podemos integrar `LangGraph`.
- **Estructura de archivos**:
  #### [NEW] `backend/main.py`
  Punto de entrada de FastAPI. Expondrá el endpoint `/api/chat`.
  #### [NEW] `backend/agents_orchestrator.py`
  Definirá los System Prompts "ultra-específicos" para el Senior Architect, Backend Dev, Frontend Dev y QA Engineer.
  #### [NEW] `backend/requirements.txt`
  Dependencias: `fastapi`, `uvicorn`, `pydantic` y el SDK del LLM seleccionado.

### 2. La Interfaz Visual (Godot Engine)
Crearemos la estructura de nodos base que diseñaste.
- **Estructura de archivos**:
  #### [NEW] `godot_app/project.godot`
  Archivo principal del proyecto.
  #### [NEW] `godot_app/MainScene.tscn`
  Escena principal con el árbol de nodos propuesto (`OficinaBackground`, `EquipovVirtual`, `CanvasLayer` para la UI).
  #### [NEW] `godot_app/scripts/AgentCharacter.gd`
  El script que me compartiste, que emitirá la señal `agent_selected`.
  #### [NEW] `godot_app/scripts/MainManager.gd`
  Script principal atado a `MainScene` que:
  1. Conectará la señal `agent_selected` para mostrar la ventana de chat correspondiente.
  2. Manejará el `HTTPRequest` para enviar el JSON a `http://localhost:8000/api/chat`.
  3. Recibirá la respuesta y actualizará el `RichTextLabel` (los logs de la terminal virtual).

## 🧪 Verification Plan

1. **Backend**: Ejecutaré `uvicorn main:app --reload` y haré peticiones locales con `curl` para verificar que el Arquitecto y el Backend Dev responden con su personalidad correcta.
2. **Frontend (Godot)**: Te pediré que abras el proyecto en tu editor de Godot, reproduzcas la `MainScene`, hagas clic en uno de los desarrolladores y envíes un mensaje de prueba para comprobar la conexión HTTP con FastAPI.

---
**¿Apruebas este plan?** Dime dónde quieres que cree el proyecto y qué motor de IA (OpenAI, Gemini, Ollama, etc.) usaremos en el backend para empezar a programar.
