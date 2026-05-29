import '../domain/contracts/image_bytes_downloader.dart';
import '../domain/contracts/image_bytes_transformer.dart';
import '../domain/contracts/image_cache_store.dart';
import '../domain/entities/stored_image.dart';
import '../domain/services/image_store_key_factory.dart';

class SecureImageClient {
  final ImageCacheStore cacheStore;
  final ImageBytesDownloader downloader;
  final ImageBytesTransformer transformer;
  final ImageStoreKeyFactory keyFactory;

  final Map<String, Future<StoredImage>> _inFlightRequests = {};
  Future<void>? _initFuture;

  SecureImageClient({
    required this.cacheStore,
    required this.downloader,
    required this.transformer,
    ImageStoreKeyFactory? keyFactory,
  }) : keyFactory = keyFactory ?? const ImageStoreKeyFactory();

  Future<void> initialize() {
    return _initFuture ??= cacheStore.init();
  }

  Future<StoredImage> getOrCreate({
    required String url,
    String? key,
    String namespace = 'secure_image',
    String? version,
    Duration? ttl,
    Map<String, dynamic>? extraMetadata,
  }) async {
    await initialize();

    final resolvedKey =
        key ?? keyFactory.build(namespace: namespace, id: url, version: version);

    return _inFlightRequests.putIfAbsent(
      resolvedKey,
      () => _resolve(
        key: resolvedKey,
        url: url,
        ttl: ttl,
        extraMetadata: extraMetadata,
      ).whenComplete(() {
        _inFlightRequests.remove(resolvedKey);
      }),
    );
  }

  Future<StoredImage> _resolve({
    required String key,
    required String url,
    Duration? ttl,
    Map<String, dynamic>? extraMetadata,
  }) async {
    final existing = await cacheStore.get(key);
    if (existing != null) {
      await cacheStore.touch(key);
      return existing;
    }

    final bytes = await downloader.download(url);
    final payload = await transformer.transform(bytes);

    return cacheStore.put(
      key: key,
      payload: payload,
      ttl: ttl,
      extraMetadata: extraMetadata,
    );
  }

  Future<void> removeByKey(String key) async {
    await initialize();
    await cacheStore.remove(key);
  }

  Future<void> clear() async {
    await initialize();
    await cacheStore.clear();
  }

  Future<void> cleanupExpired() async {
    await initialize();
    await cacheStore.cleanupExpired();
  }
}

