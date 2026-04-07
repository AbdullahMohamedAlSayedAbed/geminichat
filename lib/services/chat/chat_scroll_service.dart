import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

class ChatScrollService extends ChangeNotifier {
  ChatScrollService({this.bottomFollowTolerance = 56}) {
    scrollController.addListener(_handleScrollControllerChanged);
  }

  final double bottomFollowTolerance;
  final ScrollController scrollController = ScrollController();

  bool _showScrollToBottom = false;
  bool _shouldFollowActiveStream = true;
  bool _hasPendingAutoScroll = false;

  bool get isNearBottom => !_showScrollToBottom;
  bool get showScrollToBottom => _showScrollToBottom;

  bool prepareForOutgoingContent() {
    final shouldFollow = isNearBottom;
    _shouldFollowActiveStream = shouldFollow;
    _hasPendingAutoScroll = false;
    return shouldFollow;
  }

  void handleUserScroll(
    UserScrollNotification notification, {
    required bool isStreaming,
  }) {
    if (!isStreaming) {
      return;
    }

    if (isNearBottom) {
      _shouldFollowActiveStream = true;
      return;
    }

    if (notification.direction != ScrollDirection.idle) {
      _shouldFollowActiveStream = false;
    }
  }

  void scheduleAutoScrollToBottom() {
    if (_hasPendingAutoScroll || !_shouldFollowActiveStream) {
      return;
    }

    _hasPendingAutoScroll = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hasPendingAutoScroll = false;

      if (!_shouldFollowActiveStream || !scrollController.hasClients) {
        return;
      }

      final maxScrollExtent = scrollController.position.maxScrollExtent;
      if (!maxScrollExtent.isFinite) {
        return;
      }

      scrollController.jumpTo(maxScrollExtent);
      _syncScrollState();
    });
  }

  Future<void> scrollToBottom({
    Duration duration = const Duration(milliseconds: 250),
  }) async {
    if (!scrollController.hasClients) {
      return;
    }

    _shouldFollowActiveStream = true;
    _hasPendingAutoScroll = false;
    if (duration == Duration.zero) {
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      _syncScrollState();
      return;
    }

    await scrollController.animateTo(
      scrollController.position.maxScrollExtent,
      duration: duration,
      curve: Curves.easeOut,
    );
    _syncScrollState();
  }

  void resetFollowingState() {
    _shouldFollowActiveStream = isNearBottom;
    _hasPendingAutoScroll = false;
  }

  void _handleScrollControllerChanged() {
    _syncScrollState();
  }

  void _syncScrollState() {
    final shouldShow = !_calculateIsNearBottom();
    final stateChanged = shouldShow != _showScrollToBottom;
    _showScrollToBottom = shouldShow;

    if (!_showScrollToBottom) {
      _shouldFollowActiveStream = true;
    }

    if (stateChanged) {
      notifyListeners();
    }
  }

  bool _calculateIsNearBottom() {
    if (!scrollController.hasClients) {
      return true;
    }

    final position = scrollController.position;
    final distanceFromBottom = position.maxScrollExtent - position.pixels;
    return distanceFromBottom <= bottomFollowTolerance;
  }

  @override
  void dispose() {
    scrollController.removeListener(_handleScrollControllerChanged);
    scrollController.dispose();
    super.dispose();
  }
}
