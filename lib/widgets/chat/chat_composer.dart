import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:provider/provider.dart';

class ChatComposer extends StatefulWidget {
  final bool isStreaming;
  final bool canSend;
  final bool canAttach;
  final Future<void> Function(String text)? onSend;
  final VoidCallback? onStop;
  final VoidCallback? onAttachmentTap;

  const ChatComposer({
    super.key,
    required this.isStreaming,
    required this.canSend,
    required this.canAttach,
    this.onSend,
    this.onStop,
    this.onAttachmentTap,
  });

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final GlobalKey _measureKey = GlobalKey();
  late final TextEditingController _textController;
  late final FocusNode _focusNode;

  bool get _hasDraft => _textController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController()..addListener(_handleDraftChanged);
    _focusNode = FocusNode()..onKeyEvent = _handleKeyEvent;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(covariant ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _textController
      ..removeListener(_handleDraftChanged)
      ..dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafeArea = MediaQuery.of(context).padding.bottom;
    final theme = context.select(
      (ChatTheme chatTheme) => (
        bodyMedium: chatTheme.typography.bodyMedium,
        onSurface: chatTheme.colors.onSurface,
        surfaceContainerHigh: chatTheme.colors.surfaceContainerHigh,
        surfaceContainerLow: chatTheme.colors.surfaceContainerLow,
      ),
    );

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ClipRect(
        child: Container(
          key: _measureKey,
          color: theme.surfaceContainerLow,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomSafeArea).add(
              const EdgeInsets.all(8),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.attachment),
                  color: theme.onSurface.withValues(alpha: 0.5),
                  onPressed: widget.canAttach ? widget.onAttachmentTap : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 3,
                    autocorrect: true,
                    autofocus: false,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.newline,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'Type a message',
                      hintStyle: theme.bodyMedium.copyWith(
                        color: theme.onSurface.withValues(alpha: 0.5),
                      ),
                      border: const OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                      filled: true,
                      fillColor: theme.surfaceContainerHigh.withValues(
                        alpha: 0.8,
                      ),
                      hoverColor: Colors.transparent,
                    ),
                    style: theme.bodyMedium.copyWith(color: theme.onSurface),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: ValueKey(
                    widget.isStreaming ? 'composer_stop_button' : 'composer_send_button',
                  ),
                  icon: widget.isStreaming
                      ? const Icon(Icons.stop_circle)
                      : const Icon(Icons.send),
                  color: theme.onSurface.withValues(alpha: 0.5),
                  onPressed: widget.isStreaming
                      ? widget.onStop
                      : (_hasDraft && widget.canSend ? _submit : null),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleDraftChanged() {
    setState(() {});
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        HardwareKeyboard.instance.isShiftPressed) {
      _submit();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _measure() {
    if (!mounted) {
      return;
    }

    final renderBox = _measureKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }

    final bottomSafeArea = MediaQuery.of(context).padding.bottom;
    context.read<ComposerHeightNotifier>().setHeight(
      renderBox.size.height - bottomSafeArea,
    );
  }

  void _submit() {
    if (!_hasDraft || widget.isStreaming || !widget.canSend) {
      return;
    }

    final text = _textController.text.trim();
    if (text.isEmpty) {
      return;
    }

    widget.onSend?.call(text);
    _textController.clear();
  }
}
