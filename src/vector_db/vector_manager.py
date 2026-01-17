# src/vector_db/vector_manager.py
import json
import os
from pathlib import Path
from typing import List, Dict, Optional
import chromadb
from chromadb.config import Settings
from sentence_transformers import SentenceTransformer
import numpy as np

class LegalVectorDB:
    """Gestionnaire de base de données vectorielle pour les articles juridiques"""
    
    def __init__(self, db_path: str = "data/embeddings"):
        self.db_path = Path(db_path)
        self.db_path.mkdir(parents=True, exist_ok=True)
        
        # Configuration ChromaDB
        self.client = chromadb.PersistentClient(
            path=str(self.db_path),
            settings=Settings(anonymized_telemetry=False)
        )
        
        # Modèle d'embedding multilingue (français/anglais)
        print("🔄 Chargement du modèle d'embedding...")
        self.embedding_model = SentenceTransformer(
            'paraphrase-multilingual-MiniLM-L12-v2'
        )
        print("✅ Modèle d'embedding chargé")
        
        # Collection pour les articles juridiques
        self.collection = self.client.get_or_create_collection(
            name="legal_articles",
            metadata={"description": "Articles de codes juridiques burundais"}
        )
    
    def create_embeddings(self, texts: List[str]) -> List[List[float]]:
        """Crée des embeddings pour une liste de textes"""
        embeddings = self.embedding_model.encode(texts, show_progress_bar=True)
        return embeddings.tolist()
    
    def add_articles_from_json(self, json_file_path: str) -> bool:
        """Ajoute les articles depuis un fichier JSON traité"""
        try:
            with open(json_file_path, 'r', encoding='utf-8') as f:
                data = json.load(f)
            
            # Traiter les articles selon la structure du JSON
            if isinstance(data, list):
                # Format consolidé
                all_articles = []
                for file_data in data:
                    if 'articles' in file_data:
                        all_articles.extend(file_data['articles'])
            else:
                # Format simple
                all_articles = data.get('articles', [])
            
            if not all_articles:
                print("❌ Aucun article trouvé dans le JSON")
                return False
            
            return self.add_articles(all_articles)
            
        except Exception as e:
            print(f"❌ Erreur lecture JSON {json_file_path}: {e}")
            return False
    
    def add_articles(self, articles: List[Dict]) -> bool:
        """Ajoute une liste d'articles à la base vectorielle"""
        try:
            print(f"🔄 Ajout de {len(articles)} articles à la base vectorielle...")
            
            # Préparer les données
            ids = []
            texts = []
            metadatas = []
            
            for i, article in enumerate(articles):
                article_id = article.get('article_id', f'art_{i}')
                content = article.get('content', '')
                
                if not content:
                    continue
                
                # ID unique
                unique_id = f"{article.get('domain', 'unknown')}_{article_id}_{i}"
                ids.append(unique_id)
                
                # Texte pour l'embedding (titre + contenu)
                search_text = f"Article {article_id}: {content}"
                texts.append(search_text)
                
                # Métadonnées
                metadata = {
                    'article_id': article_id,
                    'domain': article.get('domain', 'unknown'),
                    'source_file': article.get('source_file', 'unknown'),
                    'content': content[:1000],  # Limite pour les métadonnées
                    'full_content': content,
                    'processed_date': article.get('processed_date', '')
                }
                metadatas.append(metadata)
            
            if not texts:
                print("❌ Aucun contenu valide trouvé")
                return False
            
            # Créer les embeddings
            print("🔄 Création des embeddings...")
            embeddings = self.create_embeddings(texts)
            
            # Ajouter à ChromaDB
            self.collection.add(
                ids=ids,
                embeddings=embeddings,
                metadatas=metadatas,
                documents=texts
            )
            
            print(f"✅ {len(texts)} articles ajoutés avec succès!")
            return True
            
        except Exception as e:
            print(f"❌ Erreur ajout articles: {e}")
            return False
    
    def search_similar_articles(self, 
                              query: str, 
                              n_results: int = 5,
                              domain_filter: Optional[str] = None) -> List[Dict]:
        """Recherche les articles similaires à une requête"""
        try:
            # Filtres optionnels
            where_clause = None
            if domain_filter:
                where_clause = {"domain": {"$eq": domain_filter}}
            
            # Recherche vectorielle
            results = self.collection.query(
                query_texts=[query],
                n_results=n_results,
                where=where_clause
            )
            
            # Format des résultats
            formatted_results = []
            if results['documents'] and results['documents'][0]:
                for i in range(len(results['documents'][0])):
                    metadata = results['metadatas'][0][i]
                    formatted_results.append({
                        'article_id': metadata.get('article_id'),
                        'domain': metadata.get('domain'),
                        'content': metadata.get('full_content'),
                        'source_file': metadata.get('source_file'),
                        'similarity_score': 1 - results['distances'][0][i],  # Convert distance to similarity
                        'document': results['documents'][0][i]
                    })
            
            return formatted_results
            
        except Exception as e:
            print(f"❌ Erreur recherche: {e}")
            return []
    
    def get_statistics(self) -> Dict:
        """Retourne les statistiques de la base de données"""
        try:
            count = self.collection.count()
            
            # Récupérer quelques échantillons pour les statistiques
            sample = self.collection.peek(limit=1000)
            
            domains = {}
            sources = set()
            
            if sample['metadatas']:
                for metadata in sample['metadatas']:
                    domain = metadata.get('domain', 'unknown')
                    domains[domain] = domains.get(domain, 0) + 1
                    sources.add(metadata.get('source_file', 'unknown'))
            
            return {
                'total_articles': count,
                'domains': domains,
                'source_files': len(sources),
                'source_list': list(sources)
            }
            
        except Exception as e:
            print(f"❌ Erreur statistiques: {e}")
            return {}
    
    def delete_collection(self):
        """Supprime toute la collection (attention!)"""
        try:
            self.client.delete_collection("legal_articles")
            self.collection = self.client.get_or_create_collection(
                name="legal_articles",
                metadata={"description": "Articles de codes juridiques burundais"}
            )
            print("✅ Collection supprimée et recréée")
        except Exception as e:
            print(f"❌ Erreur suppression: {e}")

