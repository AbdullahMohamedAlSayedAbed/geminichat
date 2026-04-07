abstract final class MimeTypeUtils {
  static String fromFileName(
    String fileName, {
    String fallback = 'application/octet-stream',
  }) {
    final normalized = fileName.toLowerCase();

    if (normalized.endsWith('.png')) return 'image/png';
    if (normalized.endsWith('.jpg') || normalized.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (normalized.endsWith('.webp')) return 'image/webp';
    if (normalized.endsWith('.gif')) return 'image/gif';
    if (normalized.endsWith('.heic')) return 'image/heic';
    if (normalized.endsWith('.pdf')) return 'application/pdf';
    if (normalized.endsWith('.txt')) return 'text/plain';
    if (normalized.endsWith('.md')) return 'text/markdown';
    if (normalized.endsWith('.json')) return 'application/json';
    if (normalized.endsWith('.csv')) return 'text/csv';
    if (normalized.endsWith('.html') || normalized.endsWith('.htm')) {
      return 'text/html';
    }
    if (normalized.endsWith('.xml')) return 'application/xml';

    return fallback;
  }
}
