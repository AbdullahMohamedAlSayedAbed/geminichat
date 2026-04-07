import 'dart:typed_data';

import 'attachment_option.dart';

class PickedAttachment {
  final AttachmentOption type;
  final String fileName;
  final Uint8List bytes;
  final String mimeType;
  final String? sourcePath;

  const PickedAttachment({
    required this.type,
    required this.fileName,
    required this.bytes,
    required this.mimeType,
    this.sourcePath,
  });
}
