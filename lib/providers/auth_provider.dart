import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/storage_constants.dart';
import '../core/network/dio_client.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../services/realtime_service.dart';
import 'chat_provider.dart';
import 'service_provider.dart';

// Core Providers
final secureStorageProvider = Provider((ref) => const FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
));

// Combined Auth State for Dio
class AuthHeaders {
  final String? token;
  final String? workspaceId;
  AuthHeaders({this.token, this.workspaceId});
}

final authHeadersProvider = StateProvider<AuthHeaders>((ref) => AuthHeaders());

// Track session expiry to show message on login screen
final sessionExpiredProvider = StateProvider<bool>((ref) => false);

// Dio Provider - Rebuilds whenever headers change
final dioClientProvider = Provider((ref) {
  final storage = ref.watch(secureStorageProvider);
  final headers = ref.watch(authHeadersProvider);
  
  return DioClient(
    storage, 
    token: headers.token, 
    workspaceId: headers.workspaceId,
    onSessionExpired: () {
      // Trigger logout if session expired
      ref.read(sessionExpiredProvider.notifier).state = true;
      ref.read(authStateProvider.notifier).logout();
    },
    onTokenRefreshed: (newToken) {
      // Update socket token if it's connected
      ref.read(realtimeServiceProvider).connect(newToken);
    },
  );
});

// Auth Repository - Uses the reactive Dio
final authRepositoryProvider = Provider((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return AuthRepository(dio);
});

final workspaceMembersProvider = FutureProvider<List<User>>((ref) async {
  final repository = ref.watch(authRepositoryProvider);
  return repository.getWorkspaceMembers();
});

final authStateProvider = StateNotifierProvider<AuthNotifier, AsyncValue<User?>>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final realtime = ref.watch(realtimeServiceProvider);
  return AuthNotifier(ref, storage, realtime);
});

class AuthNotifier extends StateNotifier<AsyncValue<User?>> {
  final Ref _ref;
  final FlutterSecureStorage _storage;
  final RealtimeService _realtime;

  AuthNotifier(this._ref, this._storage, this._realtime) : super(const AsyncValue.loading()) {
    _init();
  }

  AuthRepository get _repository => _ref.read(authRepositoryProvider);

  Future<void> _init() async {
    final token = await _storage.read(key: StorageConstants.accessToken);
    final wsId = await _storage.read(key: StorageConstants.workspaceId);
    
    if (token == null) {
      state = const AsyncValue.data(null);
      return;
    }

    // 1. Set initial headers
    _ref.read(authHeadersProvider.notifier).state = AuthHeaders(token: token, workspaceId: wsId);

    try {
      // Wait for Dio to rebuild
      await Future.microtask(() {});
      
      final user = await _repository.getMe();
      
      // 2. Ensure we have a workspace ID selected
      String? activeWsId = wsId;
      if (activeWsId == null && user.workspaces.isNotEmpty) {
        activeWsId = user.workspaces.first.id;
        await _storage.write(key: StorageConstants.workspaceId, value: activeWsId);
      }
      
      // 3. Update headers with final values
      _ref.read(authHeadersProvider.notifier).state = AuthHeaders(token: token, workspaceId: activeWsId);
      
      // 4. Set state and connect
      state = AsyncValue.data(user);
      _realtime.connect(token);
      _registerPushToken();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      await logout();
    }
  }

  Future<void> login(String requestId, String code) async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.verifyOtp(requestId, code);
      final accessToken = data['access_token'];
      final refreshToken = data['refresh_token'];

      // 1. Update headers with token ONLY first (to call /me)
      _ref.read(authHeadersProvider.notifier).state = AuthHeaders(token: accessToken);

      // 2. Write basic tokens to storage
      await _storage.write(key: StorageConstants.accessToken, value: accessToken);
      await _storage.write(key: StorageConstants.refreshToken, value: refreshToken);

      // 3. Wait for Dio to rebuild and fetch full profile (including workspaces)
      await Future.microtask(() {});
      final user = await _repository.getMe();

      // 4. Select workspace
      final wsId = user.workspaces.isNotEmpty ? user.workspaces.first.id : null;
      if (wsId != null) {
        await _storage.write(key: StorageConstants.workspaceId, value: wsId);
      }

      // 5. Final header update with workspace ID
      _ref.read(authHeadersProvider.notifier).state = AuthHeaders(token: accessToken, workspaceId: wsId);

      // 6. Update state and connect
      state = AsyncValue.data(user);
      _realtime.connect(accessToken);
      _registerPushToken();
    } catch (e, st) {
      state = AsyncValue.data(null);
      rethrow;
    }
  }

  Future<void> logout() async {
    if (state.valueOrNull == null && state is! AsyncLoading) return;

    String? pushToken;
    try {
      pushToken = await _ref.read(notificationServiceProvider).getToken();
    } catch (_) {}

    try {
      await _repository.logout();
    } catch (_) {}

    if (pushToken != null && pushToken.isNotEmpty) {
      try {
        await _ref.read(deviceRepositoryProvider).unregisterPushToken(pushToken);
      } catch (_) {}
    }

    _realtime.disconnect();
    
    // Clear headers
    _ref.read(authHeadersProvider.notifier).state = AuthHeaders();

    // Clear storage
    await _storage.delete(key: StorageConstants.accessToken);
    await _storage.delete(key: StorageConstants.refreshToken);
    await _storage.delete(key: StorageConstants.workspaceId);
    
    state = const AsyncValue.data(null);
  }

  void _registerPushToken() {
    final notifications = _ref.read(notificationServiceProvider);
    final devices = _ref.read(deviceRepositoryProvider);
    unawaited(notifications.registerWithBackend(devices.registerPushToken));
  }
}
