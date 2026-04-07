import 'package:google_generative_ai/google_generative_ai.dart';

import '../../models/chat/picked_attachment.dart';

class GeminiChatService {
  GeminiChatService({
    required String apiKey,
    this.modelName = 'gemini-2.5-flash-lite',
  }) {
    final model = GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      safetySettings: [
        SafetySetting(
          HarmCategory.dangerousContent,
          HarmBlockThreshold.none,
        ),
      ],
    );
    _chatSession = model.startChat();
  }

  final String modelName;
  late final ChatSession _chatSession;

  Stream<String> sendText(String text) {
    return _textChunksFrom(_chatSession.sendMessageStream(Content.text(text)));
  }

  Stream<String> sendImage(PickedAttachment attachment) {
    return _textChunksFrom(
      _chatSession.sendMessageStream(
        Content.multi([
          TextPart(
            'Describe the attached image and help the user with it.',
          ),
          DataPart(attachment.mimeType, attachment.bytes),
        ]),
      ),
    );
  }

  Stream<String> sendFile(PickedAttachment attachment) {
    return _textChunksFrom(
      _chatSession.sendMessageStream(
        Content.multi([
          TextPart(
            'Analyze the attached file "${attachment.fileName}" and answer the user.',
          ),
          DataPart(attachment.mimeType, attachment.bytes),
        ]),
      ),
    );
  }

  Stream<String> _textChunksFrom(
    Stream<GenerateContentResponse> responses,
  ) async* {
    await for (final chunk in responses) {
      final text = chunk.text;
      if (text != null && text.isNotEmpty) {
        yield text;
      }
    }
  }

  void dispose() {}
}
