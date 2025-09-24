# app.py - Interface Streamlit pour l'Assistant Juridique
import streamlit as st
import sys
from pathlib import Path
import json
from datetime import datetime
import os

# Ajouter le chemin src au PYTHONPATH
sys.path.append('src')

from pdf_processor.pdf_extractor import JuridicalPDFProcessor
from vector_db.vector_manager import LegalVectorDB
from llm_interface.ollama_client import OllamaLegalAssistant

# Configuration de la page
st.set_page_config(
    page_title="Assistant Juridique IA",
    page_icon="⚖️",
    layout="wide",
    initial_sidebar_state="expanded"
)

# CSS personnalisé
st.markdown("""
<style>
.main-header {
    font-size: 2.5rem;
    color: #1f4e79;
    text-align: center;
    margin-bottom: 2rem;
}
.question-box {
    background-color: #f0f8ff;
    padding: 1rem;
    border-radius: 10px;
    border-left: 4px solid #4CAF50;
}
.answer-box {
    background-color: #f9f9f9;
    padding: 1rem;
    border-radius: 10px;
    border-left: 4px solid #2196F3;
}
.source-box {
    background-color: #fff3e0;
    padding: 0.5rem;
    border-radius: 5px;
    margin: 0.5rem 0;
}
.warning-box {
    background-color: #ffebee;
    padding: 1rem;
    border-radius: 10px;
    border-left: 4px solid #f44336;
    margin: 1rem 0;
}
</style>
""", unsafe_allow_html=True)

@st.cache_resource
def init_components():
    """Initialise les composants (avec cache pour éviter les rechargements)"""
    try:
        # Base vectorielle
        vector_db = LegalVectorDB()
        
        # Assistant LLM
        assistant = OllamaLegalAssistant()
        
        return vector_db, assistant, True
    except Exception as e:
        return None, None, str(e)

def main():
    # Titre principal
    st.markdown('<h1 class="main-header">⚖️ Assistant Juridique IA</h1>', unsafe_allow_html=True)
    
    # Sidebar pour la configuration
    with st.sidebar:
        st.header("⚙️ Configuration")
        
        # Initialisation des composants
        vector_db, assistant, init_status = init_components()
        
        if init_status != True:
            st.error(f"❌ Erreur d'initialisation: {init_status}")
            st.stop()
        
        # Statistiques de la base
        stats = vector_db.get_statistics()
        total_articles = stats.get('total_articles', 0)
        
        if total_articles == 0:
            st.warning("❌ Aucun article dans la base de données!")
            st.info("👆 Utilisez l'onglet 'Gestion des données' pour ajouter vos PDFs")
        else:
            st.success(f"✅ {total_articles} articles chargés")
            
            # Domaines disponibles
            domains = stats.get('domains', {})
            if domains:
                st.subheader("📚 Domaines disponibles:")
                for domain, count in domains.items():
                    st.write(f"• {domain}: {count} articles")
        
        st.divider()
        
        # Configuration du modèle
        st.subheader("🤖 Configuration LLM")
        available_models = assistant.list_available_models()
        
        if available_models:
            selected_model = st.selectbox(
                "Modèle Ollama:",
                available_models,
                index=0 if assistant.model not in available_models else available_models.index(assistant.model)
            )
            
            if selected_model != assistant.model:
                if st.button("Changer de modèle"):
                    assistant.change_model(selected_model)
                    st.rerun()
        else:
            st.error("❌ Aucun modèle Ollama détecté")
            st.info("Assurez-vous qu'Ollama est démarré et qu'un modèle est installé")
    
    # Onglets principaux
    tab1, tab2, tab3 = st.tabs(["💬 Assistant", "📁 Gestion des données", "📊 Statistiques"])
    
    with tab1:
        assistant_interface(vector_db, assistant, stats)
    
    with tab2:
        data_management_interface()
    
    with tab3:
        statistics_interface(vector_db)

