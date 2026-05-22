# 🎮 Virtual Dev Studio - Guía de Uso

¡La arquitectura básica de tus Desarrolladores Virtuales ya está creada! Hemos construido tanto el "Cerebro" en Python como el "Escenario" en Godot Engine.

## Estructura del Proyecto Creado

He creado los archivos en una carpeta de trabajo segura (`/home/elys/.gemini/antigravity/scratch/virtual_dev_studio`), pero puedes copiarlos o moverlos libremente a tus `Proyectos`. 

```text
virtual_dev_studio/
├── backend/                  <-- El Cerebro Lógico
│   ├── main.py               (Servidor FastAPI)
│   ├── agents_orchestrator.py(Los Prompts de los desarrolladores)
│   ├── llm_config.py         (Configuración de Gemini/Ollama/OpenAI)
│   └── requirements.txt      (Dependencias)
└── godot_app/                <-- La Sala de Desarrollo Visual
    ├── project.godot         (Archivo de proyecto de Godot)
    ├── MainScene.tscn        (Tu oficina con el Arquitecto, Backend, etc)
    └── scripts/
        ├── AgentCharacter.gd (Script de cada desarrollador)
        └── MainManager.gd    (Manejador de UI y HTTPRequests)
```

## 🚀 Paso a Paso para Iniciarlo

### 1. Iniciar el Backend (Python)
Dado que tu sistema Ubuntu no tenía pre-instalada la herramienta `venv` (entornos virtuales), te recomiendo instalar las dependencias con el gestor de paquetes de tu sistema y luego ejecutar el servidor:

1. Abre tu terminal y ve a la carpeta del backend.
2. Asegúrate de exportar tu clave de Gemini:
   ```bash
   export GEMINI_API_KEY="tu_clave_aqui"
   ```
3. Ejecuta el servidor de FastAPI:
   ```bash
   fastapi dev main.py
   # o si instalaste uvicorn: uvicorn main:app --reload
   ```
   > [!TIP]
   > Verás un mensaje indicando que el servidor está corriendo en `http://127.0.0.1:8000`.

### 2. Iniciar el Frontend (Godot Engine)
1. Abre tu ejecutable de Godot (el que tienes en `Descargas`).
2. Haz clic en **"Importar"** (Import).
3. Navega hasta la carpeta `godot_app` y selecciona el archivo `project.godot`.
4. Una vez abierto el editor, presiona **F5** (o el botón de "Play" arriba a la derecha) para correr la escena principal.

## ⚙️ ¿Cómo funciona?

1. En la ventana del juego, verás 4 cuadrados de colores. Cada uno representa a un rol (Rojo=Arquitecto, Verde=Backend, Azul=Frontend, Amarillo=QA).
2. Haz **clic** sobre cualquiera de ellos (por ejemplo, el Backend).
3. Se desplegará la ventana de chat a la derecha.
4. Escribe tu instrucción: *"Crea una estructura de base de datos para usuarios"* y presiona Enviar.
5. Godot enviará una petición al puerto `8000`. Tu servidor Python la recibirá, la pasará por el filtro de la "personalidad" del Backend (usando Gemini) y la devolverá a Godot para que aparezca en pantalla.

> [!NOTE]
> **Cambiar de IA (LLM):** En el archivo `backend/llm_config.py` he dejado estructurado un sistema con la variable `ACTIVE_PROVIDER = "gemini"`. Cuando quieras cambiar a OpenAI o modelos locales, solo tienes que modificar ese archivo sin tocar el resto de la lógica.
