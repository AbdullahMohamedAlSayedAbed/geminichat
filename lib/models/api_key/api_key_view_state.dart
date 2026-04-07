class ApiKeyViewState {
  static const Object _errorTextUnchanged = Object();

  final String apiKey;
  final String? errorText;
  final bool canSubmit;

  const ApiKeyViewState({
    this.apiKey = '',
    this.errorText,
    this.canSubmit = false,
  });

  ApiKeyViewState copyWith({
    String? apiKey,
    Object? errorText = _errorTextUnchanged,
    bool? canSubmit,
  }) {
    return ApiKeyViewState(
      apiKey: apiKey ?? this.apiKey,
      errorText: identical(errorText, _errorTextUnchanged)
          ? this.errorText
          : errorText as String?,
      canSubmit: canSubmit ?? this.canSubmit,
    );
  }
}
