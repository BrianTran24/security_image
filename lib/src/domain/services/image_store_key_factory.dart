import 'dart:convert';

import 'package:crypto/crypto.dart';

class ImageStoreKeyFactory {
  const ImageStoreKeyFactory();

  String build({
    required String namespace,
    required String id,
    String? version,
  }) {
    final raw = '$namespace:$id:${version ?? 'v1'}';
    return sha256.convert(utf8.encode(raw)).toString();
  }

  static String create({
    required String namespace,
    required String id,
    String? version,
  }) {
    return const ImageStoreKeyFactory().build(
      namespace: namespace,
      id: id,
      version: version,
    );
  }
}

