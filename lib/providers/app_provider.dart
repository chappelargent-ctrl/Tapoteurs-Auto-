import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider(this.storage)
      : language = storage.language,
        darkMode = storage.darkMode;

  final StorageService storage;
  String language;
  bool darkMode;

  void setLanguage(String value) {
    if (language == value) return;
    language = value;
    notifyListeners();
  }

  void setDarkMode(bool value) {
    if (darkMode == value) return;
    darkMode = value;
    notifyListeners();
  }
}
