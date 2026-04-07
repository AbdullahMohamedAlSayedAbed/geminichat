import 'package:flutter/foundation.dart';

import '../../models/api_key/api_key_view_state.dart';
import '../../utils/api_key_validator.dart';

class ApiKeyViewModel extends ChangeNotifier {
  ApiKeyViewState _state = const ApiKeyViewState();

  ApiKeyViewState get state => _state;

  void updateApiKey(String value) {
    final nextError = _state.errorText == null
        ? null
        : ApiKeyValidator.validate(value);

    _state = _state.copyWith(
      apiKey: value,
      errorText: nextError,
      canSubmit: value.trim().isNotEmpty,
    );
    notifyListeners();
  }

  String? submit() {
    final trimmedApiKey = _state.apiKey.trim();
    final errorText = ApiKeyValidator.validate(trimmedApiKey);

    _state = _state.copyWith(
      apiKey: trimmedApiKey,
      errorText: errorText,
      canSubmit: errorText == null,
    );
    notifyListeners();

    if (errorText != null) {
      return null;
    }

    return trimmedApiKey;
  }
}
