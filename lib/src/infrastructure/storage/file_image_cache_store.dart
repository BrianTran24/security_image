import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/contracts/image_cache_store.dart';
import '../../domain/entities/stored_image.dart';
import '../../domain/value_objects/image_binary_payload.dart';

typedef BaseDirectoryProvider = Future<Directory> Function();

class FileImageCacheStore implements ImageCacheStore {
  final BaseDirectoryProvider _baseDirectoryProvider;
  final String rootFolderName;

  Directory? _rootDir;
  Directory? _filesDir;
  Directory? _metaDir;

  FileImageCacheStore({
    BaseDirectoryProvider? baseDirectoryProvider,
    this.rootFolderName = 'security_image_cache',
  }) : _baseDirectoryProvider = baseDirectoryProvider ?? getTemporaryDirectory;

  @override
  Future<void> init() async {
    final baseDir = await _baseDirectoryProvider();

    _rootDir = Directory('${baseDir.path}/$rootFolderName');
    _filesDir = Directory('${_rootDir!.path}/files');
    _metaDir = Directory('${_rootDir!.path}/meta');

    if (!await _rootDir!.exists()) {
      await _rootDir!.create(recursive: true);
    }
    if (!await _filesDir!.exists()) {
      await _filesDir!.create(recursive: true);
    }
    if (!await _metaDir!.exists()) {
      await _metaDir!.create(recursive: true);
    }
  }

  void _ensureInitialized() {
    if (_rootDir == null || _filesDir == null || _metaDir == null) {
      throw StateError('FileImageCacheStore is not initialized');
    }
  }

  File _imageFile(String key, String extension) {
    return File('${_filesDir!.path}/$key.$extension');
  }

  File _metaFile(String key) {
    return File('${_metaDir!.path}/$key.json');
  }

  @override
  Future<bool> exists(String key) async {
    _ensureInitialized();

    final meta = await get(key);
    if (meta == null) {
      return false;
    }

    if (meta.isExpired) {
      await remove(key);
      return false;
    }

    return File(meta.path).exists();
  }

  @override
  Future<StoredImage?> get(String key) async {
    _ensureInitialized();

    final metaFile = _metaFile(key);
    if (!await metaFile.exists()) {
      return null;
    }

    final jsonMap =
        jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>;
    final stored = StoredImage.fromJson(jsonMap);

    final imageFile = File(stored.path);
    if (!await imageFile.exists()) {
      await metaFile.delete();
      return null;
    }

    if (stored.isExpired) {
      await remove(key);
      return null;
    }

    return stored;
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
    final imageFile = _imageFile(key, payload.extension);
    final metaFile = _metaFile(key);

    await imageFile.writeAsBytes(payload.bytes, flush: true);

    final stored = StoredImage(
      key: key,
      path: imageFile.path,
      extension: payload.extension,
      mimeType: payload.mimeType,
      byteSize: payload.bytes.length,
      createdAt: now,
      lastAccessedAt: now,
      expiredAt: ttl == null ? null : now.add(ttl),
      extraMetadata: extraMetadata,
    );

    await metaFile.writeAsString(jsonEncode(stored.toJson()), flush: true);

    return stored;
  }

  @override
  Future<void> touch(String key) async {
    _ensureInitialized();

    final item = await get(key);
    if (item == null) {
      return;
    }

    final updated = item.copyWith(lastAccessedAt: DateTime.now());
    await _metaFile(key).writeAsString(jsonEncode(updated.toJson()), flush: true);
  }

  @override
  Future<void> remove(String key) async {
    _ensureInitialized();

    final metaFile = _metaFile(key);
    if (await metaFile.exists()) {
      try {
        final jsonMap =
            jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>;
        final stored = StoredImage.fromJson(jsonMap);
        final imageFile = File(stored.path);
        if (await imageFile.exists()) {
          await imageFile.delete();
        }
      } catch (_) {
        // Best effort cleanup.
      }
      await metaFile.delete();
    }
  }

  @override
  Future<void> clear() async {
    _ensureInitialized();

    if (await _rootDir!.exists()) {
      await _rootDir!.delete(recursive: true);
    }
    await init();
  }

  @override
  Future<void> cleanupExpired() async {
    _ensureInitialized();

    final files = _metaDir!.listSync().whereType<File>();
    for (final meta in files) {
      try {
        final jsonMap =
            jsonDecode(await meta.readAsString()) as Map<String, dynamic>;
        final stored = StoredImage.fromJson(jsonMap);
        if (stored.isExpired) {
          await remove(stored.key);
        }
      } catch (_) {
        try {
          await meta.delete();
        } catch (_) {
          // Best effort cleanup.
        }
      }
    }
  }
}

