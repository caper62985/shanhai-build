import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/http.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const shanhaiPanelApiBaseUrl = 'https://panel.724120.xyz/api/v1/';
const _authDataStorageKey = 'shanhai.panel.auth_data';

abstract interface class ShanhaiAuthDataStorage {
  Future<String?> read();
  Future<void> write(String authData);
  Future<void> delete();
}

class FlutterSecureShanhaiAuthDataStorage implements ShanhaiAuthDataStorage {
  FlutterSecureShanhaiAuthDataStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> delete() => _storage.delete(key: _authDataStorageKey);

  @override
  Future<String?> read() => _storage.read(key: _authDataStorageKey);

  @override
  Future<void> write(String authData) =>
      _storage.write(key: _authDataStorageKey, value: authData);
}

class ShanhaiAccountException implements Exception {
  const ShanhaiAccountException(
    this.message, {
    this.authenticationExpired = false,
  });

  final String message;
  final bool authenticationExpired;

  @override
  String toString() => message;
}

class ShanhaiAccount {
  const ShanhaiAccount({
    required this.email,
    required this.planName,
    this.isFreePlan,
    required this.expire,
    required this.upload,
    required this.download,
    required this.total,
    required this.subscribeUrl,
  });

  final String email;
  final String planName;
  final bool? isFreePlan;
  final int expire;
  final int upload;
  final int download;
  final int total;
  final String? subscribeUrl;

  bool get isPaidPlan => isFreePlan == false;

  String get subscriptionLabel {
    if (isFreePlan == true ||
        RegExp(r'免费|free', caseSensitive: false).hasMatch(planName)) {
      return '云际免费版';
    }
    if (RegExp(r'轻量|lite|light', caseSensitive: false).hasMatch(planName)) {
      return '云际轻量版';
    }
    if (RegExp(r'大流量|流量包|traffic|large', caseSensitive: false)
        .hasMatch(planName)) {
      return '云际大流量版';
    }
    if (RegExp(r'标准|standard|premium|paid', caseSensitive: false)
        .hasMatch(planName)) {
      return '云际标准版';
    }
    return '云际标准版';
  }

  SubscriptionInfo get subscriptionInfo => SubscriptionInfo(
    upload: upload,
    download: download,
    total: total,
    expire: expire,
  );
}

Dio _createDirectPanelDio() {
  final dio = Dio();
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
  );
  return dio;
}

class ShanhaiPanelApi {
  ShanhaiPanelApi({
    Dio? dio,
    ProviderContainer? container,
    String baseUrl = shanhaiPanelApiBaseUrl,
  }) : _dio = dio,
       _container = container,
       _baseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';

  final Dio? _dio;
  final ProviderContainer? _container;
  final String _baseUrl;
  static final Dio _fallbackDio = _createDirectPanelDio();
  static const MethodChannel _directChannel =
      MethodChannel('com.follow.clash/service');

