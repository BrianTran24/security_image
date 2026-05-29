import '../value_objects/image_binary_payload.dart';

abstract class ImageBytesTransformer {
  Future<ImageBinaryPayload> transform(List<int> inputBytes);
}

