import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../features/auth/auth_models.dart';

class ApiFailure implements Exception {
  const ApiFailure({required this.code, required this.statusCode});

  final String code;
  final int statusCode;

  String get message => switch (code) {
    'AUTHENTICATION_REQUIRED' =>
      'Phiên đăng nhập chưa được đăng ký với InternGo.',
    'FORBIDDEN' => 'Bạn không có quyền thực hiện thao tác hỗ trợ này.',
    'ACCOUNT_LOCKED' =>
      'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.',
    'ACCOUNT_DISABLED' => 'Tài khoản này đã bị vô hiệu hóa.',
    'SERVICE_NOT_CONFIGURED' => 'Ứng dụng chưa được cấu hình kết nối dịch vụ.',
    'DEPENDENCY_UNAVAILABLE' =>
      'Dịch vụ tạm thời không khả dụng. Vui lòng thử lại.',
    'RATE_LIMITED' || 'OTP_REQUEST_LIMITED' || 'OTP_RESEND_TOO_SOON' =>
      'Bạn thao tác quá nhanh. Vui lòng chờ rồi thử lại.',
    'OTP_INVALID_OR_EXPIRED' => 'Mã xác minh không hợp lệ hoặc đã hết hạn.',
    'RESOURCE_CONFLICT' => 'Tài khoản này đã được đăng ký.',
    'RESOURCE_NOT_FOUND' =>
      'Công việc không còn khả dụng hoặc bạn không có quyền xem.',
    'JOB_NOT_ACCEPTING_APPLICATIONS' =>
      'Công việc hiện không nhận hồ sơ ứng tuyển.',
    'APPLICATION_ALREADY_EXISTS' => 'Bạn đã ứng tuyển công việc này.',
    'APPLICATION_CONSENT_REQUIRED' =>
      'Vui lòng xác nhận chia sẻ hồ sơ theo yêu cầu.',
    'EVALUATION_REQUIRED' =>
      'Hãy hoàn tất đánh giá từng buổi phỏng vấn trước khi kết thúc đơn.',
    'INTERVIEW_STATE_INVALID' => 'Lịch phỏng vấn đã qua giờ bắt đầu hoặc trạng thái đã thay đổi. Vui lòng tải lại.',
    'INTERVIEW_TIME_CONFLICT' =>
      'Thời gian này trùng với một lịch phỏng vấn đang hoạt động.',
    'INTERVIEW_RESCHEDULE_LIMIT' =>
      'Đã đạt số lần đề xuất đổi lịch cho vòng phỏng vấn này.',
    'JOB_STATE_INVALID' =>
      'Tin tuyển dụng đang bị ẩn hoặc không cho phép thao tác này.',
    'IDEMPOTENCY_KEY_REUSED' => 'Yêu cầu ứng tuyển đã được gửi với nội dung khác. Hãy tải lại trạng thái đơn.',
    'CHAT_READ_ONLY' => 'Cuộc trò chuyện này hiện ở chế độ chỉ xem.',
    'REPORT_ALREADY_OPEN' => 'Bạn đã gửi báo cáo đang được xử lý cho tin này.',
    'REPORT_STATE_INVALID' => 'Trạng thái báo cáo đã thay đổi. Hãy tải lại.',
    'REPORT_RESOLUTION_REQUIRES_ACTION' =>
      'Cần chọn ít nhất một biện pháp xử lý.',
    'COMPANY_TRANSFER_CONFLICT' =>
      'Quyền quản lý công ty đã thay đổi. Hãy tải lại.',
    'UNSUPPORTED_MEDIA_TYPE' => 'Định dạng tệp không được hỗ trợ.',
    'FILE_TOO_LARGE' => 'Tệp vượt quá dung lượng cho phép.',
    _ => 'Không thể hoàn tất yêu cầu. Vui lòng thử lại.',
  };
}

class ApiListResult {
  const ApiListResult({required this.items, required this.meta});

  final List<Map<String, dynamic>> items;
  final Map<String, dynamic> meta;
}

