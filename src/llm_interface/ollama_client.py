# src/llm_interface/ollama_client.py
import requests
import json
from typing import List, Dict, Optional
from datetime import datetime

class OllamaLegalAssistant:
    """Interface avec Ollama pour l'assistant juridique"""
    
    def __init__(self, 
                 base_url: str = "http://localhost:11434",
                 model: str = "mistral:7b"):
        self.base_url = base_url.rstrip('/')
        self.model = model
        
        # Vérifier la connexion à Ollama
        self.check_connection()
        
        # Template de prompt système pour l'assistant juridique
        self.system_prompt = """Vous êtes un assistant juridique spécialisé dans le droit burundais. 
Votre rôle est d'aider les utilisateurs en citant précisément les articles de loi pertinents.

RÈGLES IMPORTANTES :
1. Citez toujours vos sources avec les références exactes des articles
2. Mentionnez si l'information peut nécessiter une vérification récente
3. Conseillez de consulter un professionnel pour les cas complexes ou personnels
4. Restez objectif, factuel et neutre
5. Si vous n'êtes pas certain d'une information, dites-le clairement
6. Structurez vos réponses de manière claire et lisible

FORMAT DE RÉPONSE SOUHAITÉ :
- Réponse directe à la question
- Citations des articles pertinents
- Explication en langage simple si nécessaire
- Avertissement sur les limites de la consultation

AVERTISSEMENT À INCLURE : "Cette réponse est fournie à titre informatif. Pour toute situation juridique spécifique, consultez un avocat qualifié."
"""
    
    def check_connection(self) -> bool:
        """Vérifie la connexion à Ollama"""
        try:
            response = requests.get(f"{self.base_url}/api/tags", timeout=5)
            if response.status_code == 200:
                print(f"✅ Connexion Ollama établie ({self.base_url})")
                return True
            else:
                print(f"❌ Erreur connexion Ollama: {response.status_code}")
                return False
        except Exception as e:
            print(f"❌ Impossible de se connecter à Ollama: {e}")
            print("Assurez-vous qu'Ollama est démarré: 'ollama serve'")
            return False
    
    def generate_response(self, 
                         user_question: str,
                         context_articles: List[Dict] = None,
                         stream: bool = False) -> str:
        """Génère une réponse en utilisant le contexte des articles trouvés"""
        
        # Construire le contexte
        context = ""
        if context_articles:
            context = "CONTEXTE JURIDIQUE PERTINENT :\n\n"
            for i, article in enumerate(context_articles, 1):
                context += f"[Article {article.get('article_id', 'inconnu')}] - {article.get('domain', 'Domaine inconnu')}\n"
                context += f"Source: {article.get('source_file', 'inconnue')}\n"
                context += f"Contenu: {article.get('content', '')}\n\n"
        
        # Construire le prompt complet
        full_prompt = f"""{self.system_prompt}

{context}

QUESTION DE L'UTILISATEUR : {user_question}

RÉPONSE :"""
        
        return self._call_ollama(full_prompt, stream=stream)
    
    def _call_ollama(self, prompt: str, stream: bool = False) -> str:
        """Appelle l'API Ollama pour générer une réponse"""
        url = f"{self.base_url}/api/generate"
        
        payload = {
            "model": self.model,
            "prompt": prompt,
            "stream": stream,
            "options": {
                "temperature": 0.1,  # Réponses plus déterministes pour le juridique
                "top_p": 0.9,
                "top_k": 40,
                "num_ctx": 4096,  # Contexte étendu pour les longs articles
            }
        }
        
        try:
            if stream:
                return self._handle_stream_response(url, payload)
            else:
                response = requests.post(url, json=payload, timeout=300)  # 5 minutes timeout
                response.raise_for_status()
                
                result = response.json()
                return result.get('response', 'Erreur: pas de réponse générée')
                
        except requests.exceptions.Timeout:
            return "Erreur: Temps d'attente dépassé. Le modèle met trop de temps à répondre."
        except requests.exceptions.HTTPError as e:
            error_msg = f"Erreur HTTP {e.response.status_code}: {e.response.text if hasattr(e.response, 'text') else str(e)}"
            if e.response.status_code == 404:
                available_models = self.list_available_models()
                error_msg += f"\nModèle '{self.model}' introuvable. Modèles disponibles: {available_models}"
            return error_msg
        except requests.exceptions.RequestException as e:
            return f"Erreur de communication avec Ollama ({self.base_url}): {str(e)}"
        except Exception as e:
            return f"Erreur inattendue: {str(e)}"
    
    def _handle_stream_response(self, url: str, payload: Dict) -> str:
        """Gère les réponses en streaming d'Ollama"""
        try:
            response = requests.post(url, json=payload, stream=True, timeout=120)
            response.raise_for_status()
            
            full_response = ""
            for line in response.iter_lines(decode_unicode=True):
                if line:
                    try:
                        chunk = json.loads(line)
                        if 'response' in chunk:
                            full_response += chunk['response']
                            print(chunk['response'], end='', flush=True)  # Affichage temps réel
                        if chunk.get('done', False):
                            break
                    except json.JSONDecodeError:
                        continue
            
            return full_response
            
        except Exception as e:
            return f"Erreur streaming: {e}"
    
    def ask_legal_question(self, 
                          question: str,
                          vector_db,
                          domain_filter: Optional[str] = None,
                          max_articles: int = 3) -> Dict:
        """Interface complète pour poser une question juridique"""
        
        print(f"🔍 Recherche d'articles pertinents...")
        
        # Rechercher les articles pertinents
        relevant_articles = vector_db.search_similar_articles(
            query=question,
            n_results=max_articles,
            domain_filter=domain_filter
        )
        
        if not relevant_articles:
            print("❌ Aucun article pertinent trouvé")
            return {
                'question': question,
                'answer': "Je n'ai pas trouvé d'articles pertinents pour répondre à votre question. Veuillez reformuler ou consulter directement un professionnel du droit.",
                'sources': [],
                'timestamp': datetime.now().isoformat(),
                'domain': domain_filter
            }
        
        print(f"✅ {len(relevant_articles)} articles trouvés")
        
        # Générer la réponse avec le contexte
        print("🤖 Génération de la réponse...")
        answer = self.generate_response(question, relevant_articles)
        
        # Préparer les sources
        sources = []
        for article in relevant_articles:
            sources.append({
                'article_id': article.get('article_id'),
                'domain': article.get('domain'),
                'source_file': article.get('source_file'),
                'similarity_score': round(article.get('similarity_score', 0), 3),
                'content_preview': article.get('content', '')[:200] + '...'
            })
        
        return {
            'question': question,
            'answer': answer,
            'sources': sources,
            'timestamp': datetime.now().isoformat(),
            'domain': domain_filter,
            'model_used': self.model
        }
    
    def list_available_models(self) -> List[str]:
        """Liste les modèles disponibles sur Ollama"""
        try:
            response = requests.get(f"{self.base_url}/api/tags")
            if response.status_code == 200:
                data = response.json()
                return [model['name'] for model in data.get('models', [])]
            return []
        except Exception as e:
            print(f"❌ Erreur récupération modèles: {e}")
            return []
    
    def change_model(self, new_model: str) -> bool:
        """Change le modèle utilisé"""
        available_models = self.list_available_models()
        if new_model in available_models:
            self.model = new_model
            print(f"✅ Modèle changé vers: {new_model}")
            return True
        else:
            print(f"❌ Modèle non disponible: {new_model}")
            print(f"Modèles disponibles: {available_models}")
            return False

