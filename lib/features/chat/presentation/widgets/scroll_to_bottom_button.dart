import 'package:flutter/material.dart';

class ScrollToBottomButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isVisible;

  const ScrollToBottomButton({
    super.key,
    required this.onPressed,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return ScaleTransition(scale: animation, child: child);
      },
      child: isVisible
          ? FloatingActionButton(
              key: const ValueKey('scroll_to_bottom_btn'),
              mini: true,
              backgroundColor: Theme.of(context).primaryColor,
              onPressed: onPressed,
              child: const Icon(Icons.arrow_downward, color: Colors.white),
            )
          : const SizedBox.shrink(key: ValueKey('empty_btn')),
    );
  }
}
