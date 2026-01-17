import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

class AppProvider with ChangeNotifier {
  // ignore: unused_field
  final ApiService _apiService = ApiService();
  
  // État de l'application
  int _currentIndex = 0;
  String _selectedDomain = 'Tous';
  bool _isDarkMode = false;
  final List<Map<String, dynamic>> _chatHistory = [];

  // Getters
  int get currentIndex => _currentIndex;
  String get selectedDomain => _selectedDomain;
  bool get isDarkMode => _isDarkMode;
  List<Map<String, dynamic>> get chatHistory => _chatHistory;

  // Setters
  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  void setSelectedDomain(String domain) {
    _selectedDomain = domain;
    notifyListeners();
  }

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void setDarkMode(bool value) {
    _isDarkMode = value;
    notifyListeners();
  }

  void addToChatHistory(Map<String, dynamic> chat) {
    _chatHistory.insert(0, chat);
    if (_chatHistory.length > 50) {
      _chatHistory.removeLast();
    }
    notifyListeners();
  }

  void clearChatHistory() {
    _chatHistory.clear();
    notifyListeners();
  }

  // Statistiques
  Map<String, dynamic> getStats() {
    return {
      'totalChats': _chatHistory.length,
      'domainsUsed': _chatHistory.map((chat) => chat['domain'] ?? 'Général').toSet().toList(),
      'lastActivity': _chatHistory.isNotEmpty ? _chatHistory.first['timestamp'] : null,
    };
  }
}