def assistant_interface(vector_db, assistant, stats):
    """Interface principale de l'assistant"""
    
    st.header("💬 Posez votre question juridique")
    
    # Zone de question
    col1, col2 = st.columns([3, 1])
    
    with col1:
        user_question = st.text_area(
            "Votre question:",
            placeholder="Ex: Quelle est la durée légale du travail en Burundi ?",
            height=100
        )
    
    with col2:
        # Filtre par domaine
        domains = list(stats.get('domains', {}).keys())
        domain_filter = st.selectbox(
            "Filtrer par domaine:",
            ["Tous"] + domains
        )
        
        if domain_filter == "Tous":
            domain_filter = None
        
        # Nombre de sources
        max_sources = st.slider("Nombre de sources:", 1, 10, 3)
    
    # Bouton de soumission
    if st.button("🔍 Rechercher", type="primary", use_container_width=True):
        if not user_question.strip():
            st.warning("⚠️ Veuillez saisir une question")
            return
        
        if stats.get('total_articles', 0) == 0:
            st.error("❌ Aucun article dans la base de données")
            return
        
        # Traitement de la question
        with st.spinner("🔍 Recherche en cours..."):
            try:
                result = assistant.ask_legal_question(
                    user_question,
                    vector_db,
                    domain_filter=domain_filter,
                    max_articles=max_sources
                )
                
                # Affichage de la question
                st.markdown('<div class="question-box">', unsafe_allow_html=True)
                st.write(f"**❓ Question:** {result['question']}")
                st.markdown('</div>', unsafe_allow_html=True)
                
                # Affichage de la réponse
                st.markdown('<div class="answer-box">', unsafe_allow_html=True)
                st.write("**🤖 Réponse:**")
                st.write(result['answer'])
                st.markdown('</div>', unsafe_allow_html=True)
                
                # Avertissement légal
                st.markdown("""
                <div class="warning-box">
                ⚠️ <strong>AVERTISSEMENT IMPORTANT:</strong><br>
                Cette réponse est fournie à titre informatif uniquement. 
                Pour toute situation juridique spécifique, consultez un avocat qualifié.
                </div>
                """, unsafe_allow_html=True)
                
                # Sources consultées
                if result['sources']:
                    st.subheader("📚 Sources consultées:")
                    
                    for i, source in enumerate(result['sources'], 1):
                        with st.expander(f"📄 Source {i}: Article {source['article_id']} ({source['domain']})"):
                            col1, col2 = st.columns(2)
                            
                            with col1:
                                st.write(f"**Domaine:** {source['domain']}")
                                st.write(f"**Fichier source:** {source['source_file']}")
                                st.write(f"**Score de pertinence:** {source['similarity_score']}")
                            
                            with col2:
                                st.write("**Aperçu du contenu:**")
                                st.write(source['content_preview'])
                
                # Historique de la session
                if 'history' not in st.session_state:
                    st.session_state.history = []
                
                st.session_state.history.append({
                    'timestamp': result['timestamp'],
                    'question': result['question'],
                    'answer': result['answer'][:200] + "...",
                    'sources_count': len(result['sources'])
                })
                
            except Exception as e:
                st.error(f"❌ Erreur lors du traitement: {e}")
    
    # Historique des questions
    if 'history' in st.session_state and st.session_state.history:
        st.divider()
        st.subheader("📋 Historique de la session")
        
        for i, entry in enumerate(reversed(st.session_state.history[-5:]), 1):  # 5 dernières
            with st.expander(f"Question {len(st.session_state.history) - i + 1}: {entry['question'][:50]}..."):
                st.write(f"**Quand:** {entry['timestamp']}")
                st.write(f"**Question:** {entry['question']}")
                st.write(f"**Réponse:** {entry['answer']}")
                st.write(f"**Sources consultées:** {entry['sources_count']}")

