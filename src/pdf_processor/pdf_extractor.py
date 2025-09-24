# src/pdf_processor/pdf_extractor.py
import os
import json
import re
from pathlib import Path
from typing import List, Dict, Optional
import PyPDF2
import pdfplumber
import pymupdf4llm
from datetime import datetime

class JuridicalPDFProcessor:
    """Extracteur spécialisé pour les codes juridiques en PDF"""
    
    def __init__(self, input_folder: str, output_folder: str):
        self.input_folder = Path(input_folder)
        self.output_folder = Path(output_folder)
        self.output_folder.mkdir(parents=True, exist_ok=True)
        
        # Patterns pour identifier les articles
        self.article_patterns = [
            r'Article\s+(L\.?\s*\d+[\d\-]*)',  # Article L123-4
            r'Article\s+(R\.?\s*\d+[\d\-]*)',  # Article R123-4
            r'Article\s+(\d+[\d\-]*)',         # Article 123-4
            r'Art\.?\s+(L\.?\s*\d+[\d\-]*)',   # Art. L123-4
            r'Art\.?\s+(\d+[\d\-]*)'           # Art. 123-4
        ]
        
        # Domaines juridiques
        self.legal_domains = {
            'travail': ['travail', 'emploi', 'salarié', 'contrat de travail'],
            'famille': ['famille', 'mariage', 'divorce', 'enfant', 'adoption'],
            'pénal': ['pénal', 'criminel', 'délit', 'contravention', 'peine'],
            'civil': ['civil', 'contrat', 'propriété', 'responsabilité'],
            'commercial': ['commercial', 'société', 'entreprise', 'commerce'],
            'administratif': ['administratif', 'service public', 'administration'],
            'fiscal': ['fiscal', 'impôt', 'taxe', 'contribution']
        }
    
    def extract_text_from_pdf(self, pdf_path: str, method='pdfplumber') -> str:
        """Extrait le texte d'un PDF avec différentes méthodes"""
        try:
            if method == 'pdfplumber':
                return self._extract_with_pdfplumber(pdf_path)
            elif method == 'pymupdf':
                return self._extract_with_pymupdf(pdf_path)
            elif method == 'pypdf2':
                return self._extract_with_pypdf2(pdf_path)
            else:
                raise ValueError(f"Méthode non supportée: {method}")
        except Exception as e:
            print(f"❌ Erreur extraction {pdf_path}: {e}")
            return ""
    
    def _extract_with_pdfplumber(self, pdf_path: str) -> str:
        """Extraction avec pdfplumber (meilleure pour les tableaux)"""
        text = ""
        with pdfplumber.open(pdf_path) as pdf:
            for page in pdf.pages:
                page_text = page.extract_text()
                if page_text:
                    text += page_text + "\n"
        return text
    
    def _extract_with_pymupdf(self, pdf_path: str) -> str:
        """Extraction avec pymupdf (meilleure pour la mise en forme)"""
        return pymupdf4llm.to_markdown(pdf_path)
    
    def _extract_with_pypdf2(self, pdf_path: str) -> str:
        """Extraction avec PyPDF2 (fallback)"""
        text = ""
        with open(pdf_path, 'rb') as file:
            pdf_reader = PyPDF2.PdfReader(file)
            for page in pdf_reader.pages:
                text += page.extract_text() + "\n"
        return text
    
    def detect_domain(self, text: str) -> str:
        """Détecte le domaine juridique du texte"""
        text_lower = text.lower()
        domain_scores = {}
        
        for domain, keywords in self.legal_domains.items():
            score = sum(1 for keyword in keywords if keyword in text_lower)
            domain_scores[domain] = score
        
        # Retourne le domaine avec le score le plus élevé
        best_domain = max(domain_scores, key=domain_scores.get)
        return best_domain if domain_scores[best_domain] > 0 else 'général'
    
    def extract_articles(self, text: str) -> List[Dict]:
        """Extrait les articles du texte"""
        articles = []
        lines = text.split('\n')
        current_article = None
        current_content = []
        
        for line in lines:
            line = line.strip()
            if not line:
                continue
            
            # Chercher un nouvel article
            article_found = False
            for pattern in self.article_patterns:
                match = re.search(pattern, line, re.IGNORECASE)
                if match:
                    # Sauvegarder l'article précédent
                    if current_article:
                        articles.append({
                            'article_id': current_article,
                            'content': '\n'.join(current_content).strip(),
                            'raw_text': '\n'.join(current_content).strip()
                        })
                    
                    # Commencer un nouvel article
                    current_article = match.group(1).replace(' ', '')
                    current_content = [line]
                    article_found = True
                    break
            
            # Si pas d'article trouvé, ajouter à l'article current
            if not article_found and current_article:
                current_content.append(line)
        
        # Sauvegarder le dernier article
        if current_article:
            articles.append({
                'article_id': current_article,
                'content': '\n'.join(current_content).strip(),
                'raw_text': '\n'.join(current_content).strip()
            })
        
        return articles
    
    def clean_article_content(self, content: str) -> str:
        """Nettoie le contenu d'un article"""
        # Supprime les caractères spéciaux en excès
        content = re.sub(r'\s+', ' ', content)
        # Supprime les numéros de page
        content = re.sub(r'Page\s+\d+', '', content)
        # Nettoie les tirets et caractères étranges
        content = re.sub(r'[−–—]+', '-', content)
        return content.strip()
    
    def process_single_pdf(self, pdf_path: str) -> Dict:
        """Traite un seul PDF"""
        print(f"📄 Traitement de: {pdf_path}")
        
        # Extraction du texte
        text = self.extract_text_from_pdf(pdf_path)
        if not text:
            return {'error': 'Impossible d\'extraire le texte'}
        
        # Détection du domaine
        domain = self.detect_domain(text)
        
        # Extraction des articles
        articles = self.extract_articles(text)
        
        # Nettoyage des articles
        for article in articles:
            article['content'] = self.clean_article_content(article['content'])
            article['domain'] = domain
            article['source_file'] = os.path.basename(pdf_path)
            article['processed_date'] = datetime.now().isoformat()
        
        print(f"✅ {len(articles)} articles extraits du domaine '{domain}'")
        
        return {
            'source_file': os.path.basename(pdf_path),
            'domain': domain,
            'articles_count': len(articles),
            'articles': articles
        }
    
    def process_all_pdfs(self) -> List[Dict]:
        """Traite tous les PDFs dans le dossier input"""
        results = []
        pdf_files = list(self.input_folder.glob('*.pdf'))
        
        if not pdf_files:
            print("❌ Aucun fichier PDF trouvé dans le dossier")
            return results
        
        print(f"🚀 Traitement de {len(pdf_files)} fichiers PDF...")
        
        for pdf_file in pdf_files:
            try:
                result = self.process_single_pdf(str(pdf_file))
                results.append(result)
                
                # Sauvegarde individuelle
                output_file = self.output_folder / f"{pdf_file.stem}.json"
                with open(output_file, 'w', encoding='utf-8') as f:
                    json.dump(result, f, ensure_ascii=False, indent=2)
                
            except Exception as e:
                print(f"❌ Erreur avec {pdf_file}: {e}")
                results.append({'error': str(e), 'file': str(pdf_file)})
        
        # Sauvegarde consolidée
        consolidated_file = self.output_folder / "consolidated_legal_data.json"
        with open(consolidated_file, 'w', encoding='utf-8') as f:
            json.dump(results, f, ensure_ascii=False, indent=2)
        
        print(f"✅ Traitement terminé ! Données sauvées dans {self.output_folder}")
        return results

# Script principal
if __name__ == "__main__":
    # Configuration
    INPUT_FOLDER = "data/raw_pdfs"  # Mettez vos PDFs ici
    OUTPUT_FOLDER = "data/processed"
    
    # Créer les dossiers s'ils n'existent pas
    os.makedirs(INPUT_FOLDER, exist_ok=True)
    os.makedirs(OUTPUT_FOLDER, exist_ok=True)
    
    # Traitement
    processor = JuridicalPDFProcessor(INPUT_FOLDER, OUTPUT_FOLDER)
    results = processor.process_all_pdfs()
    
    # Statistiques
    total_articles = sum(r.get('articles_count', 0) for r in results if 'articles_count' in r)
    domains = set(r.get('domain') for r in results if 'domain' in r)
    
    print(f"\n📊 STATISTIQUES:")
    print(f"   - Fichiers traités: {len(results)}")
    print(f"   - Articles extraits: {total_articles}")
    print(f"   - Domaines détectés: {', '.join(domains)}")