  Future<dynamic> _request(
    String method,
    String url, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool authenticationRequired = false,
  }) async {
    final dio = _dio ?? (Platform.isAndroid ? null : _fallbackDio);
    Map<String, dynamic>? response;
    if (dio != null) {
      // Desktop requests also start outside the active proxy. If the direct
      // TLS/socket request fails, retry once through the running local proxy.
      try {
        final directResponse = await dio.request<dynamic>(
          url,
          data: data,
          options: Options(
            method: method,
            headers: headers,
            contentType: data == null ? null : Headers.jsonContentType,
            responseType: ResponseType.json,
            followRedirects: false,
          ),
        );
        return directResponse.data;
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status != null && status < 500) rethrow;
        response = await _retryThroughRunningProxy(
          method,
          url,
          data: data,
          headers: headers,
        );
      } on SocketException {
        response = await _retryThroughRunningProxy(
          method,
          url,
          data: data,
          headers: headers,
        );
      }
    } else {
      try {
        response = await _directChannel.invokeMapMethod<String, dynamic>(
          'directHttp',
          {
            'url': url,
            'method': method,
            'headers': headers ?? <String, String>{},
            if (data != null) 'body': jsonEncode(data),
          },
        );
      } on PlatformException {
        response = await _retryThroughRunningProxy(
          method,
          url,
          data: data,
          headers: headers,
        );
      } on SocketException {
        response = await _retryThroughRunningProxy(
          method,
          url,
          data: data,
          headers: headers,
        );
      }
      final directStatus = (response?['statusCode'] as num?)?.toInt() ?? 0;
      if (response == null || directStatus == 0 || directStatus >= 500) {
        response = await _retryThroughRunningProxy(
          method,
          url,
          data: data,
          headers: headers,
        );
      }
    }
    if (response == null) {
      throw const ShanhaiAccountException('直连和代理请求均没有返回结果。');
    }
    final status = (response['statusCode'] as num?)?.toInt() ?? 0;
    final body = response['body']?.toString() ?? '';
    if (status == 401 || status == 403) {
      if (authenticationRequired) {
        throw const ShanhaiAccountException(
          '登录状态已失效，请重新登录。',
          authenticationExpired: true,
        );
      }
      throw const ShanhaiAccountException('登录失败，请检查邮箱和密码。');
    }
    if (status < 200 || status >= 300) {
      throw ShanhaiAccountException('服务器请求失败（HTTP $status），请稍后重试。');
    }
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const ShanhaiAccountException('服务器返回数据格式无法识别。');
    }
  }

  Future<Map<String, dynamic>?> _retryThroughRunningProxy(
    String method,
    String url, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
  }) async {
    final container = _container;
    if (container == null ||
        !container.read(isStartProvider) ||
        container.read(servicePausedProvider)) {
      throw const ShanhaiAccountException('直连请求失败，当前代理未运行，无法通过代理重试。');
    }
    final dio = Dio();
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()
        ..findProxy = (_) => FlClashHttpOverrides.findProxyFor(container, Uri.https('proxy-fallback.invalid')),
    );
    final response = await dio.request<dynamic>(
      url,
      data: data,
      options: Options(
        method: method,
        headers: headers,
        contentType: data == null ? null : Headers.jsonContentType,
        responseType: ResponseType.json,
        followRedirects: false,
      ),
    );
    return <String, dynamic>{
      'statusCode': response.statusCode ?? 0,
      'body': response.data is String
          ? response.data
          : jsonEncode(response.data),
    };
  }

  Future<String> login(String email, String password) async {
    try {
      final responseData = await _request(
        'POST',
        '${_baseUrl}passport/auth/login',
        data: {'email': email, 'password': password},
      );
      final payload = _unwrap(responseData);
      final authData = payload['auth_data'];
      if (authData is! String || authData.trim().isEmpty) {
        throw const ShanhaiAccountException('登录返回数据不完整，请稍后重试。');
      }
      return authData;
    } on ShanhaiAccountException {
      rethrow;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        throw const ShanhaiAccountException('登录失败，请检查邮箱和密码。');
      }
      final reason = error.message?.trim();
      throw ShanhaiAccountException(
        reason == null || reason.isEmpty
            ? '登录请求失败（${error.type.name}），请检查网络后重试。'
            : '登录请求失败：$reason',
      );
    } on FormatException {
      throw const ShanhaiAccountException('登录返回数据无法识别，请稍后重试。');
    } catch (_) {
      throw const ShanhaiAccountException('登录失败，请稍后重试。');
    }
  }

  Future<ShanhaiAccount> fetchAccount(
    String authData, {
    String emailFallback = '',
  }) async {
    try {
      final headers = {'Authorization': authData};
      final responses = await Future.wait([
        _request(
          'GET',
          '${_baseUrl}user/info',
          headers: headers,
          authenticationRequired: true,
        ),
        _request(
          'GET',
          '${_baseUrl}user/getSubscribe',
          headers: headers,
          authenticationRequired: true,
        ),
      ]);
      final info = _unwrap(responses[0]);
      final subscription = _unwrap(responses[1]);
      final rawPlan = _firstNonNull([
        subscription['plan'],
        info['plan'],
        subscription['plan_id'],
        info['plan_id'],
      ]);
      final planMap = rawPlan is Map
          ? Map<String, dynamic>.from(rawPlan)
          : const <String, dynamic>{};
      final plan = _firstNonNull([
        subscription['plan_name'],
        info['plan_name'],
        subscription['plan'],
        info['plan'],
        subscription['plan_id'],
        info['plan_id'],
      ].where((value) => value != null &&
          (value is! String || value.trim().isNotEmpty)));
      final planName = _planName(plan);
      final freeFlag = _firstNonNull([
        subscription['is_free'], subscription['isFree'],
        info['is_free'], info['isFree'],
        subscription['free'], info['free'],
        planMap['is_free'], planMap['isFree'], planMap['free'],
      ]);
      final planType = _firstNonNull([
        subscription['plan_type'], info['plan_type'],
        subscription['type'], info['type'],
        planMap['plan_type'], planMap['type'], planMap['level'],
      ]);
      final planId = _firstNonNull([
        subscription['plan_id'], info['plan_id'], planMap['id'],
      ]);
      final isFreePlan = _boolean(freeFlag) ??
          _textualFreePlanFlag(planType) ??
          (planId is num && planId == 0 ? true : null) ??
          (RegExp(r'免费|free|trial', caseSensitive: false).hasMatch(planName)
              ? true
              : RegExp(r'轻量|标准|大流量|付费|premium|standard|paid|lite|light|large',
                      caseSensitive: false)
                  .hasMatch(planName)
              ? false
              : null);
      final expire = _integer(
        _firstNonNull([subscription['expired_at'], info['expired_at']]),
      );
      final upload = _integer(subscription['u']);
      final download = _integer(subscription['d']);
      final total = _integer(
        _firstNonNull([
          subscription['transfer_enable'],
          info['transfer_enable'],
        ]),
      );
      final rawUrl = subscription['subscribe_url'];
      final subscribeUrl = rawUrl is String && rawUrl.trim().isNotEmpty
          ? rawUrl.trim()
          : null;
      return ShanhaiAccount(
        email: _string(subscription['email']).isNotEmpty
            ? _string(subscription['email'])
            : _string(info['email']).isNotEmpty
            ? _string(info['email'])
            : emailFallback,
        planName: planName,
        isFreePlan: isFreePlan,
        expire: expire,
        upload: upload,
        download: download,
        total: total,
        subscribeUrl: subscribeUrl,
      );
    } on ShanhaiAccountException {
      rethrow;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        throw const ShanhaiAccountException(
          '登录状态已失效，请重新登录。',
          authenticationExpired: true,
        );
      }
      throw const ShanhaiAccountException('账号或订阅信息读取失败，请检查网络后重试。');
    } on FormatException {
      throw const ShanhaiAccountException('账号或订阅信息格式无法识别。');
    } catch (_) {
      throw const ShanhaiAccountException('账号或订阅信息读取失败，请稍后重试。');
    }
  }

  static Map<String, dynamic> _unwrap(dynamic value) {
    dynamic payload = value;
    for (var i = 0; i < 3; i++) {
      if (payload is Map && payload['data'] is Map) {
        payload = payload['data'];
      } else {
        break;
      }
    }
    if (payload is! Map) {
      throw const FormatException('Expected an object response');
    }
    return Map<String, dynamic>.from(payload);
  }

  static dynamic _firstNonNull(Iterable<dynamic> values) =>
      values.firstWhere((value) => value != null, orElse: () => null);

  static String _planName(dynamic plan) {
    if (plan is Map) {
      for (final key in ['name', 'plan_name', 'title', 'label']) {
        final value = plan[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      final id = plan['id'];
      if (id != null) return '套餐 ID ${_string(id)}';
    }
    if (plan is String && plan.trim().isNotEmpty) return plan.trim();
    if (plan is num) return '套餐 ID ${plan.toInt()}';
    return '未提供套餐名称';
  }

  static bool? _textualFreePlanFlag(dynamic value) {
    if (value is! String) return null;
    final normalized = value.trim().toLowerCase();
    if (RegExp(r'free|免费|trial|试用').hasMatch(normalized)) return true;
    if (RegExp(r'paid|premium|standard|lite|light|large|标准|轻量|大流量|付费')
        .hasMatch(normalized)) return false;
    return null;
  }

  static bool? _boolean(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case '1':
        case 'true':
        case 'yes':
        case 'free':
          return true;
        case '0':
        case 'false':
        case 'no':
        case 'paid':
          return false;
      }
    }
    return null;
  }

  static int _integer(dynamic value) {
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? 0;
    }
    return 0;
  }

  static String _string(dynamic value) => value?.toString() ?? '';
}

