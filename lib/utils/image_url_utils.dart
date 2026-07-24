class ImageUrlUtils {
  static const String _serverBaseUrl = 'http://200.7.100.146';

  static String resolve(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '$_serverBaseUrl${raw.startsWith('/') ? raw : '/$raw'}';
  }
}
