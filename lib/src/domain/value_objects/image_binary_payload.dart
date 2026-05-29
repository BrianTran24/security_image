class ImageBinaryPayload {
  final List<int> bytes;
  final String extension;
  final String? mimeType;

  const ImageBinaryPayload({
    required this.bytes,
    required this.extension,
    this.mimeType,
  });
}