class ApiClient {
  ApiClient({required String baseUrl, Dio? dio})
    : baseUrl = baseUrl.trim().replaceFirst(RegExp(r'/+$'), ''),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl.trim().replaceFirst(RegExp(r'/+$'), '').isEmpty
                  ? ''
                  : '${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/',
              connectTimeout: const Duration(seconds: 15),
              // Free hosting can take over 50 seconds to wake after inactivity.
              receiveTimeout: const Duration(seconds: 90),
              responseType: ResponseType.json,
            ),
          );

  final String baseUrl;
  final Dio _dio;

  Future<AccountSession> currentAccount(String idToken) async {
    final data = await _getData('v1/me', idToken: idToken);
    return AccountSession.fromJson(data);
  }

  Future<AccountSession> register({
    required String idToken,
    required UserRole role,
    required String fullName,
    String? phone,
  }) async {
    final data = await _postData(
      'v1/auth/register',
      idToken: idToken,
      body: {
        'role': role.apiValue,
        'fullName': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      },
    );
    return AccountSession.fromJson(data);
  }

  Future<void> requestPasswordReset(String email) async {
    await _postData(
      'v1/auth/password-reset/request',
      body: {'email': email.trim()},
    );
  }

  Future<void> completePasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _postData(
      'v1/auth/password-reset/complete',
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
      },
    );
  }

  Future<void> requestEmailVerification({required String idToken}) async {
    await _postData(
      'v1/auth/email-verification/request',
      idToken: idToken,
      body: const {},
    );
  }

  Future<void> verifyEmailOtp({
    required String idToken,
    required String code,
  }) async {
    await _postData(
      'v1/auth/email-verification/verify',
      idToken: idToken,
      body: {'code': code.trim()},
    );
  }

  Future<void> requestSensitiveOtp({required String idToken}) async {
    await _postData(
      'v1/auth/otp/sensitive/request',
      idToken: idToken,
      body: const {},
    );
  }

  Future<void> changePasswordWithOtp({
    required String idToken,
    required String code,
    required String newPassword,
  }) async {
    await _postData(
      'v1/auth/password-change',
      idToken: idToken,
      body: {'code': code.trim(), 'newPassword': newPassword},
    );
  }

  Future<ApiListResult> getList(
    String path, {
    String? idToken,
    Map<String, Object?>? queryParameters,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: _options(idToken),
      );
      final envelope = _envelope(
        response.data,
        statusCode: response.statusCode ?? 200,
      );
      final data = envelope['data'];
      final meta = envelope['meta'];
      if (data is! List || meta is! Map) {
        throw const ApiFailure(code: 'INTERNAL_ERROR', statusCode: 500);
      }
      return ApiListResult(
        items: data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false),
        meta: Map<String, dynamic>.from(meta),
      );
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> getObject(
    String path, {
    String? idToken,
    Map<String, Object?>? queryParameters,
  }) => _getData(path, idToken: idToken, queryParameters: queryParameters);

  Future<Uint8List> getBytes(
    String path, {
    required String idToken,
    Map<String, Object?>? queryParameters,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: _options(idToken, const {
          'Accept': '*/*',
        }).copyWith(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null) {
        throw const ApiFailure(code: 'INTERNAL_ERROR', statusCode: 500);
      }
      return Uint8List.fromList(data);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<List<Map<String, dynamic>>> getItems(
    String path, {
    required String idToken,
    Map<String, Object?>? queryParameters,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: _options(idToken),
      );
      return _items(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<void> putEmpty(
    String path, {
    required String idToken,
    Map<String, Object?>? body,
  }) async {
    _requireConfigured();
    try {
      await _dio.put<dynamic>(path, data: body, options: _options(idToken));
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<void> postEmpty(
    String path, {
    required String idToken,
    Map<String, Object?>? body,
  }) async {
    _requireConfigured();
    try {
      await _dio.post<dynamic>(path, data: body, options: _options(idToken));
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<void> deleteEmpty(
    String path, {
    required String idToken,
    Map<String, Object?>? body,
  }) async {
    _requireConfigured();
    try {
      await _dio.delete<dynamic>(path, data: body, options: _options(idToken));
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> postObject(
    String path, {
    required String idToken,
    required Map<String, Object?> body,
    Map<String, String>? headers,
  }) => _postData(path, idToken: idToken, body: body, headers: headers);

  Future<Map<String, dynamic>> postMultipartObject(
    String path, {
    required String idToken,
    required Map<String, String> fields,
    List<MultipartFile> files = const [],
    String fileField = 'evidenceFiles',
    Map<String, String>? headers,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: _formData(fields, files, fileField),
        options: _options(idToken, headers),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> putMultipartObject(
    String path, {
    required String idToken,
    required Map<String, String> fields,
    List<MultipartFile> files = const [],
    String fileField = 'file',
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: _formData(fields, files, fileField),
        options: _options(idToken),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  FormData _formData(
    Map<String, String> fields,
    List<MultipartFile> files,
    String fileField,
  ) {
    final form = FormData();
    form.fields.addAll(
      fields.entries.map((entry) => MapEntry(entry.key, entry.value)),
    );
    form.files.addAll(files.map((file) => MapEntry(fileField, file)));
    return form;
  }

  Future<Map<String, dynamic>> patchObject(
    String path, {
    required String idToken,
    required Map<String, Object?> body,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.patch<dynamic>(
        path,
        data: body,
        options: _options(idToken),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> putObject(
    String path, {
    required String idToken,
    required Map<String, Object?> body,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: body,
        options: _options(idToken),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<List<Map<String, dynamic>>> putItems(
    String path, {
    required String idToken,
    required Map<String, Object?> body,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: body,
        options: _options(idToken),
      );
      return _items(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> _getData(
    String path, {
    String? idToken,
    Map<String, Object?>? queryParameters,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: _options(idToken),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Future<Map<String, dynamic>> _postData(
    String path, {
    String? idToken,
    required Map<String, Object?> body,
    Map<String, String>? headers,
  }) async {
    _requireConfigured();
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: body,
        options: _options(idToken, headers),
      );
      return _unwrap(response.data, statusCode: response.statusCode ?? 200);
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  Options _options(String? idToken, [Map<String, String>? additionalHeaders]) =>
      Options(
        headers: {
          if (idToken != null) 'Authorization': 'Bearer $idToken',
          ...?additionalHeaders,
        },
      );

  void _requireConfigured() {
    if (baseUrl.isEmpty) {
      throw const ApiFailure(code: 'SERVICE_NOT_CONFIGURED', statusCode: 503);
    }
  }

  Map<String, dynamic> _unwrap(Object? response, {required int statusCode}) {
    final map = _envelope(response, statusCode: statusCode);
    final data = map['data'];
    if (data is! Map) {
      throw const ApiFailure(code: 'INTERNAL_ERROR', statusCode: 500);
    }
    return Map<String, dynamic>.from(data);
  }

  List<Map<String, dynamic>> _items(
    Object? response, {
    required int statusCode,
  }) {
    final envelope = _envelope(response, statusCode: statusCode);
    final data = envelope['data'];
    if (data is! List) {
      throw const ApiFailure(code: 'INTERNAL_ERROR', statusCode: 500);
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Map<String, dynamic> _envelope(Object? response, {required int statusCode}) {
    if (response is! Map) {
      throw const ApiFailure(code: 'INTERNAL_ERROR', statusCode: 500);
    }
    final map = Map<String, dynamic>.from(response);
    if (map['success'] != true) {
      final error = map['error'];
      final code = error is Map && error['code'] is String
          ? error['code'] as String
          : 'INTERNAL_ERROR';
      throw ApiFailure(code: code, statusCode: statusCode);
    }
    return map;
  }

  ApiFailure _failure(DioException error) {
    final response = error.response?.data;
    final payload = response is Map ? response : null;
    final errorData = payload?['error'];
    final code = errorData is Map && errorData['code'] is String
        ? errorData['code'] as String
        : 'DEPENDENCY_UNAVAILABLE';
    return ApiFailure(
      code: code,
      statusCode: error.response?.statusCode ?? 503,
    );
  }
}
