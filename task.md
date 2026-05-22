# Tareas de Implementación: Virtual Dev Studio

- [x] Crear estructura de directorios en `/home/elys/Proyectos/virtual_dev_studio` (Hecho en scratch)
- [x] Configurar el entorno de Python (Backend)
  - [x] Crear entorno virtual (`venv`) (Instrucciones dadas al usuario por falta de dependencias del sistema)
  - [x] Instalar `fastapi`, `uvicorn`, `google-generativeai`, `pydantic`
  - [x] Crear el archivo `backend/llm_config.py` (diseñado para soportar múltiples proveedores, empezando por Gemini)
  - [x] Crear el archivo `backend/agents_orchestrator.py` (Lógica y System Prompts)
  - [x] Crear el archivo `backend/main.py` (API y Endpoints)
- [x] Configurar el proyecto de Godot (Frontend)
  - [x] Crear `godot_app/project.godot`
  - [x] Crear `godot_app/MainScene.tscn` (Estructura de la oficina)
  - [x] Crear `godot_app/scripts/AgentCharacter.gd` (Script base del desarrollador)
  - [x] Crear `godot_app/scripts/MainManager.gd` (Manejador de UI y HTTPRequests)
