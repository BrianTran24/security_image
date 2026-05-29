import 'package:flutter_test/flutter_test.dart';
import 'package:security_image/security_image.dart';

void main() {
  group('SecureImageClient', () {
    test('returns cached image without re-downloading', () async {
      final store = _MemoryImageCacheStore();
      final downloader = _FakeDownloader(bytes: [0x89, 0x50, 0x4E, 0x47]);
      final transformer = _FakeTransformer();
      final client = SecureImageClient(
        cacheStore: store,
        downloader: downloader,
        transformer: transformer,
      );

      final first = await client.getOrCreate(url: 'https://example.com/a.png');
      final second = await client.getOrCreate(url: 'https://example.com/a.png');

      expect(first.path, second.path);
      expect(downloader.calls, 1);
      expect(transformer.calls, 1);
      expect(store.touchCalls, 1);
    });

    test('deduplicates in-flight requests for the same key', () async {
      final store = _MemoryImageCacheStore();
      final downloader = _DelayedDownloader(bytes: [0xFF, 0xD8, 0xFF]);
      final transformer = _FakeTransformer();
      final client = SecureImageClient(
        cacheStore: store,
        downloader: downloader,
        transformer: transformer,
      );

      final results = await Future.wait([
        client.getOrCreate(url: 'https://example.com/photo.jpg'),
        client.getOrCreate(url: 'https://example.com/photo.jpg'),
      ]);

      expect(results[0].key, results[1].key);
      expect(downloader.calls, 1);
      expect(transformer.calls, 1);
    });
  });

  test('ImageStoreKeyFactory creates deterministic sha256 keys', () {
    final factory = const ImageStoreKeyFactory();

    final first = factory.build(namespace: 'chat', id: 'https://a', version: 'v2');
    final second = factory.build(namespace: 'chat', id: 'https://a', version: 'v2');
    final third = factory.build(namespace: 'chat', id: 'https://a', version: 'v3');

    expect(first, second);
    expect(first, isNot(third));
    expect(first.length, 64);
  });
}

class _FakeDownloader implements ImageBytesDownloader {
  final List<int> bytes;
  int calls = 0;

  _FakeDownloader({required this.bytes});

  @override
  Future<List<int>> download(String url) async {
    calls += 1;
    return bytes;
  }
}

class _DelayedDownloader extends _FakeDownloader {
  _DelayedDownloader({required super.bytes});

  @override
  Future<List<int>> download(String url) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return super.download(url);
  }
}

class _FakeTransformer implements ImageBytesTransformer {
  int calls = 0;

  @override
  Future<ImageBinaryPayload> transform(List<int> inputBytes) async {
    calls += 1;
    return ImageBinaryPayload(bytes: inputBytes, extension: 'bin');
  }
}

class _MemoryImageCacheStore implements ImageCacheStore {
  final Map<String, StoredImage> _items = {};
  int touchCalls = 0;
  bool _initialized = false;

  @override
  Future<void> init() async {
    _initialized = true;
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('Store must be initialized first');
    }
  }

  @override
  Future<void> cleanupExpired() async {
    _ensureInitialized();
    _items.removeWhere((_, value) => value.isExpired);
  }

  @override
  Future<void> clear() async {
    _ensureInitialized();
    _items.clear();
  }

  @override
  Future<bool> exists(String key) async {
    _ensureInitialized();
    return _items.containsKey(key);
  }

  @override
  Future<StoredImage?> get(String key) async {
    _ensureInitialized();
    final item = _items[key];
    if (item == null || item.isExpired) {
      _items.remove(key);
      return null;
    }
    return item;
  }

  @override
  Future<StoredImage> put({
    required String key,
    required ImageBinaryPayload payload,
    Duration? ttl,
    Map<String, dynamic>? extraMetadata,
  }) async {
    _ensureInitialized();
    final now = DateTime.now();
    final item = StoredImage(
      key: key,
      path: '/memory/$key.${payload.extension}',
      extension: payload.extension,
      mimeType: payload.mimeType,
      byteSize: payload.bytes.length,
      createdAt: now,
      lastAccessedAt: now,
      expiredAt: ttl == null ? null : now.add(ttl),
      extraMetadata: extraMetadata,
    );
    _items[key] = item;
    return item;
  }

  @override
  Future<void> remove(String key) async {
    _ensureInitialized();
    _items.remove(key);
  }

  @override
  Future<void> touch(String key) async {
    _ensureInitialized();
    final item = _items[key];
    if (item == null) {
      return;
    }
    touchCalls += 1;
    _items[key] = item.copyWith(lastAccessedAt: DateTime.now());
  }
}