class ShanhaiAccountRepository {
  ShanhaiAccountRepository({
    required ShanhaiPanelApi api,
    required ShanhaiAuthDataStorage storage,
  }) : _api = api,
       _storage = storage;

  final ShanhaiPanelApi _api;
  final ShanhaiAuthDataStorage _storage;

  Future<String> loginAndSave(String email, String password) async {
    final authData = await _api.login(email, password);
    if (_authDataIsSubmittedCredential(authData, email, password)) {
      throw const ShanhaiAccountException(
        '面板返回的认证数据可还原为登录凭据；为避免持久化密码，本次未保存。请让面板返回独立访问令牌后重试。',
      );
    }
    await _storage.write(authData);
    return authData;
  }

  Future<String?> readAuthData() => _storage.read();

  Future<void> logout() => _storage.delete();

  Future<void> saveWebAuthData(String authData) =>
      _storage.write(authData);

  Future<ShanhaiAccount> fetchAccount(
    String authData, {
    String emailFallback = '',
  }) => _api.fetchAccount(authData, emailFallback: emailFallback);

  static bool _authDataIsSubmittedCredential(
    String authData,
    String email,
    String password,
  ) {
    final encoded = authData.trim().replaceFirst(
      RegExp(r'^Basic\\s+', caseSensitive: false),
      '',
    );
    try {
      final normalized = base64.normalize(encoded);
      final decoded = utf8.decode(
        base64.decode(normalized),
        allowMalformed: false,
      );
      final separator = decoded.indexOf(':');
      if (separator < 0) return false;
      return decoded.substring(0, separator).toLowerCase() ==
              email.toLowerCase() &&
          decoded.substring(separator + 1) == password;
    } on FormatException {
      return false;
    }
  }
}

