import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Section Apparence
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🎨 Apparence',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Mode sombre'),
                    subtitle: const Text('Activer le thème sombre'),
                    value: appProvider.isDarkMode,
                    onChanged: (value) => appProvider.toggleDarkMode(),
                    secondary: const Icon(Icons.dark_mode),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section Domaine par défaut
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📚 Domaine par Défaut',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Sélectionnez le domaine juridique par défaut pour vos recherches:'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: appProvider.selectedDomain,
                    items: const [
                      DropdownMenuItem(value: 'Tous', child: Text('Tous les domaines')),
                      DropdownMenuItem(value: 'travail', child: Text('Droit du travail')),
                      DropdownMenuItem(value: 'famille', child: Text('Droit de la famille')),
                      DropdownMenuItem(value: 'pénal', child: Text('Droit pénal')),
                      DropdownMenuItem(value: 'civil', child: Text('Droit civil')),
                      DropdownMenuItem(value: 'commercial', child: Text('Droit commercial')),
                      DropdownMenuItem(value: 'administratif', child: Text('Droit administratif')),
                      DropdownMenuItem(value: 'fiscal', child: Text('Droit fiscal')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        appProvider.setSelectedDomain(value);
                      }
                    },
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Domaine par défaut',
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section Application
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚙️ Application',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.info, color: Colors.blue),
                    title: const Text('Version'),
                    subtitle: const Text('1.0.0'),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: const Icon(Icons.storage, color: Colors.green),
                    title: const Text('Stockage'),
                    subtitle: const Text('Gérer l\'espace de stockage'),
                    onTap: () => _showStorageInfo(context, appProvider),
                  ),
                  ListTile(
                    leading: const Icon(Icons.security, color: Colors.orange),
                    title: const Text('Confidentialité'),
                    subtitle: const Text('Paramètres de confidentialité'),
                    onTap: () => _showPrivacyDialog(context),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section À propos
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ℹ️ À propos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.help, color: Colors.purple),
                    title: const Text('Aide et support'),
                    subtitle: const Text('Documentation et assistance'),
                    onTap: () => _showHelpDialog(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.bug_report, color: Colors.red),
                    title: const Text('Signaler un problème'),
                    subtitle: const Text('Problèmes techniques ou suggestions'),
                    onTap: () => _showBugReportDialog(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.gavel, color: Colors.green), // Correction: Icons.gavel au lieu de Icons.legal
                    title: const Text('Mentions légales'),
                    subtitle: const Text('Informations légales importantes'),
                    onTap: () => _showLegalDialog(context),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Bouton de réinitialisation
          Center(
            child: ElevatedButton.icon(
              onPressed: () => _showResetDialog(context, appProvider),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Réinitialiser l\'application'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showStorageInfo(BuildContext context, AppProvider appProvider) {
    final stats = appProvider.getStats();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('💾 Informations de Stockage'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Conversations: ${stats['totalChats']}'),
            Text('• Domaines utilisés: ${stats['domainsUsed'].length}'),
            if (stats['lastActivity'] != null)
              Text('• Dernière activité: ${_formatDate(stats['lastActivity'])}'),
            const SizedBox(height: 16),
            const Text(
              'Les données sont stockées localement sur votre appareil.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🔒 Confidentialité'),
        content: const Text(
          'Cette application respecte votre vie privée:\n\n'
          '• Toutes les données sont stockées localement\n'
          '• Aucune information personnelle n\'est partagée\n'
          '• Les conversations restent sur votre appareil\n'
          '• Conformité RGPD',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('❓ Aide et Support'),
        content: const Text(
          'Pour obtenir de l\'aide ou consulter la documentation:\n\n'
          '• Guide d\'utilisation disponible dans l\'application\n'
          '• FAQ en ligne\n'
          '• Support technique par email\n\n'
          'Nous sommes là pour vous aider!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showBugReportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🐛 Signaler un problème'),
        content: const Text(
          'Pour signaler un problème ou faire une suggestion:\n\n'
          'Email: support@legal-ai.com\n'
          'Tél: +33 1 23 45 67 89\n\n'
          'Merci de décrire le problème en détail.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showLegalDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚖️ Mentions Légales'),
        content: const Text(
          'Assistant Juridique IA v1.0.0\n\n'
          'Cette application est fournie à titre informatif uniquement.\n\n'
          'Les informations juridiques présentées ne constituent pas un conseil juridique professionnel.\n\n'
          'Pour toute situation juridique spécifique, consultez un avocat qualifié.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('J\'ai compris'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog(BuildContext context, AppProvider appProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Réinitialisation'),
        content: const Text(
          'Cette action va:\n\n'
          '• Effacer tout l\'historique des conversations\n'
          '• Réinitialiser les paramètres par défaut\n'
          '• Conserver vos PDFs traités\n\n'
          'Êtes-vous sûr de vouloir continuer?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              appProvider.clearChatHistory();
              appProvider.setSelectedDomain('Tous');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Application réinitialisée')),
              );
            },
            child: const Text('Réinitialiser', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  String _formatDate(String timestamp) {
    try {
      final date = DateTime.parse(timestamp);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return timestamp;
    }
  }
}