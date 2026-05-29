import 'dart:typed_data';

import '../../application/secure_image_client.dart';
import '../../domain/contracts/image_bytes_transformer.dart';
import '../../domain/entities/stored_image.dart';
import '../../domain/value_objects/image_binary_payload.dart';
import '../network/dio_image_bytes_downloader.dart';
import '../storage/file_image_cache_store.dart';

typedef TencentImageDecryptor = Uint8List Function(Uint8List encryptedBytes);

class TencentImageBytesTransformer implements ImageBytesTransformer {
  final TencentImageDecryptor? decryptor;

  const TencentImageBytesTransformer({this.decryptor});

  @override
  Future<ImageBinaryPayload> transform(List<int> inputBytes) async {
    final encryptedBytes = Uint8List.fromList(inputBytes);
    final transformedBytes = decryptor?.call(encryptedBytes) ?? encryptedBytes;

    return ImageBinaryPayload(
      bytes: transformedBytes,
      extension: _guessExtension(transformedBytes),
      mimeType: _guessMimeType(transformedBytes),
    );
  }

  String _guessExtension(Uint8List bytes) {
    if (_isPng(bytes)) return 'png';
    if (_isJpeg(bytes)) return 'jpg';
    if (_isGif(bytes)) return 'gif';
    if (_isWebp(bytes)) return 'webp';
    if (_isBmp(bytes)) return 'bmp';
    return 'jpg';
  }

  String? _guessMimeType(Uint8List bytes) {
    if (_isPng(bytes)) return 'image/png';
    if (_isJpeg(bytes)) return 'image/jpeg';
    if (_isGif(bytes)) return 'image/gif';
    if (_isWebp(bytes)) return 'image/webp';
    if (_isBmp(bytes)) return 'image/bmp';
    return null;
  }

  bool _isPng(Uint8List bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A;

  bool _isJpeg(Uint8List bytes) =>
      bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF;

  bool _isGif(Uint8List bytes) {
    if (bytes.length < 6) return false;
    final header = String.fromCharCodes(bytes.sublist(0, 6));
    return header == 'GIF87a' || header == 'GIF89a';
  }

  bool _isWebp(Uint8List bytes) {
    if (bytes.length < 12) return false;
    final riff = String.fromCharCodes(bytes.sublist(0, 4));
    final webp = String.fromCharCodes(bytes.sublist(8, 12));
    return riff == 'RIFF' && webp == 'WEBP';
  }

  bool _isBmp(Uint8List bytes) =>
      bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D;
}

class TencentSecureImageService {
  final SecureImageClient _client;

  TencentSecureImageService({SecureImageClient? client})
      : _client = client ??
            SecureImageClient(
              cacheStore: FileImageCacheStore(),
              downloader: DioImageBytesDownloader(),
              transformer: const TencentImageBytesTransformer(),
            );

  Future<StoredImage> getOrCreate({
    required String url,
    String? key,
    Duration? ttl,
    String? version,
  }) {
    return _client.getOrCreate(
      url: url,
      key: key,
      ttl: ttl,
      version: version,
      namespace: 'tencent_image',
      extraMetadata: {'sourceUrl': url, 'vendor': 'tencent'},
    );
  }

  Future<void> clear() => _client.clear();

  Future<void> cleanupExpired() => _client.cleanupExpired();

  Future<void> removeByKey(String key) => _client.removeByKey(key);
}

