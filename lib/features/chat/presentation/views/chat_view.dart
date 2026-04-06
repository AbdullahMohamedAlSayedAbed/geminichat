import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/chat_view_model.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/scroll_to_bottom_button.dart';

class ChatView extends StatelessWidget {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    // The view model is provided from above (main.dart usually)
    final viewModel = context.read<ChatViewModel>();
    final textController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Gemini Chat'), elevation: 0),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                // Wrap with NotificationListener to detect user manual scrolls
                NotificationListener<UserScrollNotification>(
                  onNotification: (notification) {
                    viewModel.scrollService.handleUserScroll(notification);
                    return false; // let the notification bubble up if needed
                  },
                  // Use Selector to only rebuild the list when messages change
                  child: Consumer<ChatViewModel>(
                    builder: (context, vm, child) {
                      return ListView.builder(
                        controller: vm.scrollService.scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        itemCount: vm.messages.length,
                        itemBuilder: (context, index) {
                          return ChatBubble(message: vm.messages[index]);
                        },
                      );
                    },
                  ),
                ),

                // Floating Action Button with precise visibility logic
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: Selector<ChatViewModel, bool>(
                    selector: (_, vm) => vm.showScrollButton,
                    builder: (context, showButton, child) {
                      return ScrollToBottomButton(
                        isVisible: showButton,
                        onPressed: () => viewModel.scrollToBottom(),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Input Area - Separated from ChatViewModel rebuilding
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 6.0,
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: textController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24.0),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[200],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 14.0,
                        ),
                      ),
                      onSubmitted: (val) {
                        viewModel.sendMessage(val);
                        textController.clear();
                      },
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: IconButton(
                      icon: Icon(
                        Icons.send,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                      onPressed: () {
                        viewModel.sendMessage(textController.text);
                        textController.clear();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
