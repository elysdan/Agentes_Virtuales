import os
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

# Configuración de base de datos
# Por defecto intenta usar PostgreSQL local si no se especifica una URL.
# IMPORTANTE: Si la conexión a postgresql://postgres:postgres@localhost:5432/postgres falla,
# el sistema usará SQLite como fallback para evitar que la aplicación se caiga.

POSTGRES_URL = "postgresql://postgres:postgres@localhost:5432/postgres"
SQLITE_URL = "sqlite:///./virtual_dev_studio.db"

DATABASE_URL = os.environ.get("DATABASE_URL", POSTGRES_URL)

try:
    engine = create_engine(DATABASE_URL)
    # Probamos la conexión
    with engine.connect() as conn:
        pass
except Exception as e:
    print(f"No se pudo conectar a PostgreSQL en {DATABASE_URL}. Fallback a SQLite. Error: {e}")
    DATABASE_URL = SQLITE_URL
    engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
