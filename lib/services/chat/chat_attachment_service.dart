import 'dart:typed_data';

import 'package:cross_cache/cross_cache.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/chat/picked_attachment.dart';
import '../../utils/mime_type_utils.dart';
import '../../models/chat/attachment_option.dart';

class ChatAttachmentService {
  ChatAttachmentService({
    CrossCache? crossCache,
    ImagePicker? imagePicker,
    FilePicker? filePicker,
  }) : _crossCache = crossCache ?? CrossCache(),
       _imagePicker = imagePicker ?? ImagePicker(),
       _filePicker = filePicker;

  final CrossCache _crossCache;
  final ImagePicker _imagePicker;
  final FilePicker? _filePicker;

  CrossCache get crossCache => _crossCache;
  FilePicker get filePicker => _filePicker ?? FilePicker.platform;

  Future<PickedAttachment?> pickImage() async {
    final image = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (image == null) return null;

    final fileName = _resolvedFileName(
      preferredName: image.name,
      fallbackPath: image.path,
      emptyFallback: 'image.jpg',
    );
    final bytes = await image.readAsBytes();

    return PickedAttachment(
      type: AttachmentOption.image,
      fileName: fileName,
      bytes: bytes,
      mimeType: MimeTypeUtils.fromFileName(
        fileName,
        fallback: 'image/jpeg',
      ),
      sourcePath: image.path,
    );
  }

  Future<PickedAttachment?> pickFile() async {
    final result = await filePicker.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.any,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.first;
    final bytes = file.bytes ?? await file.xFile.readAsBytes();
    if (bytes.isEmpty) return null;

    final fileName = _resolvedFileName(
      preferredName: file.name,
      fallbackPath: file.path,
      emptyFallback: 'attachment',
    );

    return PickedAttachment(
      type: AttachmentOption.file,
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
      mimeType: MimeTypeUtils.fromFileName(fileName),
      sourcePath: file.path,
    );
  }

  void dispose() {
    _crossCache.dispose();
  }

  String _resolvedFileName({
    required String? preferredName,
    required String? fallbackPath,
    required String emptyFallback,
  }) {
    final trimmedName = preferredName?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      return trimmedName;
    }

    final trimmedPath = fallbackPath?.trim() ?? '';
    if (trimmedPath.isNotEmpty) {
      final segments = trimmedPath.split(RegExp(r'[\\/]'));
      final fileName = segments.isNotEmpty ? segments.last.trim() : '';
      if (fileName.isNotEmpty) {
        return fileName;
      }
    }

    return emptyFallback;
  }
}
