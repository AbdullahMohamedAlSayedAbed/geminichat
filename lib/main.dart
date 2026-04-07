import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'viewmodels/api_key/api_key_view_model.dart';
import 'views/screens/api_key/api_key_screen.dart';

void main() {
  runApp(const ChatScrollChallenge());
}

class ChatScrollChallenge extends StatelessWidget {
  const ChatScrollChallenge({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat Scroll Challenge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      home: ChangeNotifierProvider(
        create: (_) => ApiKeyViewModel(),
        child: const ApiKeyScreen(),
      ),
    );
  }
}
