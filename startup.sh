#!/bin/bash
# startup.sh - Script de démarrage pour l'Assistant Juridique IA

# =============================================================================
# CONFIGURATION ET DÉMARRAGE ASSISTANT JURIDIQUE IA
# =============================================================================

echo "🚀 Démarrage de l'Assistant Juridique IA"
echo "========================================"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction de logging
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Vérifier si on est dans l'environnement virtuel
check_venv() {
    if [[ "$VIRTUAL_ENV" == "" ]]; then
        log_warning "Environnement virtuel non activé"
        if [ -d "legal_ai_env" ]; then
            log_info "Activation de l'environnement virtuel..."
            source legal_ai_env/bin/activate
            log_success "Environnement virtuel activé"
        else
            log_error "Environnement virtuel introuvable. Exécutez d'abord l'installation."
            exit 1
        fi
    else
        log_success "Environnement virtuel actif: $VIRTUAL_ENV"
    fi
}

# Vérifier les dépendances Python
check_dependencies() {
    log_info "Vérification des dépendances Python..."
    
    required_packages=("streamlit" "langchain" "chromadb" "sentence-transformers" "PyPDF2")
    missing_packages=()
    
    for package in "${required_packages[@]}"; do
        if ! python -c "import $package" 2>/dev/null; then
            missing_packages+=("$package")
        fi
    done
    
    if [ ${#missing_packages[@]} -ne 0 ]; then
        log_error "Packages manquants: ${missing_packages[*]}"
        log_info "Installation des packages manquants..."
        pip install "${missing_packages[@]}"
    else
        log_success "Toutes les dépendances Python sont installées"
    fi
}

# Vérifier Ollama
check_ollama() {
    log_info "Vérification d'Ollama..."
    
    if ! command -v ollama &> /dev/null; then
        log_error "Ollama n'est pas installé"
        log_info "Installation d'Ollama..."
        curl -fsSL https://ollama.com/install.sh | sh
        
        # Démarrer le service
        sudo systemctl start ollama
        sudo systemctl enable ollama
    else
        log_success "Ollama est installé"
    fi
    
    # Vérifier si Ollama fonctionne
    if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
        log_success "Service Ollama en cours d'exécution"
    else
        log_warning "Service Ollama non démarré, tentative de démarrage..."
        ollama serve &
        sleep 5
        
        if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
            log_success "Service Ollama démarré avec succès"
        else
            log_error "Impossible de démarrer Ollama"
            exit 1
        fi
    fi
    
    # Vérifier les modèles installés
    models=$(ollama list 2>/dev/null | grep -v "NAME" | wc -l)
    if [ "$models" -eq 0 ]; then
        log_warning "Aucun modèle installé"
        log_info "Installation du modèle Mistral 7B..."
        ollama pull mistral:7b
        log_success "Modèle Mistral 7B installé"
    else
        log_success "$models modèle(s) disponible(s)"
    fi
}

# Vérifier la structure des dossiers
check_directories() {
    log_info "Vérification de la structure des dossiers..."
    
    directories=(
        "data/raw_pdfs"
        "data/processed" 
        "data/embeddings"
        "src/pdf_processor"
        "src/vector_db"
        "src/llm_interface"
        "docs/examples"
    )
    
    for dir in "${directories[@]}"; do
        if [ ! -d "$dir" ]; then
            mkdir -p "$dir"
            log_info "Dossier créé: $dir"
        fi
    done
    
    log_success "Structure des dossiers OK"
}

# Vérifier les fichiers nécessaires
check_files() {
    log_info "Vérification des fichiers du projet..."
    
    required_files=(
        "src/pdf_processor/pdf_extractor.py"
        "src/vector_db/vector_manager.py" 
        "src/llm_interface/ollama_client.py"
        "app.py"
    )
    
    missing_files=()
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            missing_files+=("$file")
        fi
    done
    
    if [ ${#missing_files[@]} -ne 0 ]; then
        log_error "Fichiers manquants: ${missing_files[*]}"
        log_error "Assurez-vous d'avoir tous les fichiers du projet"
        exit 1
    else
        log_success "Tous les fichiers requis sont présents"
    fi
}

# Créer les fichiers __init__.py
create_init_files() {
    log_info "Création des fichiers __init__.py..."
    
    init_files=(
        "src/__init__.py"
        "src/pdf_processor/__init__.py"
        "src/vector_db/__init__.py"
        "src/llm_interface/__init__.py"
    )
    
    for init_file in "${init_files[@]}"; do
        if [ ! -f "$init_file" ]; then
            touch "$init_file"
            log_info "Créé: $init_file"
        fi
    done
}

# Afficher le menu principal
show_menu() {
    echo ""
    log_info "Que voulez-vous faire ?"
    echo "1) 🖥️  Lancer l'interface Streamlit"
    echo "2) 📄 Traiter des PDFs (ligne de commande)"
    echo "3) 🔍 Tester une question (ligne de commande)" 
    echo "4) 📊 Afficher les statistiques"
    echo "5) 🛠️  Mode interactif (ligne de commande)"
    echo "6) 🔧 Maintenance et diagnostics"
    echo "7) 📚 Voir la documentation"
    echo "8) ❌ Quitter"
    echo ""
    read -p "Votre choix (1-8): " choice
}

# Lancer Streamlit
launch_streamlit() {
    log_info "Lancement de l'interface Streamlit..."
    log_info "L'interface sera disponible sur: http://localhost:8501"
    log_warning "Appuyez sur Ctrl+C pour arrêter le serveur"
    
    # Vérifier si le port 8501 est libre
    if netstat -tuln | grep -q ":8501 "; then
        log_warning "Le port 8501 est déjà utilisé"
        read -p "Utiliser un autre port? (y/N): " use_other_port
        if [[ $use_other_port =~ ^[Yy]$ ]]; then
            read -p "Nouveau port: " port
            streamlit run app.py --server.port $port
        else
            log_info "Tentative de lancement sur le port 8501..."
            streamlit run app.py
        fi
    else
        streamlit run app.py
    fi
}

# Traiter les PDFs en ligne de commande
process_pdfs_cli() {
    log_info "Traitement des PDFs..."
    
    if [ ! "$(ls -A data/raw_pdfs 2>/dev/null)" ]; then
        log_error "Aucun fichier PDF dans data/raw_pdfs/"
        log_info "Copiez vos PDFs dans le dossier data/raw_pdfs/ et relancez"
        return 1
    fi
    
    log_info "PDFs trouvés dans data/raw_pdfs/:"
    ls -la data/raw_pdfs/*.pdf 2>/dev/null || log_warning "Aucun PDF trouvé"
    
    echo ""
    read -p "Continuer le traitement? (y/N): " confirm
    if [[ $confirm =~ ^[Yy]$ ]]; then
        python -c "
import sys
sys.path.append('src')
from pdf_processor.pdf_extractor import JuridicalPDFProcessor
from vector_db.vector_manager import LegalVectorDB

# Traitement des PDFs
processor = JuridicalPDFProcessor('data/raw_pdfs', 'data/processed')
results = processor.process_all_pdfs()

# Ajout à la base vectorielle
vector_db = LegalVectorDB()
success = vector_db.add_articles_from_json('data/processed/consolidated_legal_data.json')

if success:
    stats = vector_db.get_statistics()
    print(f'✅ {stats.get(\"total_articles\", 0)} articles ajoutés à la base vectorielle')
else:
    print('❌ Erreur lors de l\'ajout à la base vectorielle')
"
    fi
}

# Tester une question
test_question() {
    log_info "Test d'une question juridique..."
    
    echo ""
    read -p "Votre question: " question
    
    if [ -z "$question" ]; then
        log_error "Question vide"
        return 1
    fi
    
    echo ""
    read -p "Filtrer par domaine (optionnel): " domain
    
    log_info "Traitement de la question..."
    
    python -c "
import sys
sys.path.append('src')
from vector_db.vector_manager import LegalVectorDB
from llm_interface.ollama_client import OllamaLegalAssistant

try:
    vector_db = LegalVectorDB()
    assistant = OllamaLegalAssistant()
    
    domain_filter = '$domain' if '$domain' else None
    
    result = assistant.ask_legal_question(
        '$question',
        vector_db,
        domain_filter=domain_filter
    )
    
    print('\n📝 RÉPONSE:')
    print('=' * 60)
    print(result['answer'])
    print('=' * 60)
    
    print('\n📚 SOURCES:')
    for i, source in enumerate(result['sources'], 1):
        print(f'  {i}. Article {source[\"article_id\"]} ({source[\"domain\"]})')
        print(f'     Score: {source[\"similarity_score\"]}')
        print(f'     Source: {source[\"source_file\"]}')

except Exception as e:
    print(f'❌ Erreur: {e}')
"
}

# Afficher les statistiques
show_statistics() {
    log_info "Statistiques de la base de données..."
    
    python -c "
import sys
sys.path.append('src')
from vector_db.vector_manager import LegalVectorDB

try:
    vector_db = LegalVectorDB()
    stats = vector_db.get_statistics()
    
    print('\n📊 STATISTIQUES:')
    print(f'Total articles: {stats.get(\"total_articles\", 0)}')
    print(f'Fichiers sources: {stats.get(\"source_files\", 0)}')
    print(f'Domaines: {len(stats.get(\"domains\", {}))}')
    
    print('\nRépartition par domaines:')
    for domain, count in stats.get('domains', {}).items():
        percentage = count / stats['total_articles'] * 100 if stats['total_articles'] > 0 else 0
        print(f'  - {domain}: {count} articles ({percentage:.1f}%)')
    
    print('\nFichiers sources:')
    for source in stats.get('source_list', []):
        print(f'  - {source}')

except Exception as e:
    print(f'❌ Erreur: {e}')
"
}

# Mode interactif
interactive_mode() {
    log_info "Lancement du mode interactif..."
    
    python src/llm_interface/ollama_client.py --interactive
}

# Maintenance et diagnostics
maintenance_menu() {
    echo ""
    log_info "Menu de maintenance:"
    echo "1) 🔍 Tester la connexion Ollama"
    echo "2) 📦 Lister les modèles Ollama"
    echo "3) 🗑️  Vider la base vectorielle"
    echo "4) 🔄 Réinstaller les dépendances"
    echo "5) 📁 Nettoyer les fichiers temporaires"
    echo "6) 🔙 Retour au menu principal"
    
    read -p "Votre choix (1-6): " maint_choice
    
    case $maint_choice in
        1)
            log_info "Test de connexion Ollama..."
            if curl -s http://localhost:11434/api/tags > /dev/null; then
                log_success "✅ Ollama fonctionne correctement"
                ollama list
            else
                log_error "❌ Ollama ne répond pas"
            fi
            ;;
        2)
            log_info "Modèles Ollama installés:"
            ollama list
            ;;
        3)
            log_warning "⚠️  Cette action supprimera toutes les données!"
            read -p "Confirmer la suppression? (y/N): " confirm
            if [[ $confirm =~ ^[Yy]$ ]]; then
                python -c "
import sys
sys.path.append('src')
from vector_db.vector_manager import LegalVectorDB
vector_db = LegalVectorDB()
vector_db.delete_collection()
print('✅ Base vectorielle vidée')
"
            fi
            ;;
        4)
            log_info "Réinstallation des dépendances..."
            pip install --force-reinstall -r requirements.txt
            ;;
        5)
            log_info "Nettoyage des fichiers temporaires..."
            rm -rf data/temp_uploads/*
            rm -rf __pycache__
            rm -rf src/__pycache__
            rm -rf src/*/__pycache__
            log_success "Nettoyage terminé"
            ;;
        6)
            return
            ;;
        *)
            log_error "Choix invalide"
            ;;
    esac
    
    echo ""
    read -p "Appuyez sur Entrée pour continuer..."
}

# Documentation
show_documentation() {
    cat << EOF

📚 DOCUMENTATION ASSISTANT JURIDIQUE IA
======================================

🚀 DÉMARRAGE RAPIDE:
1. Placez vos PDFs juridiques dans data/raw_pdfs/
2. Lancez le script: ./startup.sh
3. Choisissez l'option 2 pour traiter les PDFs
4. Lancez l'interface avec l'option 1

📁 STRUCTURE DU PROJET:
├── data/
│   ├── raw_pdfs/          # PDFs à traiter
│   ├── processed/         # Données extraites (JSON)
│   └── embeddings/        # Base vectorielle ChromaDB
├── src/
│   ├── pdf_processor/     # Extraction PDF
│   ├── vector_db/         # Base vectorielle
│   └── llm_interface/     # Interface Ollama
├── app.py                 # Interface Streamlit
└── startup.sh            # Script de démarrage

🛠️  COMMANDES UTILES:
- Traiter PDFs: python src/pdf_processor/pdf_extractor.py
- Question CLI: python src/llm_interface/ollama_client.py --question "..."
- Streamlit: streamlit run app.py
- Stats DB: python src/vector_db/vector_manager.py --stats

🔧 DÉPANNAGE:
- Ollama ne démarre pas: sudo systemctl start ollama
- Port 8501 occupé: streamlit run app.py --server.port 8502
- Modèle manquant: ollama pull mistral:7b
- Permissions: chmod +x startup.sh

📋 FORMATS PDF SUPPORTÉS:
- Codes juridiques structurés
- Documents avec numérotation d'articles
- PDFs avec texte sélectionnable (OCR si nécessaire)

⚖️  DOMAINES JURIDIQUES:
- Travail, Famille, Pénal, Civil
- Commercial, Administratif, Fiscal
- Détection automatique du domaine

EOF
    
    echo ""
    read -p "Appuyez sur Entrée pour continuer..."
}

# Créer le fichier requirements.txt
create_requirements() {
    log_info "Création du fichier requirements.txt..."
    
    cat > requirements.txt << EOF
# Assistant Juridique IA - Requirements
streamlit>=1.28.0
langchain>=0.0.350
langchain-community>=0.0.1
chromadb>=0.4.0
sentence-transformers>=2.2.0
PyPDF2>=3.0.0
pdfplumber>=0.9.0
pymupdf4llm>=0.0.5
torch>=2.0.0
torchvision>=0.15.0
torchaudio>=2.0.0
pandas>=1.5.0
numpy>=1.24.0
regex>=2023.0.0
python-dotenv>=1.0.0
fastapi>=0.104.0
uvicorn>=0.24.0
python-multipart>=0.0.6
requests>=2.31.0
EOF
    
    log_success "Fichier requirements.txt créé"
}

# Script principal
main() {
    echo "🔍 Vérifications préliminaires..."
    
    # Vérifications
    check_venv
    check_dependencies
    check_ollama
    check_directories
    check_files
    create_init_files
    create_requirements
    
    log_success "✅ Système prêt!"
    
    # Menu principal
    while true; do
        show_menu
        
        case $choice in
            1)
                launch_streamlit
                ;;
            2)
                process_pdfs_cli
                ;;
            3)
                test_question
                ;;
            4)
                show_statistics
                ;;
            5)
                interactive_mode
                ;;
            6)
                maintenance_menu
                ;;
            7)
                show_documentation
                ;;
            8)
                log_info "Au revoir! 👋"
                exit 0
                ;;
            *)
                log_error "Choix invalide. Veuillez choisir entre 1 et 8."
                ;;
        esac
        
        echo ""
        read -p "Appuyez sur Entrée pour revenir au menu..."
    done
}

# Gestion des signaux
trap 'echo -e "\n${YELLOW}Arrêt demandé...${NC}"; exit 0' INT TERM

# Point d'entrée
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi