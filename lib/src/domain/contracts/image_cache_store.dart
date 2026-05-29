import '../entities/stored_image.dart';
import '../value_objects/image_binary_payload.dart';

abstract class ImageCacheStore {
  Future<void> init();

  Future<bool> exists(String key);

  Future<StoredImage?> get(String key);

  Future<StoredImage> put({
    required String key,
    required ImageBinaryPayload payload,
    Duration? ttl,
    Map<String, dynamic>? extraMetadata,
  });

  Future<void> touch(String key);

  Future<void> remove(String key);

  Future<void> clear();

  Future<void> cleanupExpired();
}

