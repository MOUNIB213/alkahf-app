import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/motion.dart';
import '../domain/models.dart';
import '../domain/session.dart';
import '../features/admin/presentation/admin_screen.dart';
import '../features/auth/presentation/account_gate.dart';
import '../features/auth/presentation/entrance_flow.dart';
import '../features/auth/presentation/onboarding_screen.dart';
import '../features/auth/presentation/sign_up_screen.dart';
import '../features/calls/presentation/call_log_screen.dart';
import '../features/calls/presentation/call_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/chat/presentation/conversations_screen.dart';
import '../features/chat/presentation/group_screen.dart';
import '../features/chat/presentation/new_chat_screen.dart';
import '../features/explore/presentation/explore_screen.dart';
import '../features/feed/presentation/compose_screen.dart';
import '../features/feed/presentation/feed_screen.dart';
import '../features/feed/presentation/post_screen.dart';
import '../features/feed/presentation/saved_screen.dart';
import '../features/nearby/presentation/nearby_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/friend_screen.dart';
import '../features/profile/presentation/me_screen.dart';
import '../features/settings/presentation/private_list_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/shell_screen.dart';
import '../features/stories/presentation/stories_screen.dart';
import '../features/stories/presentation/story_archive_screen.dart';
import '../features/stories/presentation/story_composer.dart';
import '../features/stories/presentation/story_viewer.dart';
import 'prefs.dart';
import 'providers.dart';

/// مسارات التطبيق. كل ما بعد الباب يحرسه [_guard]: خروج أو إيقاف أو حظر
/// يُغلق كل الشاشات المفتوحة ويعيد إلى الباب.
abstract final class Routes {
  static const welcome = '/welcome', enter = '/enter', join = '/join';
  static const wait = '/wait';
  static const home = '/home', explore = '/explore', stories = '/stories';
  static const chats = '/chats', me = '/me';
  static const compose = '/compose', saved = '/saved';
  static const storyNew = '/story-new', storyArchive = '/story-archive';
  static const editProfile = '/edit-profile', settings = '/settings';
  static const newChat = '/new-chat', newGroup = '/new-group';
  static const calls = '/calls', call = '/call';
  static const notifications = '/notifications', nearby = '/nearby';
  static const admin = '/admin';

  static String post(Post p) => postAt(p.id, restricted: p.isRestricted);
  static String postAt(String id, {bool restricted = false}) =>
      '/post/${restricted ? 'private' : 'all'}/$id';
  static String friend(String id) => '/friend/$id';
  static String chat(String id) => '/chat/$id';
  static String group(String id) => '/group/$id';
  static String story(String authorId) => '/story/$authorId';
  static String privateList(String key) => '/list/$key';

  /// مسار وثيقة في الخادم (كما يحمله الإشعار) إلى شاشة. null = لا شاشة له.
  static String? ofTarget(String target) => switch (target.split('/')) {
    ['posts', final id, ...] => postAt(id),
    ['privatePosts', final id, ...] => postAt(id, restricted: true),
    ['conversations', final id, ...] => chat(id),
    ['stories', _] => stories,
    ['calls', _] => calls,
    _ => null,
  };
}

const _outside = [Routes.welcome, Routes.enter, Routes.join];

String? _guard(Session? session, Settings settings, String at) {
  final outside = _outside.contains(at);
  if (session == null) return at == Routes.wait ? null : Routes.wait;
  if (session.stage == SessionStage.signedOut) {
    if (!settings.introSeen) {
      return at == Routes.welcome ? null : Routes.welcome;
    }
    return outside && at != Routes.welcome ? null : Routes.enter;
  }
  if (!session.isOpen) return at == Routes.wait ? null : Routes.wait;
  return outside || at == Routes.wait || at == '/' ? Routes.home : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref
    ..listen(
      sessionProvider.select((s) => (s.value?.stage, s.value?.isOpen)),
      (_, _) => changes.value++,
    )
    ..listen(settingsProvider.select((s) => s.introSeen), (_, _) {
      changes.value++;
    })
    ..onDispose(changes.dispose);

  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => _page(context, state, build(state)),
  );
  StatefulShellBranch tab(String path, Widget child) => StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        pageBuilder: (_, state) =>
            NoTransitionPage(key: state.pageKey, child: child),
      ),
    ],
  );

  final router = GoRouter(
    initialLocation: Routes.wait,
    refreshListenable: changes,
    redirect: (_, state) => _guard(
      ref.read(sessionProvider).value,
      ref.read(settingsProvider),
      state.matchedLocation,
    ),
    routes: [
      page(Routes.welcome, (_) => const OnboardingScreen()),
      page(Routes.enter, (_) => const EntranceFlow()),
      page(Routes.join, (_) => const SignUpScreen()),
      page(Routes.wait, (_) => const AccountGate()),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, shell) =>
            _page(context, state, ShellScreen(shell: shell)),
        branches: [
          tab(Routes.home, const FeedScreen()),
          tab(Routes.explore, const ExploreScreen()),
          tab(Routes.stories, const StoriesScreen()),
          tab(Routes.chats, const ConversationsScreen()),
          tab(Routes.me, const MeScreen()),
        ],
      ),
      page(
        '/post/:scope/:id',
        (s) => PostScreen(
          postKey: (
            id: s.pathParameters['id']!,
            restricted: s.pathParameters['scope'] == 'private',
          ),
        ),
      ),
      page(
        Routes.compose,
        (s) => ComposeScreen(
          editing: s.extra is Post ? s.extra! as Post : null,
          pickImages: s.uri.queryParameters['images'] == '1',
        ),
      ),
      page(Routes.saved, (_) => const SavedScreen()),
      page(
        '/story/:author',
        (s) => StoryViewer(author: s.pathParameters['author']!),
      ),
      page(Routes.storyNew, (_) => const StoryComposer()),
      page(Routes.storyArchive, (_) => const StoryArchiveScreen()),
      page('/friend/:id', (s) => FriendScreen(id: s.pathParameters['id']!)),
      page(Routes.editProfile, (_) => const EditProfileScreen()),
      page(Routes.settings, (_) => const SettingsScreen()),
      page(
        '/list/:key',
        (s) => PrivateListScreen(list: s.pathParameters['key']!),
      ),
      page(Routes.newChat, (_) => const NewChatScreen()),
      page(Routes.newGroup, (_) => const NewGroupScreen()),
      page('/chat/:id', (s) => ChatScreen(id: s.pathParameters['id']!)),
      page('/group/:id', (s) => GroupScreen(id: s.pathParameters['id']!)),
      page(Routes.calls, (_) => const CallLogScreen()),
      page(Routes.call, (s) => CallScreen(request: s.extra! as CallRequest)),
      page(Routes.notifications, (_) => const NotificationsScreen()),
      page(Routes.nearby, (_) => const NearbyScreen()),
      page(Routes.admin, (_) => const AdminScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// الشاشة الجديدة تدخل من جهة القراءة (اليسار)، وتخرج من حيث أتت.
Page<void> _page(BuildContext context, GoRouterState state, Widget child) {
  final off = CaveMotion.off(context);
  return CustomTransitionPage(
    key: state.pageKey,
    transitionDuration: off ? Duration.zero : CaveMotion.move,
    reverseTransitionDuration: off ? Duration.zero : CaveMotion.press,
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurveTween(curve: CaveMotion.curve).animate(a),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(-.08, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: CaveMotion.curve)).animate(a),
        child: child,
      ),
    ),
    child: child,
  );
}
