# security_image

`security_image` is a small Flutter package for downloading, transforming, and caching protected image payloads behind a clean, testable architecture.

## What this package provides

- Pluggable downloader contract
- Pluggable bytes transformer/decryptor contract
- Pluggable cache store contract
- Default file-based cache store
- Default Dio-based downloader
- A ready-to-use `TencentSecureImageService`
- A generic `SecureImageClient` facade for custom vendors

## Architecture

The package is organized into three layers under `lib/src`:

- `domain/`
  - contracts such as `ImageBytesDownloader`, `ImageBytesTransformer`, and `ImageCacheStore`
  - core models such as `StoredImage`
  - deterministic cache-key generation with `ImageStoreKeyFactory`
- `application/`
  - `SecureImageClient`, the orchestration facade used by callers
- `infrastructure/`
  - network, storage, and Tencent-specific implementations

This keeps vendor-specific code isolated while preserving a simple public API.

## Quick start

```dart
import 'package:security_image/security_image.dart';

final service = TencentSecureImageService();

final storedImage = await service.getOrCreate(
  url: 'https://example.com/encrypted-image',
  ttl: const Duration(hours: 1),
);

print(storedImage.path);
```

## Using the generic client

```dart
import 'package:security_image/security_image.dart';

final client = SecureImageClient(
  cacheStore: FileImageCacheStore(),
  downloader: DioImageBytesDownloader(),
  transformer: const TencentImageBytesTransformer(),
);

final image = await client.getOrCreate(
  url: 'https://example.com/image',
  namespace: 'my_vendor',
  ttl: const Duration(minutes: 30),
  extraMetadata: const {'screen': 'chat'},
);
```

## Security note

The default `FileImageCacheStore` persists transformed bytes to temporary storage. That is appropriate for a cache-first workflow, but if you need stronger protection at rest, implement a custom `ImageCacheStore` that stores encrypted bytes and decrypts only in memory.

## Testing

Run the package checks with:

```sh
flutter analyze
flutter test
```
# security_image
