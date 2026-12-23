import '../models/user.dart';
import 'api_client.dart';

/// Auth + profile calls: `/auth/*` and `/me`.
class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<({String token, AppUser user})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _client.dio.post(
      '/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    return (
      token: res.data['token'] as String,
      user: AppUser.fromJson(res.data['user'] as Map<String, dynamic>),
    );
  }

  Future<({String token, AppUser user})> login({
    required String email,
    required String password,
  }) async {
    final res = await _client.dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return (
      token: res.data['token'] as String,
      user: AppUser.fromJson(res.data['user'] as Map<String, dynamic>),
    );
  }

  Future<AppUser> me() async {
    final res = await _client.dio.get('/me');
    return AppUser.fromJson(res.data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> updateMe({String? name, String? phone, String? address}) async {
    final res = await _client.dio.put(
      '/me',
      data: {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
      },
    );
    return AppUser.fromJson(res.data['user'] as Map<String, dynamic>);
  }
}
