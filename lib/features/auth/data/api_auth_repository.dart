import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio);

  final Dio _dio;

  @override
  Future<Session> register({
    required String name,
    required String email,
    required String password,
  }) => _session('/register', {
    'name': name,
    'email': email,
    'password': password,
  });

  @override
  Future<Session> login({required String email, required String password}) =>
      _session('/login', {'email': email, 'password': password});

  @override
  Future<void> logout(String token) => _call(
    () => _dio.post<void>(
      '/logout',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    ),
  );

  @override
  Future<User> me() async {
    final response = await _call(() => _dio.get<Map<String, dynamic>>('/me'));
    return User.fromJson(response.data!);
  }

  Future<Session> _session(String path, Map<String, String> body) async {
    final response = await _call(
      () => _dio.post<Map<String, dynamic>>(path, data: body),
    );
    final data = response.data!;
    return Session(
      token: data['token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<Response<T>> _call<T>(Future<Response<T>> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
