from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from agents_orchestrator import process_agent_request

app = FastAPI(title="Virtual Dev Studio API")

# Configurar CORS (por si Godot o una web UI lo necesita)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class ChatRequest(BaseModel):
    agent_id: str
    prompt: str

class ChatResponse(BaseModel):
    agent_id: str
    response: str

@app.get("/")
def read_root():
    return {"status": "ok", "message": "Virtual Dev Studio Backend is running!"}

import uuid
from fastapi import BackgroundTasks, Depends
from database import engine, Base, get_db
from sqlalchemy.orm import Session
from models import Workflow, Message

# Crear las tablas en la BD
Base.metadata.create_all(bind=engine)

class WorkflowStartRequest(BaseModel):
    prompt: str

class WorkflowResponse(BaseModel):
    workflow_id: str

@app.post("/api/workflow/start", response_model=WorkflowResponse)
async def start_workflow(request: WorkflowStartRequest, background_tasks: BackgroundTasks, db: Session = Depends(get_db)):
    if not request.prompt.strip():
        raise HTTPException(status_code=400, detail="El prompt no puede estar vacío")
        
    workflow_id = str(uuid.uuid4())
    new_workflow = Workflow(id=workflow_id, user_prompt=request.prompt, status="in_progress")
    db.add(new_workflow)
    db.commit()
    
    from agents_orchestrator import run_full_workflow
    background_tasks.add_task(run_full_workflow, workflow_id, request.prompt)
    
    return WorkflowResponse(workflow_id=workflow_id)

@app.get("/api/workflow/status/{workflow_id}")
def get_workflow_status(workflow_id: str, db: Session = Depends(get_db)):
    workflow = db.query(Workflow).filter(Workflow.id == workflow_id).first()
    if not workflow:
        raise HTTPException(status_code=404, detail="Workflow no encontrado")
        
    messages = db.query(Message).filter(Message.workflow_id == workflow_id).order_by(Message.created_at).all()
    
    return {
        "workflow_id": workflow.id,
        "status": workflow.status,
        "messages": [
            {
                "agent_id": msg.agent_id,
                "content": msg.content,
                "created_at": msg.created_at.isoformat()
            } for msg in messages
        ]
    }

@app.post("/api/chat", response_model=ChatResponse)
async def chat_with_agent(request: ChatRequest):
    """
    Endpoint principal donde Godot envía los requerimientos a los desarrolladores individualmente.
    """
    if not request.prompt.strip():
        raise HTTPException(status_code=400, detail="El prompt no puede estar vacío")
        
    print(f"Recibida petición para [{request.agent_id}]: {request.prompt[:50]}...")
    
    # Procesar la petición a través del orquestador (individual)
    agent_response = await process_agent_request(request.agent_id, request.prompt)
    
    return ChatResponse(
        agent_id=request.agent_id,
        response=agent_response
    )

# Para ejecutar localmente:
# uvicorn main:app --reload
