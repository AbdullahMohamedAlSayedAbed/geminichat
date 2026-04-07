abstract final class ApiKeyValidator {
  static String? validate(String value) {
    if (value.trim().isEmpty) {
      return 'Please enter a Gemini API key.';
    }

    return null;
  }
}
