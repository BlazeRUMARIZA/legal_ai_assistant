// import 'package:flutter/material.dart';
// import '../services/api_service.dart';

// class ChatScreen extends StatefulWidget {
//   const ChatScreen({super.key});

//   @override
//   State<ChatScreen> createState() => _ChatScreenState();
// }

// class _ChatScreenState extends State<ChatScreen> {
//   final TextEditingController _messageController = TextEditingController();
//   final List<Map<String, dynamic>> _messages = [];
//   final ApiService _apiService = ApiService();
//   bool _isLoading = false;

//   @override
//   void dispose() {
//     _messageController.dispose();
//     super.dispose();
//   }

//   Future<void> _sendMessage() async {
//     if (_messageController.text.trim().isEmpty) return;

//     final message = _messageController.text;
//     setState(() {
//       _messages.add({
//         'text': message,
//         'isUser': 'true',
//         'sources': null,
//       });
//       _isLoading = true;
//       _messageController.clear();
//     });

//     try {
//       final response = await _apiService.sendMessage(
//         message,
//         domainFilter: null, // You can add a domain filter selector in the UI if needed
//       );
      
//       setState(() {
//         _messages.add({
//           'text': response['response'] ?? 'No response',
//           'isUser': 'false',
//           'sources': response['sources'],
//         });
//       });
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(e.toString().replaceAll('Exception: ', '')),
//           backgroundColor: Colors.red,
//           duration: const Duration(seconds: 5),
//           action: SnackBarAction(
//             label: 'Dismiss',
//             onPressed: () {
//               ScaffoldMessenger.of(context).hideCurrentSnackBar();
//             },
//             textColor: Colors.white,
//           ),
//         ),
//       );
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Legal AI Assistant'),
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             child: ListView.builder(
//               padding: const EdgeInsets.all(8),
//               itemCount: _messages.length,
//               itemBuilder: (context, index) {
//                 final message = _messages[index];
//                 final isUser = message['isUser'] == 'true';

//                 return Align(
//                   alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
//                   child: Container(
//                     margin: const EdgeInsets.symmetric(vertical: 4),
//                     padding: const EdgeInsets.all(12),
//                     constraints: BoxConstraints(
//                       maxWidth: MediaQuery.of(context).size.width * 0.8,
//                     ),
//                     decoration: BoxDecoration(
//                       color: isUser ? Colors.blue : Colors.grey[300],
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           message['text']!,
//                           style: TextStyle(
//                             color: isUser ? Colors.white : Colors.black,
//                           ),
//                         ),
//                         if (!isUser && message['sources'] != null) ...[
//                           const SizedBox(height: 8),
//                           const Divider(),
//                           Text(
//                             'Sources:',
//                             style: TextStyle(
//                               color: isUser ? Colors.white70 : Colors.black54,
//                               fontWeight: FontWeight.bold,
//                               fontSize: 12,
//                             ),
//                           ),
//                           ...List<Widget>.from(
//                             (message['sources'] as List).map(
//                               (source) => Padding(
//                                 padding: const EdgeInsets.only(top: 4),
//                                 child: Text(
//                                   '• ${source['reference']}',
//                                   style: TextStyle(
//                                     color: isUser ? Colors.white70 : Colors.black54,
//                                     fontSize: 12,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ],
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//           if (_isLoading)
//             const Padding(
//               padding: EdgeInsets.all(8.0),
//               child: CircularProgressIndicator(),
//             ),
//           Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _messageController,
//                     decoration: const InputDecoration(
//                       hintText: 'Type your message...',
//                       border: OutlineInputBorder(),
//                     ),
//                     onSubmitted: (_) => _sendMessage(),
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 IconButton(
//                   icon: const Icon(Icons.send),
//                   onPressed: _sendMessage,
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/app_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      // Auto-scroll vers le bas quand de nouveaux messages arrivent
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text;
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final domainFilter = appProvider.selectedDomain == 'Tous' 
        ? null 
        : appProvider.selectedDomain;

    setState(() {
      _messages.add({
        'text': message,
        'isUser': true,
        'sources': null,
        'timestamp': DateTime.now().toIso8601String(),
      });
      _isLoading = true;
      _messageController.clear();
    });

    // Auto-scroll vers le bas
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });

    try {
      final response = await _apiService.sendMessage(
        message,
        domainFilter: domainFilter,
      );
      
      final chatResult = {
        'question': message,
        'answer': response['response'] ?? 'No response',
        'sources': response['sources'],
        'domain': response['domain'] ?? domainFilter ?? 'Général',
        'timestamp': DateTime.now().toIso8601String(),
      };

      appProvider.addToChatHistory(chatResult);

      setState(() {
        _messages.add({
          'text': response['response'] ?? 'No response',
          'isUser': false,
          'sources': response['sources'],
          'timestamp': DateTime.now().toIso8601String(),
        });
      });

      // Auto-scroll après la réponse
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    } catch (e) {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Fermer',
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
            textColor: Colors.white,
          ),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final isDarkMode = appProvider.isDarkMode;
        
        return Scaffold(
          body: Column(
            children: [
              // Bannière du domaine sélectionné
              if (appProvider.selectedDomain != 'Tous')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: isDarkMode ? Colors.blue[900] : Colors.blue[50],
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.filter_alt, size: 16, color: isDarkMode ? Colors.blue[100] : Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        'Filtre actif: ${_getDomainName(appProvider.selectedDomain)}',
                        style: TextStyle(
                          color: isDarkMode ? Colors.blue[100] : Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.auto_awesome, 
                              size: 64, 
                              color: isDarkMode ? Colors.blue[200] : Colors.blue
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Assistant Juridique IA',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: isDarkMode ? Colors.blue[200] : Colors.blue,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Posez votre question juridique...',
                              style: TextStyle(
                                fontSize: 16, 
                                color: isDarkMode ? Colors.grey[400] : Colors.grey
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(8),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          final isUser = message['isUser'] == true;

                          return Align(
                            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.8,
                              ),
                              decoration: BoxDecoration(
                                color: isUser 
                                    ? (isDarkMode ? Colors.blue[700] : Colors.blue)
                                    : (isDarkMode ? Colors.grey[700] : Colors.grey[300]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    message['text']!,
                                    style: TextStyle(
                                      color: isUser 
                                          ? Colors.white 
                                          : (isDarkMode ? Colors.white : Colors.black),
                                    ),
                                  ),
                                  if (!isUser && message['sources'] != null) ...[
                                    const SizedBox(height: 8),
                                    Divider(color: isDarkMode ? Colors.grey[500] : Colors.grey[400]),
                                    Text(
                                      'Sources:',
                                      style: TextStyle(
                                        color: isUser 
                                            ? Colors.white70 
                                            : (isDarkMode ? Colors.grey[300] : Colors.black54),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    ...List<Widget>.from(
                                      (message['sources'] as List).map(
                                        (source) => Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            '• ${source['reference']}',
                                            style: TextStyle(
                                              color: isUser 
                                                  ? Colors.white70 
                                                  : (isDarkMode ? Colors.grey[400] : Colors.black54),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        color: isDarkMode ? Colors.blue[200] : Colors.blue,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Recherche en cours...',
                        style: TextStyle(
                          color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Tapez votre message...',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              Icons.send,
                              color: isDarkMode ? Colors.blue[200] : Colors.blue,
                            ),
                            onPressed: _sendMessage,
                          ),
                          filled: isDarkMode,
                          fillColor: isDarkMode ? Colors.grey[800] : null,
                          hintStyle: TextStyle(
                            color: isDarkMode ? Colors.grey[400] : null,
                          ),
                        ),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white : null,
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getDomainName(String domain) {
    final domains = {
      'travail': 'Droit du travail',
      'famille': 'Droit de la famille',
      'pénal': 'Droit pénal',
      'civil': 'Droit civil',
      'commercial': 'Droit commercial',
      'administratif': 'Droit administratif',
      'fiscal': 'Droit fiscal',
    };
    return domains[domain] ?? domain;
  }
}