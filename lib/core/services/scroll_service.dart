import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class ScrollService extends ChangeNotifier {
  final ScrollController scrollController = ScrollController();
  
  final double _bottomThreshold = 100.0;
  
  bool _isAtBottom = true;
  bool get isAtBottom => _isAtBottom;
  
  bool _isUserScrollingUp = false;
  bool get isUserScrollingUp => _isUserScrollingUp;

  ScrollService() {
    scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (!scrollController.hasClients) return;
    
    final position = scrollController.position;
    final maxScroll = position.maxScrollExtent;
    final currentScroll = position.pixels;
    
    final wasAtBottom = _isAtBottom;
    // Check if we are near the bottom
    _isAtBottom = maxScroll - currentScroll <= _bottomThreshold;
    
    // If we reach the bottom, we automatically clear the "scrolling up" flag
    if (_isAtBottom && _isUserScrollingUp) {
      _isUserScrollingUp = false;
      notifyListeners();
    } else if (_isAtBottom != wasAtBottom) {
      notifyListeners();
    }
  }

  /// Called by NotificationListener in the UI when the user manually interacts
  void handleUserScroll(UserScrollNotification notification) {
    if (notification.direction == ScrollDirection.forward) {
      // User is scrolling UP (towards minScrollExtent / older messages)
      if (!_isUserScrollingUp) {
        _isUserScrollingUp = true;
        notifyListeners();
      }
    } else if (notification.direction == ScrollDirection.reverse) {
      // User is scrolling DOWN (towards maxScrollExtent / newer messages)
      // We don't automatically reset it here, let _scrollListener handle it when they reach the bottom
    }
  }

  /// Attempts to scroll to the very bottom
  Future<void> scrollToBottom({Duration duration = const Duration(milliseconds: 300)}) async {
    if (!scrollController.hasClients) return;
    
    // Force the flag reset when doing programmatic scroll down
    _isUserScrollingUp = false;
    _isAtBottom = true;
    notifyListeners();

    await scrollController.animateTo(
      scrollController.position.maxScrollExtent,
      duration: duration,
      curve: Curves.easeOutQuad,
    );
  }

  /// Invoked when a new message arrives or streaming updates.
  /// Applies the business rules requested.
  void autoScrollIfRequired({bool isStreaming = false, bool isNewMessage = false}) {
    if (!scrollController.hasClients) return;

    if (isNewMessage) {
      // Rule 1: When a new message arrives -> auto-scroll ONLY if user is already at the bottom.
      // Rule 4: If user sends a message while scrolled up -> DO NOT force scroll to bottom.
      if (_isAtBottom) {
        _performAutoScroll();
      }
    } else if (isStreaming) {
      // Rule 2: While streaming -> keep auto-scrolling ONLY if user has NOT scrolled up.
      // Rule 3: If user scrolls up -> STOP auto scrolling immediately.
      // Rule 5: If user scrolls back down to bottom -> RESUME auto-scrolling. (Handled by _scrollListener resetting _isUserScrollingUp)
      if (!_isUserScrollingUp && _isAtBottom) {
        _performAutoScroll();
      }
    }
  }

  void _performAutoScroll() {
    // Wait for the UI layout to update before scrolling to the new max extent
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 100),
        curve: Curves.linear,
      );
    });
  }

  @override
  void dispose() {
    scrollController.removeListener(_scrollListener);
    scrollController.dispose();
    super.dispose();
  }
}
