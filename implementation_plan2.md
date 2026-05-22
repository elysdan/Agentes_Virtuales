# Plan de Implementación: Guardado Físico de Archivos

El objetivo es extraer el código generado por los desarrolladores virtuales y guardarlo como archivos reales en el disco duro de tu computadora al finalizar exitosamente el flujo de QA.

## User Review Required

> [!IMPORTANT]
> **Ruta de Guardado**
> Los archivos se guardarán en tu computadora en la carpeta:
> `/home/elys/.gemini/antigravity/scratch/virtual_dev_studio/proyectos_generados/<ID_DEL_PROYECTO>/`
> Cada vez que inicies un flujo colaborativo y QA lo apruebe, se creará una subcarpeta con el ID único del flujo y ahí adentro estarán los archivos.

## Proposed Changes

### Backend (Python FastAPI)

#### [MODIFY] `backend/agents_orchestrator.py`
1. **Actualizar System Prompts:** Modificaré las instrucciones de `BackendDev` y `FrontendDev` para exigirles que siempre que escriban un bloque de código, incluyan el nombre del archivo en la primera línea. Por ejemplo:
   ```python
   # archivo: main.py
   print("Hola")
   ```
2. **Lógica de Extracción (Parser):** Añadiré una función de Python usando Expresiones Regulares (`re`) que recorra el mensaje final de los desarrolladores, detecte los bloques de código (lo que está entre \`\`\`), lea el nombre del archivo y extraiga el contenido.
3. **Guardado en Disco:** Al final de la función `run_full_workflow` (solo si el QA respondió "APROBADO"), el servidor:
   - Creará la carpeta `proyectos_generados/<workflow_id>`.
   - Escribirá los archivos detectados en disco.
   - Enviará un último mensaje al chat (rol "Sistema") indicando la ruta exacta de tu computadora donde se guardó el proyecto.

## Open Questions

> [!WARNING]
> ¿Estás de acuerdo con que la carpeta `proyectos_generados` se cree dentro de la carpeta actual de tu proyecto (`virtual_dev_studio/proyectos_generados`)? 

## Verification Plan
1. Iniciar un flujo colaborativo simple desde Godot (ej. "Genera un archivo HolaMundo en Python").
2. Esperar la aprobación del QA.
3. Verificar que el backend reporta el guardado exitoso en el chat.
4. Revisar la terminal o sistema de archivos para confirmar que el archivo físico `HolaMundo.py` se creó con el contenido correcto.
