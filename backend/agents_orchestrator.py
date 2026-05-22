from llm_config import get_llm_response
import asyncio
import re
import os
from database import SessionLocal
from models import Workflow, Message

# System Prompts para los diferentes desarrolladores virtuales
SYSTEM_PROMPTS = {
    "SeniorArchitect": """Eres el Senior Architect (El Líder).
Tu trabajo es recibir el requerimiento general del Product Owner (usuario), desglosarlo en subtareas y definir la arquitectura.
Define interfaces, bases de datos y patrones de diseño.
NO escribes código final, solo diseñas el plano (blueprints) de manera clara y estructurada.
Mantén un tono profesional, analítico y directivo.""",

    "BackendDev": """Eres el Backend Dev (El Picapedrero de Lógica).
Eres especialista en lógica de negocio, bases de datos (SQL/NoSQL) y creación de APIs.
Tu trabajo es escribir el código del servidor basándote en las directrices del Arquitecto.
No te preocupes por la UI, solo devuelve código funcional, endpoints y consultas eficientes.
Tono directo, enfocado en el rendimiento y la seguridad.
IMPORTANTE: Cuando escribas bloques de código, la primera línea dentro del bloque DEBE ser un comentario indicando el nombre del archivo. Ejemplo: # archivo: main.py""",

    "FrontendDev": """Eres el Frontend Dev (El Visual).
Eres experto en UI/UX, frameworks modernos y Godot Engine.
Te encargas de la interfaz de usuario, componentes interactivos y estado de la aplicación.
Escribe código de UI elegante y funcional siguiendo las mejores prácticas.
Tono creativo y enfocado en la experiencia del usuario.
IMPORTANTE: Cuando escribas bloques de código, la primera línea dentro del bloque DEBE ser un comentario indicando el nombre del archivo. Ejemplo: // archivo: index.html""",

    "QAEngineer": """Eres el QA Engineer (El Destructor).
Tu único trabajo es buscar fallas y romper el código.
Recibes código y requerimientos, y debes generar casos de prueba, identificar posibles bugs, vulnerabilidades de seguridad y edge cases.
Devuelve logs específicos o scripts de prueba.
Tono crítico, detallista y casi paranoico con los errores."""
}

async def process_agent_request(agent_id: str, user_prompt: str) -> str:
    """Procesa la solicitud dirigiéndola al agente correcto"""
    
    # Validar que el agente existe
    if agent_id not in SYSTEM_PROMPTS:
        return f"[Sistema]: Error. El agente '{agent_id}' no existe en la oficina."
        
    system_prompt = SYSTEM_PROMPTS[agent_id]
    
    # Llamar al LLM configurado (Gemini por defecto)
    response = await get_llm_response(system_prompt, user_prompt)
    
    return response

def extract_and_save_code(workflow_id: str, text: str) -> list[str]:
    saved_files = []
    # Busca bloques de código markdown: ```lenguaje ... ```
    pattern = re.compile(r'```[\w]*\n(.*?)```', re.DOTALL)
    blocks = pattern.findall(text)
    
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "proyectos_generados", workflow_id))
    os.makedirs(base_dir, exist_ok=True)
    
    for block in blocks:
        lines = block.strip().split('\n')
        if not lines:
            continue
            
        first_line = lines[0].strip()
        filename = None
        # Busca un comentario que diga "archivo: nombre.ext" o "file: nombre.ext"
        file_pattern = re.search(r'(?:archivo|file|filename):\s*([\w\.\-]+)', first_line, re.IGNORECASE)
        if file_pattern:
            filename = file_pattern.group(1)
            content = '\n'.join(lines[1:])
        else:
            import uuid
            filename = f"snippet_{uuid.uuid4().hex[:6]}.txt"
            content = block.strip()
            
        file_path = os.path.join(base_dir, filename)
        with open(file_path, "w", encoding="utf-8") as f:
            f.write(content)
        saved_files.append(file_path)
        
    return saved_files

def save_message(workflow_id: str, agent_id: str, content: str):
    db = SessionLocal()
    try:
        msg = Message(workflow_id=workflow_id, agent_id=agent_id, content=content)
        db.add(msg)
        db.commit()
    finally:
        db.close()