# Exemple d'utilisation et tests
if __name__ == "__main__":
    import argparse
    import sys
    sys.path.append('..')
    from vector_db.vector_manager import LegalVectorDB
    
    parser = argparse.ArgumentParser(description="Assistant juridique avec Ollama")
    parser.add_argument('--question', '-q', help='Poser une question juridique')
    parser.add_argument('--domain', '-d', help='Filtrer par domaine juridique')
    parser.add_argument('--model', '-m', default='mistral:7b', help='Modèle Ollama à utiliser')
    parser.add_argument('--interactive', '-i', action='store_true', help='Mode interactif')
    parser.add_argument('--list-models', action='store_true', help='Lister les modèles disponibles')
    
    args = parser.parse_args()
    
    # Initialiser l'assistant
    assistant = OllamaLegalAssistant(model=args.model)
    
    if args.list_models:
        models = assistant.list_available_models()
        print("🤖 Modèles disponibles:")
        for model in models:
            print(f"  - {model}")
        sys.exit(0)
    
    # Initialiser la base vectorielle
    try:
        vector_db = LegalVectorDB()
        stats = vector_db.get_statistics()
        if stats.get('total_articles', 0) == 0:
            print("❌ Aucun article dans la base vectorielle!")
            print("Utilisez d'abord le processeur PDF pour ajouter des données.")
            sys.exit(1)
        print(f"📚 Base vectorielle: {stats.get('total_articles', 0)} articles chargés")
    except Exception as e:
        print(f"❌ Erreur chargement base vectorielle: {e}")
        sys.exit(1)
    
    if args.interactive:
        print("\n🤖 Assistant Juridique IA - Mode Interactif")
        print("Tapez 'quit' pour quitter, 'help' pour l'aide")
        print("-" * 50)
        
        while True:
            try:
                question = input("\n❓ Votre question juridique: ").strip()
                
                if question.lower() in ['quit', 'exit', 'q']:
                    print("👋 Au revoir!")
                    break
                
                if question.lower() == 'help':
                    print("""
🔧 COMMANDES DISPONIBLES:
- Tapez votre question juridique directement
- 'domain:travail votre question' pour filtrer par domaine
- 'model:llama3.1:8b' pour changer de modèle
- 'stats' pour voir les statistiques
- 'quit' pour quitter
                    """)
                    continue
                
                if question.lower() == 'stats':
                    stats = vector_db.get_statistics()
                    print(f"\n📊 Statistiques:")
                    print(f"  Articles: {stats.get('total_articles', 0)}")
                    print(f"  Domaines: {list(stats.get('domains', {}).keys())}")
                    continue
                
                if question.startswith('domain:'):
                    parts = question.split(' ', 1)
                    if len(parts) == 2:
                        domain = parts[0].replace('domain:', '')
                        question = parts[1]
                        args.domain = domain
                
                if question.startswith('model:'):
                    model_name = question.replace('model:', '').strip()
                    if assistant.change_model(model_name):
                        continue
                    else:
                        continue
                
                if not question:
                    continue
                
                print(f"\n🔍 Traitement de votre question...")
                result = assistant.ask_legal_question(
                    question, 
                    vector_db, 
                    domain_filter=args.domain
                )
                
                print(f"\n📝 RÉPONSE:")
                print("=" * 60)
                print(result['answer'])
                print("=" * 60)
                
                print(f"\n📚 SOURCES CONSULTÉES:")
                for i, source in enumerate(result['sources'], 1):
                    print(f"  {i}. Article {source['article_id']} - {source['domain']}")
                    print(f"     Pertinence: {source['similarity_score']}")
                    print(f"     Source: {source['source_file']}")
                
            except KeyboardInterrupt:
                print("\n👋 Au revoir!")
                break
            except Exception as e:
                print(f"❌ Erreur: {e}")
    
    elif args.question:
        print(f"🔍 Question: {args.question}")
        result = assistant.ask_legal_question(
            args.question, 
            vector_db, 
            domain_filter=args.domain
        )
        
        print(f"\n📝 RÉPONSE:")
        print("=" * 60)
        print(result['answer'])
        print("=" * 60)
        
        print(f"\n📚 SOURCES:")
        for i, source in enumerate(result['sources'], 1):
            print(f"  {i}. Article {source['article_id']} ({source['domain']})")
            print(f"     Score: {source['similarity_score']}")
    
    else:
        print("❓ Utilisez --question pour poser une question ou --interactive pour le mode interactif")
        print("Exemple: python ollama_client.py --question 'Quelle est la durée légale du travail ?'")