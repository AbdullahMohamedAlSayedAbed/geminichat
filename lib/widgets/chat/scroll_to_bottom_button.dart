import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';

class ScrollToBottomButton extends StatelessWidget {
  final Animation<double> animation;
  final VoidCallback onPressed;
  final bool isVisible;

  const ScrollToBottomButton({
    super.key,
    required this.animation,
    required this.onPressed,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) {
      return const SizedBox.shrink(
        key: ValueKey('scroll_to_bottom_button_hidden'),
      );
    }

    return ScrollToBottom(
      key: const ValueKey('scroll_to_bottom_button'),
      animation: animation,
      onPressed: onPressed,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
    );
  }
}