def data_management_interface():
    """Interface de gestion des données"""
    
    st.header("📁 Gestion des données juridiques")
    
    col1, col2 = st.columns(2)
    
    with col1:
        st.subheader("📤 Traitement des PDFs")
        
        # Upload de fichiers
        uploaded_files = st.file_uploader(
            "Sélectionnez vos codes juridiques (PDF):",
            type=['pdf'],
            accept_multiple_files=True
        )
        
        if uploaded_files:
            st.success(f"✅ {len(uploaded_files)} fichier(s) sélectionné(s)")
            
            # Créer le dossier temporaire
            temp_dir = Path("data/temp_uploads")
            temp_dir.mkdir(parents=True, exist_ok=True)
            
            # Sauvegarder les fichiers uploadés
            saved_files = []
            for uploaded_file in uploaded_files:
                file_path = temp_dir / uploaded_file.name
                with open(file_path, 'wb') as f:
                    f.write(uploaded_file.read())
                saved_files.append(str(file_path))
                st.write(f"📄 {uploaded_file.name} - {uploaded_file.size} bytes")
            
            if st.button("🚀 Traiter les PDFs", type="primary"):
                with st.spinner("Traitement en cours..."):
                    try:
                        # Traitement avec le processeur PDF
                        processor = JuridicalPDFProcessor(
                            str(temp_dir),
                            "data/processed"
                        )
                        results = processor.process_all_pdfs()
                        
                        # Ajout à la base vectorielle
                        vector_db = LegalVectorDB()
                        consolidated_file = "data/processed/consolidated_legal_data.json"
                        
                        if os.path.exists(consolidated_file):
                            success = vector_db.add_articles_from_json(consolidated_file)
                            
                            if success:
                                st.success("✅ PDFs traités et ajoutés à la base vectorielle!")
                                st.rerun()
                            else:
                                st.error("❌ Erreur lors de l'ajout à la base vectorielle")
                        else:
                            st.error("❌ Erreur lors du traitement des PDFs")
                        
                        # Nettoyage des fichiers temporaires
                        for file_path in saved_files:
                            os.remove(file_path)
                        
                    except Exception as e:
                        st.error(f"❌ Erreur: {e}")
    
    with col2:
        st.subheader("🗂️ Gestion de la base")
        
        # Boutons d'action
        if st.button("📊 Actualiser les statistiques"):
            st.rerun()
        
        st.divider()
        
        # Actions dangereuses
        st.warning("⚠️ Actions dangereuses")
        
        if st.button("🗑️ Vider la base vectorielle", type="secondary"):
            if st.checkbox("Je confirme vouloir supprimer toutes les données"):
                vector_db = LegalVectorDB()
                vector_db.delete_collection()
                st.success("✅ Base vectorielle vidée")
                st.rerun()

def statistics_interface(vector_db):
    """Interface des statistiques"""
    
    st.header("📊 Statistiques détaillées")
    
    stats = vector_db.get_statistics()
    
    col1, col2, col3 = st.columns(3)
    
    with col1:
        st.metric("📚 Total articles", stats.get('total_articles', 0))
    
    with col2:
        st.metric("📁 Fichiers sources", stats.get('source_files', 0))
    
    with col3:
        st.metric("🏷️ Domaines", len(stats.get('domains', {})))
    
    # Graphiques
    if stats.get('domains'):
        st.subheader("📈 Répartition par domaines")
        
        domains_data = stats['domains']
        st.bar_chart(domains_data)
        
        # Tableau détaillé
        st.subheader("📋 Détail par domaine")
        domain_table = [
            {"Domaine": domain, "Nombre d'articles": count, "Pourcentage": f"{count/stats['total_articles']*100:.1f}%"}
            for domain, count in domains_data.items()
        ]
        st.table(domain_table)
    
    # Liste des fichiers sources
    if stats.get('source_list'):
        st.subheader("📄 Fichiers sources")
        for source_file in stats['source_list']:
            st.write(f"• {source_file}")

if __name__ == "__main__":
    main()