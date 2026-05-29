import 'package:dio/dio.dart';

import '../../domain/contracts/image_bytes_downloader.dart';

class DioImageBytesDownloader implements ImageBytesDownloader {
  final Dio _dio;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Map<String, Object?> headers;

  DioImageBytesDownloader({
    Dio? dio,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 10),
    Map<String, Object?>? headers,
  })  : _dio = dio ?? Dio(),
        headers = headers ?? const {'Accept': 'application/octet-stream'};

  @override
  Future<List<int>> download(String url) async {
    final response = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: headers,
        sendTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
      ),
    );

    if (response.statusCode != 200 || response.data == null) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Failed to load image: HTTP ${response.statusCode}',
      );
    }

    return response.data!;
  }
}

