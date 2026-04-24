import 'dart:async';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';

/// Titreşim uyarı tipleri
enum VibrationAlertType {
  none,
  keyword,   // Anahtar kelime uyarısı (hafif)
  address,   // Kişiye sesleniş uyarısı (güçlü)
}

/// Tespit edilen uyarı bilgisi
class AlertResult {
  final VibrationAlertType type;
  final String matchedWord;
  final String fullText;

  const AlertResult({
    required this.type,
    required this.matchedWord,
    required this.fullText,
  });

  static const none = AlertResult(
    type: VibrationAlertType.none,
    matchedWord: '',
    fullText: '',
  );
}

class VibrationService {
  bool _isEnabled = true;

  bool get isEnabled => _isEnabled;

  set isEnabled(bool value) {
    _isEnabled = value;
  }

  /// Metni anahtar kelimeler ve hitap ifadeleri için tara
  AlertResult checkText({
    required String text,
    required List<String> alertKeywords,
    required String userName,
  }) {
    final lowerText = _turkishLower(text);

    // Önce kişiye sesleniş kontrolü (daha yüksek öncelik)
    // Kullanıcı adı kontrolü
    if (userName.isNotEmpty && lowerText.contains(_turkishLower(userName))) {
      return AlertResult(
        type: VibrationAlertType.address,
        matchedWord: userName,
        fullText: text,
      );
    }

    // Hitap ifadeleri kontrolü
    for (final term in AppConstants.defaultAddressTerms) {
      // Kelime sınırlarıyla kontrol et
      if (_containsWord(lowerText, _turkishLower(term))) {
        return AlertResult(
          type: VibrationAlertType.address,
          matchedWord: term,
          fullText: text,
        );
      }
    }

    // Anahtar kelime kontrolü
    for (final keyword in alertKeywords) {
      if (_containsWord(lowerText, _turkishLower(keyword))) {
        return AlertResult(
          type: VibrationAlertType.keyword,
          matchedWord: keyword,
          fullText: text,
        );
      }
    }

    return AlertResult.none;
  }

  /// Uyarı tipine göre titreşim tetikle
  Future<void> triggerVibration(VibrationAlertType type) async {
    if (!_isEnabled) return;

    switch (type) {
      case VibrationAlertType.keyword:
        // Senaryo A: Hafif titreşim
        await HapticFeedback.mediumImpact();
        break;

      case VibrationAlertType.address:
        // Senaryo B: Güçlü çoklu titreşim (3 pulse)
        for (int i = 0; i < 3; i++) {
          await HapticFeedback.heavyImpact();
          if (i < 2) {
            await Future.delayed(const Duration(milliseconds: 200));
          }
        }
        break;

      case VibrationAlertType.none:
        break;
    }
  }

  /// Metni kontrol et ve gerekirse titreşimi tetikle
  Future<AlertResult> processText({
    required String text,
    required List<String> alertKeywords,
    required String userName,
  }) async {
    final result = checkText(
      text: text,
      alertKeywords: alertKeywords,
      userName: userName,
    );

    if (result.type != VibrationAlertType.none) {
      await triggerVibration(result.type);
    }

    return result;
  }

  /// Türkçe küçük harf dönüşümü
  String _turkishLower(String text) {
    return text
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase();
  }

  /// Kelime sınırlarıyla kontrol (tam kelime eşleşmesi)
  bool _containsWord(String text, String word) {
    final pattern = RegExp(r'\b' + RegExp.escape(word) + r'\b', caseSensitive: false);
    return pattern.hasMatch(text);
  }
}
