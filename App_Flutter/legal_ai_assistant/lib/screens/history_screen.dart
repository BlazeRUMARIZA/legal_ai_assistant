import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final chatHistory = appProvider.chatHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Conversations'),
        actions: [
          if (chatHistory.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: () => _showClearHistoryDialog(context, appProvider),
              tooltip: 'Effacer l\'historique',
            ),
        ],
      ),
      body: chatHistory.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Aucun historique de conversation',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Vos conversations apparaîtront ici',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Résumé
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey[100],
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${chatHistory.length} conversation(s)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Dernière: ${_formatDate(chatHistory.first['timestamp'])}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                // Liste des conversations
                Expanded(
                  child: ListView.builder(
                    itemCount: chatHistory.length,
                    itemBuilder: (context, index) {
                      final chat = chatHistory[index];
                      return _buildChatItem(context, chat, index);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildChatItem(BuildContext context, Map<String, dynamic> chat, int index) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _getDomainColor(chat['domain']),
          child: Text(
            '${index + 1}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          chat['question'] ?? 'Question sans titre',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Domaine: ${chat['domain'] ?? 'Général'}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              _formatDate(chat['timestamp']),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Question:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(chat['question'] ?? ''),
                const SizedBox(height: 12),
                const Text(
                  'Réponse:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  chat['answer'] ?? 'Aucune réponse',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (chat['sources'] != null && chat['sources'].isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Sources:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('${chat['sources'].length} source(s) consultée(s)'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getDomainColor(String? domain) {
    final colors = {
      'travail': Colors.blue,
      'famille': Colors.pink,
      'pénal': Colors.red,
      'civil': Colors.green,
      'commercial': Colors.orange,
      'administratif': Colors.purple,
      'fiscal': Colors.teal,
    };
    return colors[domain] ?? Colors.grey;
  }

  String _formatDate(String timestamp) {
    try {
      final date = DateTime.parse(timestamp);
      return DateFormat('dd/MM/yy à HH:mm').format(date);
    } catch (e) {
      return timestamp;
    }
  }

  void _showClearHistoryDialog(BuildContext context, AppProvider appProvider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Effacer l\'historique'),
          content: const Text('Êtes-vous sûr de vouloir supprimer tout l\'historique des conversations ? Cette action est irréversible.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                appProvider.clearChatHistory();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Historique effacé')),
                );
              },
              child: const Text('Effacer', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}