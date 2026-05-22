import os
import google.generativeai as genai

# Configuración base para cambiar fácilmente de proveedor de IA en el futuro
ACTIVE_PROVIDER = "gemini" # Opciones futuras: "openai", "ollama", "anthropic"

# Para Gemini, asegúrate de configurar tu API KEY como variable de entorno
# export GEMINI_API_KEY="tu_clave_aqui"
GEMINI_API_KEY = os.environ.get("GEMINI_API_KEY", "")

if ACTIVE_PROVIDER == "gemini":
    if GEMINI_API_KEY:
        genai.configure(api_key=GEMINI_API_KEY)
    else:
        print("ADVERTENCIA: No se ha configurado GEMINI_API_KEY. Configura la variable de entorno para que el LLM responda.")

async def get_llm_response(system_prompt: str, user_prompt: str) -> str:
    """Función unificada para solicitar respuestas al LLM activo"""
    try:
        if ACTIVE_PROVIDER == "gemini":
            # Usar Gemini Pro
            model = genai.GenerativeModel(
                model_name="gemini-flash-latest",
                system_instruction=system_prompt
            )
            response = await model.generate_content_async(user_prompt)
            return response.text
            
        elif ACTIVE_PROVIDER == "openai":
            # Espacio para futura integración de OpenAI
            return "Simulación OpenAI: Necesitas implementar el SDK de OpenAI aquí."
            
        elif ACTIVE_PROVIDER == "ollama":
            # Espacio para futura integración de Ollama (modelos locales)
            return "Simulación Ollama: Necesitas implementar peticiones a localhost:11434 aquí."
            
        else:
            return "Error: Proveedor de IA no soportado."
            
    except Exception as e:
        return f"Error de comunicación con el LLM ({ACTIVE_PROVIDER}): {str(e)}"