final shanhaiAccountRepositoryProvider = Provider<ShanhaiAccountRepository>(
  (ref) => ShanhaiAccountRepository(
    api: ShanhaiPanelApi(container: ref.container),
    storage: FlutterSecureShanhaiAuthDataStorage(),
  ),
);

final shanhaiAccountProvider =
    NotifierProvider<ShanhaiAccountNotifier, ShanhaiAccountState>(
      ShanhaiAccountNotifier.new,
    );

class ShanhaiAccountState {
  const ShanhaiAccountState({
    this.loading = false,
    this.hasStoredAuth = false,
    this.account,
    this.error,
    this.subscriptionImportStatus,
  });

  final bool loading;
  final bool hasStoredAuth;
  final ShanhaiAccount? account;
  final String? error;
  final String? subscriptionImportStatus;
}

class ShanhaiAccountNotifier extends Notifier<ShanhaiAccountState> {
  late ShanhaiAccountRepository _repository;
  var _started = false;

  @override
  ShanhaiAccountState build() {
    _repository = ref.watch(shanhaiAccountRepositoryProvider);
    if (!_started) {
      _started = true;
      Future<void>.microtask(restore);
    }
    return const ShanhaiAccountState(loading: true);
  }

  Future<void> restore() async {
    try {
      final authData = await _repository.readAuthData();
      if (authData == null || authData.trim().isEmpty) {
        state = const ShanhaiAccountState();
        return;
      }
      await _load(authData);
    } catch (_) {
      state = const ShanhaiAccountState(error: '无法读取安全保存的登录状态，请重新登录。');
    }
  }

