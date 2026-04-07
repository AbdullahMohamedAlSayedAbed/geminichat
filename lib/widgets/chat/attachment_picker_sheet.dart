import 'package:flutter/material.dart';

import '../../models/chat/attachment_option.dart';

class AttachmentPickerSheet extends StatelessWidget {
  const AttachmentPickerSheet({super.key});

  static Future<AttachmentOption?> show(BuildContext context) {
    return showModalBottomSheet<AttachmentOption>(
      context: context,
      builder: (_) => const AttachmentPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const ValueKey('attachment_option_image'),
            leading: const Icon(Icons.image_outlined),
            title: const Text('Upload image'),
            onTap: () => Navigator.of(context).pop(AttachmentOption.image),
          ),
          ListTile(
            key: const ValueKey('attachment_option_file'),
            leading: const Icon(Icons.attach_file),
            title: const Text('Upload file'),
            onTap: () => Navigator.of(context).pop(AttachmentOption.file),
          ),
        ],
      ),
    );
  }
}