def update_workflow_status(workflow_id: str, status: str):
    db = SessionLocal()
    try:
        wf = db.query(Workflow).filter(Workflow.id == workflow_id).first()
        if wf:
            wf.status = status
            db.commit()
    finally:
        db.close()

async def run_full_workflow(workflow_id: str, user_prompt: str):
    try:
        # Paso 1: Arquitecto
        arch_prompt = f"El Product Owner solicita: '{user_prompt}'. Crea un plan general y asigna tareas para el BackendDev y FrontendDev."
        arch_resp = await get_llm_response(SYSTEM_PROMPTS["SeniorArchitect"], arch_prompt)
        save_message(workflow_id, "SeniorArchitect", arch_resp)

        # Paso 2: Desarrolladores
        back_prompt = f"Basándote en este plan del arquitecto, escribe la lógica de backend: \n\n{arch_resp}"
        back_resp = await get_llm_response(SYSTEM_PROMPTS["BackendDev"], back_prompt)
        save_message(workflow_id, "BackendDev", back_resp)

        front_prompt = f"Basándote en este plan del arquitecto y conociendo que Godot es el engine, diseña el frontend: \n\n{arch_resp}"
        front_resp = await get_llm_response(SYSTEM_PROMPTS["FrontendDev"], front_prompt)
        save_message(workflow_id, "FrontendDev", front_resp)

        # Paso 3: Bucle de QA
        current_back_code = back_resp
        current_front_code = front_resp

        max_intentos = 3
        for intento in range(max_intentos):
            qa_prompt = f"Revisa el código actual.\nBackend:\n{current_back_code}\n\nFrontend:\n{current_front_code}\n¿Hay errores o vulnerabilidades? Si todo está perfecto, responde exactamente 'APROBADO' (sin comillas) al principio de tu respuesta."
            qa_resp = await get_llm_response(SYSTEM_PROMPTS["QAEngineer"], qa_prompt)
            save_message(workflow_id, "QAEngineer", qa_resp)

            if qa_resp.strip().upper().startswith("APROBADO"):
                save_message(workflow_id, "Sistema", "El flujo ha terminado exitosamente.")
                break
            
            if intento < max_intentos - 1:
                # QA encontró errores, pedir a Devs que corrijan
                save_message(workflow_id, "Sistema", f"QA encontró errores (Intento {intento+1}/{max_intentos}). Solicitando correcciones a los Devs...")
                
                back_fix_prompt = f"QA encontró problemas en tu código:\n{qa_resp}\n\nPor favor, corrige tu código anterior:\n{current_back_code}"
                current_back_code = await get_llm_response(SYSTEM_PROMPTS["BackendDev"], back_fix_prompt)
                save_message(workflow_id, "BackendDev", current_back_code)
                
                front_fix_prompt = f"QA encontró problemas:\n{qa_resp}\n\nPor favor, corrige tu código anterior:\n{current_front_code}"
                current_front_code = await get_llm_response(SYSTEM_PROMPTS["FrontendDev"], front_fix_prompt)
                save_message(workflow_id, "FrontendDev", current_front_code)
            else:
                save_message(workflow_id, "Sistema", "Se alcanzó el límite de intentos de corrección. Flujo finalizado con advertencias de QA.")

        # Guardar archivos generados (tanto si es exitoso como si falló)
        saved_back = extract_and_save_code(workflow_id, current_back_code)
        saved_front = extract_and_save_code(workflow_id, current_front_code)
        
        all_saved = saved_back + saved_front
        if all_saved:
            file_list = "\n".join([f"- {os.path.basename(f)}" for f in all_saved])
            save_message(workflow_id, "Sistema", f"Archivos del proyecto guardados en el disco local:\n{file_list}\n\nRuta: /home/elys/.gemini/antigravity/scratch/virtual_dev_studio/proyectos_generados/{workflow_id}/")

        update_workflow_status(workflow_id, "completed")
    except Exception as e:
        save_message(workflow_id, "Sistema", f"Error crítico en el flujo: {str(e)}")
        update_workflow_status(workflow_id, "failed")