  Future<void> login(String email, String password) async {
    state = const ShanhaiAccountState(loading: true);
    try {
      final authData = await _repository.loginAndSave(email, password);
      state = const ShanhaiAccountState(loading: true, hasStoredAuth: true);
      await _load(authData, emailFallback: email);
    } on ShanhaiAccountException catch (error) {
      state = ShanhaiAccountState(error: error.message);
    } catch (_) {
      state = const ShanhaiAccountState(error: '登录失败，请稍后重试。');
    }
  }

  Future<void> refresh() async {
    final authData = await _repository.readAuthData();
    if (authData == null || authData.trim().isEmpty) {
      state = const ShanhaiAccountState(error: '没有已保存的登录状态，请重新登录。');
      return;
    }
    state = ShanhaiAccountState(
      loading: true,
      hasStoredAuth: true,
      account: state.account,
    );
    await _load(authData, emailFallback: state.account?.email ?? '');
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const ShanhaiAccountState();
  }

  Future<void> acceptWebAuthData(String authData) async {
    final value = authData.trim();
    if (value.isEmpty || value.length > 8192) {
      state = const ShanhaiAccountState(error: '网页登录凭据无效，请重新登录。');
      return;
    }
    state = const ShanhaiAccountState(loading: true);
    try {
      // Validate the credential with both native panel endpoints before storing it.
      final account = await _repository.fetchAccount(value);
      await _repository.saveWebAuthData(value);
      await _syncSubscription(value, account);
    } on ShanhaiAccountException catch (error) {
      state = ShanhaiAccountState(error: error.message);
    } catch (_) {
      state = const ShanhaiAccountState(error: '网页登录凭据验证失败，请重新登录。');
    }
  }

  Future<void> _syncSubscription(
    String authData,
    ShanhaiAccount account,
  ) async {
    state = ShanhaiAccountState(
      hasStoredAuth: true,
      account: account,
      loading: account.subscribeUrl != null,
    );
    final link = account.subscribeUrl;
    if (link == null) {
      state = ShanhaiAccountState(
        hasStoredAuth: true,
        account: account,
        subscriptionImportStatus: '账户已读取；当前响应没有订阅链接。',
      );
      return;
    }
    if (!_isSecureSubscriptionUrl(link)) {
      state = ShanhaiAccountState(
        hasStoredAuth: true,
        account: account,
        subscriptionImportStatus: '订阅链接不是有效的 HTTPS 地址，未导入。',
      );
      return;
    }
    try {
      await ref.read(profilesActionProvider.notifier).importProfileFromLinkSilently(
        link,
        label: account.subscriptionLabel,
      );
      state = ShanhaiAccountState(
        hasStoredAuth: true,
        account: account,
        subscriptionImportStatus: '订阅已同步。',
      );
    } catch (_) {
      state = ShanhaiAccountState(
        hasStoredAuth: true,
        account: account,
        subscriptionImportStatus: '订阅自动导入失败，请稍后刷新重试。',
      );
    }
  }

  Future<void> _load(String authData, {String emailFallback = ''}) async {
    try {
      final account = await _repository.fetchAccount(
        authData,
        emailFallback: emailFallback,
      );
      state = ShanhaiAccountState(
        hasStoredAuth: true,
        account: account,
        subscriptionImportStatus: account.subscribeUrl == null
            ? '账户已读取；当前响应没有订阅链接。'
            : null,
      );
      await _syncSubscription(authData, account);
    } on ShanhaiAccountException catch (error) {
      if (error.authenticationExpired) {
        await _repository.logout();
        state = ShanhaiAccountState(error: error.message);
      } else {
        state = ShanhaiAccountState(hasStoredAuth: true, error: error.message);
      }
    } catch (_) {
      state = const ShanhaiAccountState(
        hasStoredAuth: true,
        error: '账号或订阅信息读取失败，请稍后重试。',
      );
    }
  }

  bool _isSecureSubscriptionUrl(String link) {
    final uri = Uri.tryParse(link);
    return uri != null &&
        uri.isAbsolute &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty;
  }
}
