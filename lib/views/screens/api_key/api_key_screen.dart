import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../viewmodels/api_key/api_key_view_model.dart';
import '../../../widgets/common/app_primary_button.dart';
import '../../../widgets/common/app_text_field.dart';
import '../chat/chat_screen.dart';

class ApiKeyScreen extends StatelessWidget {
  const ApiKeyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.select((ApiKeyViewModel viewModel) => viewModel.state);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Chat Auto-Scroll Challenge',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Enter your Gemini API key to start.\nGet a free key at ai.google.dev',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                AppTextField(
                  hintText: 'Gemini API Key',
                  obscureText: true,
                  errorText: state.errorText,
                  onChanged: context.read<ApiKeyViewModel>().updateApiKey,
                  onSubmitted: (_) => _submit(context),
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: 'Start Chat',
                  onPressed: state.canSubmit ? () => _submit(context) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit(BuildContext context) {
    final apiKey = context.read<ApiKeyViewModel>().submit();
    if (apiKey == null) {
      return;
    }

    Navigator.of(context).push(ChatScreen.route(apiKey: apiKey));
  }
}
