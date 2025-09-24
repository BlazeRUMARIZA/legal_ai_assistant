from fastapi import FastAPI, HTTPException, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
import sys
import os
import traceback
from typing import Optional, List
from pydantic import BaseModel

# Ajouter le chemin src au PYTHONPATH
current_dir = os.path.dirname(os.path.abspath(__file__))
src_path = os.path.join(current_dir, 'src')
sys.path.insert(0, src_path)

# Modèles Pydantic pour la validation
class LegalQuestion(BaseModel):
    question: str
    domain_filter: Optional[str] = None
    max_articles: int = 3

class ChangeModelRequest(BaseModel):
    model: str

app = FastAPI(
    title="Legal Assistant API",
    description="API pour l'assistant juridique IA",
    version="1.0.0"
)

# Configuration CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # En production, remplacez par les domaines spécifiques
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Variables globales pour les composants
vector_db = None
assistant = None

def initialize_components():
    """Initialise les composants avec gestion d'erreurs"""
    global vector_db, assistant
    
    try:
        print("🔄 Initialisation des composants...")
        
        # Importations
        try:
            from vector_db.vector_manager import LegalVectorDB
            from llm_interface.ollama_client import OllamaLegalAssistant
        except ImportError as e:
            print(f"❌ Erreur d'importation: {e}")
            return False
        
        # Initialisation de la base vectorielle
        try:
            vector_db = LegalVectorDB()
            print("✅ Base vectorielle initialisée")
        except Exception as e:
            print(f"❌ Erreur base vectorielle: {e}")
            return False
        
        # Initialisation de l'assistant Ollama
        try:
            assistant = OllamaLegalAssistant()
            print("✅ Assistant Ollama initialisé")
        except Exception as e:
            print(f"❌ Erreur assistant Ollama: {e}")
            return False
        
        # Vérification des statistiques
        try:
            stats = vector_db.get_statistics()
            print(f"📊 Base de données: {stats.get('total_articles', 0)} articles")
        except Exception as e:
            print(f"⚠️ Attention: {e}")
        
        return True
        
    except Exception as e:
        print(f"❌ Erreur critique lors de l'initialisation: {e}")
        traceback.print_exc()
        return False

@app.on_event("startup")
async def startup_event():
    """Initialise les composants au démarrage de l'application"""
    if not initialize_components():
        print("❌ Échec de l'initialisation des composants")
        # Ne pas quitter pour permettre les diagnostics

@app.get("/")
async def root():
    """Endpoint racine"""
    return {
        "message": "Legal Assistant API", 
        "version": "1.0.0",
        "status": "operational" if vector_db and assistant else "degraded"
    }

@app.get("/health")
async def health_check():
    """Endpoint de santé"""
    if vector_db and assistant:
        return {
            "status": "healthy", 
            "message": "Serveur opérationnel",
            "components_initialized": True
        }
    else:
        raise HTTPException(
            status_code=503, 
            detail="Composants non initialisés"
        )

@app.post("/api/ask")
async def ask_question(question_data: LegalQuestion):
    """Endpoint pour poser une question juridique"""
    if not vector_db or not assistant:
        raise HTTPException(
            status_code=500, 
            detail="Composants non initialisés"
        )
    
    try:
        print(f"🔍 Question reçue: {question_data.question[:50]}...")
        
        result = assistant.ask_legal_question(
            question=question_data.question,
            vector_db=vector_db,
            domain_filter=question_data.domain_filter,
            max_articles=question_data.max_articles
        )
        
        return result
        
    except Exception as e:
        print(f"❌ Erreur lors du traitement: {e}")
        traceback.print_exc()
        raise HTTPException(
            status_code=500, 
            detail=f"Erreur interne: {str(e)}"
        )

@app.get("/api/stats")
async def get_stats():
    """Endpoint pour obtenir les statistiques de la base"""
    if not vector_db:
        raise HTTPException(
            status_code=500, 
            detail="Base vectorielle non initialisée"
        )
    
    try:
        stats = vector_db.get_statistics()
        return stats
    except Exception as e:
        print(f"❌ Erreur statistiques: {e}")
        raise HTTPException(
            status_code=500, 
            detail=str(e)
        )

@app.get("/api/models")
async def get_models():
    """Endpoint pour obtenir les modèles disponibles"""
    if not assistant:
        raise HTTPException(
            status_code=500, 
            detail="Assistant non initialisé"
        )
    
    try:
        models = assistant.list_available_models()
        return [{"name": model} for model in models]
    except Exception as e:
        print(f"❌ Erreur modèles: {e}")
        raise HTTPException(
            status_code=500, 
            detail=str(e)
        )

@app.post("/api/change-model")
async def change_model(request: ChangeModelRequest):
    """Endpoint pour changer de modèle"""
    if not assistant:
        raise HTTPException(
            status_code=500, 
            detail="Assistant non initialisé"
        )
    
    try:
        success = assistant.change_model(request.model)
        
        if success:
            return {"message": f"Modèle changé vers {request.model}"}
        else:
            raise HTTPException(
                status_code=400, 
                detail="Modèle non disponible"
            )
            
    except Exception as e:
        print(f"❌ Erreur changement modèle: {e}")
        raise HTTPException(
            status_code=500, 
            detail=str(e)
        )

@app.post("/api/upload-pdf")
async def upload_pdf(file: UploadFile = File(...)):
    """Endpoint pour uploader un PDF"""
    try:
        if not file.filename.lower().endswith('.pdf'):
            raise HTTPException(
                status_code=400, 
                detail="Le fichier doit être un PDF"
            )
        
        # Sauvegarder le fichier temporairement
        upload_dir = os.path.join(current_dir, 'data', 'temp_uploads')
        os.makedirs(upload_dir, exist_ok=True)
        
        file_path = os.path.join(upload_dir, file.filename)
        
        # Lire et sauvegarder le fichier
        contents = await file.read()
        with open(file_path, 'wb') as f:
            f.write(contents)
        
        # Traiter le PDF
        from pdf_processor.pdf_extractor import JuridicalPDFProcessor
        
        processor = JuridicalPDFProcessor(
            input_folder=upload_dir,
            output_folder=os.path.join(current_dir, 'data', 'processed')
        )
        
        result = processor.process_single_pdf(file_path)
        
        # Nettoyer le fichier temporaire
        os.remove(file_path)
        
        # Ajouter à la base vectorielle si succès
        if 'articles' in result and vector_db:
            vector_db.add_articles(result['articles'])
        
        return result
        
    except Exception as e:
        print(f"❌ Erreur upload PDF: {e}")
        traceback.print_exc()
        raise HTTPException(
            status_code=500, 
            detail=str(e)
        )

@app.get("/api/docs")
async def custom_docs():
    """Redirection vers la documentation interactive"""
    from fastapi.responses import RedirectResponse
    return RedirectResponse(url="/docs")

if __name__ == "__main__":
    print("🚀 Démarrage du serveur API Legal Assistant (FastAPI)...")
    uvicorn.run(
        "api_server_fastapi:app",
        host="0.0.0.0",
        port=8501,
        reload=True,  # Redémarrage automatique en développement
        log_level="info"
    )