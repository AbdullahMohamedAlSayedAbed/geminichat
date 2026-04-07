import 'package:chat_scroll_challenge/viewmodels/api_key/api_key_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiKeyViewModel', () {
    test('validates empty values and trims successful submissions', () {
      final viewModel = ApiKeyViewModel();

      expect(viewModel.submit(), isNull);
      expect(viewModel.state.errorText, 'Please enter a Gemini API key.');
      expect(viewModel.state.canSubmit, isFalse);

      viewModel.updateApiKey('  demo-key  ');

      expect(viewModel.state.canSubmit, isTrue);
      expect(viewModel.submit(), 'demo-key');
      expect(viewModel.state.errorText, isNull);
    });
  });
}