# Script de test et gestion
if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description="Gestionnaire de base vectorielle juridique")
    parser.add_argument('--add-json', help='Ajouter articles depuis un fichier JSON')
    parser.add_argument('--search', help='Rechercher des articles')
    parser.add_argument('--domain', help='Filtrer par domaine juridique')
    parser.add_argument('--stats', action='store_true', help='Afficher les statistiques')
    parser.add_argument('--reset', action='store_true', help='Reset la base de données')
    
    args = parser.parse_args()
    
    # Initialiser la DB
    db = LegalVectorDB()
    
    if args.reset:
        print("⚠️  Suppression de la base de données...")
        db.delete_collection()
    
    if args.add_json:
        if os.path.exists(args.add_json):
            db.add_articles_from_json(args.add_json)
        else:
            print(f"❌ Fichier non trouvé: {args.add_json}")
    
    if args.search:
        print(f"🔍 Recherche: '{args.search}'")
        results = db.search_similar_articles(
            args.search, 
            n_results=3,
            domain_filter=args.domain
        )
        
        for i, result in enumerate(results, 1):
            print(f"\n--- Résultat {i} ---")
            print(f"Article: {result['article_id']}")
            print(f"Domaine: {result['domain']}")
            print(f"Score: {result['similarity_score']:.3f}")
            print(f"Contenu: {result['content'][:200]}...")
    
    if args.stats:
        stats = db.get_statistics()
        print("\n📊 STATISTIQUES DE LA BASE:")
        print(f"Total articles: {stats.get('total_articles', 0)}")
        print(f"Fichiers sources: {stats.get('source_files', 0)}")
        print("Domaines:")
        for domain, count in stats.get('domains', {}).items():
            print(f"  - {domain}: {count} articles")