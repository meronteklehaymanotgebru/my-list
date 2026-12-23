import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Runs a Dio request and turns any failure into an [ApiException].
Future<Response<T>> apiCall<T>(Future<Response<T>> Function() request) async {
  try {
    return await request();
  } on DioException catch (error) {
    throw ApiException.fromDio(error);
  }
}
