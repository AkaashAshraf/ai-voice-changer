import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/generate/text_input_screen.dart';
import '../../presentation/screens/history/history_screen.dart';
import '../../presentation/screens/recording/voice_recording_screen.dart';
import '../../presentation/screens/users/user_list_screen.dart';
import '../../presentation/screens/users/user_profile_screen.dart';
import '../constants/app_constants.dart';

/// Central route table. Every screen is reachable by a plain path built
/// from [RoutePaths], so navigation calls never hard-code a route string.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RoutePaths.userList,
    routes: [
      GoRoute(
        path: RoutePaths.userList,
        builder: (context, state) => const UserListScreen(),
      ),
      GoRoute(
        path: RoutePaths.userProfile,
        builder: (context, state) => UserProfileScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.record,
        builder: (context, state) => VoiceRecordingScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.generate,
        builder: (context, state) => TextInputScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.history,
        builder: (context, state) => HistoryScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
    ],
  );
});
