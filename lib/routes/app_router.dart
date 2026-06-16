import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/auth_provider.dart';
import '../modules/auth/login_screen.dart';
import '../modules/auth/otp_screen.dart';
import '../modules/chat/conversation_list_screen.dart';
import '../modules/chat/chat_screen.dart';
import '../modules/chat/message_info_screen.dart';
import '../modules/chat/group_list_screen.dart';
import '../modules/chat/create_group_screen.dart';
import '../modules/chat/conversation_info_screen.dart';
import '../modules/home/home_screen.dart';
import '../modules/settings/settings_screen.dart';
import '../modules/settings/profile_screen.dart';
import '../modules/main_layout.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      if (authState.isLoading) return null;

      final isLoggedIn = authState.valueOrNull != null;
      final isLoggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/otp';

      // If not logged in and not on a login page, go to login
      if (!isLoggedIn && !isLoggingIn) {
        return '/login';
      }

      // If logged in and on a login page, go to home
      if (isLoggedIn && isLoggingIn) {
        return '/';
      }

      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) => MainLayout(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const ConversationListScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/groups',
            builder: (context, state) => const GroupListScreen(),
          ),
          GoRoute(
            path: '/create-group',
            builder: (context, state) => const CreateGroupScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final highlight = state.uri.queryParameters['highlight'];
          return ChatScreen(conversationId: id, highlightMessageId: highlight);
        },
        routes: [
          GoRoute(
            path: 'info',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ConversationInfoScreen(conversationId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/chat/message/:messageId/info',
        builder: (context, state) {
          final messageId = state.pathParameters['messageId']!;
          return MessageInfoScreen(messageId: messageId);
        },
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return OtpScreen(
            email: extra['email'] as String,
            requestId: extra['requestId'] as String,
            devOtp: extra['devOtp'] as String?,
          );
        },
      ),
    ],
  );
});
