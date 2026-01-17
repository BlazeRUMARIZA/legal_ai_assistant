# from fastapi import FastAPI, HTTPException
# from fastapi.middleware.cors import CORSMiddleware
# from pydantic import BaseModel
# from typing import Dict, Any
# import sys
# sys.path.append('src')

# from vector_db.vector_manager import LegalVectorDB
# from llm_interface.ollama_client import OllamaLegalAssistant

# app = FastAPI()

# # Enable CORS
# app.add_middleware(
#     CORSMiddleware,
#     allow_origins=["*"],  # In production, replace with your Flutter app's domain
#     allow_credentials=True,
#     allow_methods=["*"],
#     allow_headers=["*"],
# )

# # Initialize components
# vector_db = LegalVectorDB()
# assistant = OllamaLegalAssistant()

# class ChatMessage(BaseModel):
#     message: str
#     domain_filter: str = None

# @app.post("/chat")
# async def chat_endpoint(chat_message: ChatMessage) -> Dict[str, Any]:
#     try:
#         # Get response using the existing assistant
#         response = assistant.ask_legal_question(
#             question=chat_message.message,
#             vector_db=vector_db,
#             domain_filter=chat_message.domain_filter,
#             max_articles=3
#         )
        
#         return {
#             "response": response["answer"],
#             "sources": response["sources"],
#             "domain": response["domain"],
#         }
#     except Exception as e:
#         raise HTTPException(status_code=500, detail=str(e))

# @app.get("/health")
# async def health_check():
#     return {"status": "healthy"}

# if __name__ == "__main__":
#     import uvicorn
#     uvicorn.run(app, host="0.0.0.0", port=8000)

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Dict, Any, Optional
import sys
sys.path.append('src')

from vector_db.vector_manager import LegalVectorDB
from llm_interface.ollama_client import OllamaLegalAssistant

app = FastAPI()

# Enable CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize components
vector_db = LegalVectorDB()
assistant = OllamaLegalAssistant()

class ChatMessage(BaseModel):
    message: str
    domain_filter: Optional[str] = None  # Utiliser Optional pour gérer les valeurs nulles

@app.post("/chat")
async def chat_endpoint(chat_message: ChatMessage) -> Dict[str, Any]:
    try:
        # Get response using the existing assistant
        response = assistant.ask_legal_question(
            question=chat_message.message,
            vector_db=vector_db,
            domain_filter=chat_message.domain_filter,
            max_articles=3
        )
        
        return {
            "response": response["answer"],
            "sources": response["sources"],
            "domain": response["domain"],
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/health")
async def health_check():
    return {"status": "healthy"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)