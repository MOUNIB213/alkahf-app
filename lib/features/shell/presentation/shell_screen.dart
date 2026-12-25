import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/tokens.dart';
import '../../../data/backend.dart';
import '../../../domain/models.dart';
import '../../calls/presentation/call_screen.dart';
import '../../notifications/data/push.dart';
import 'nav_bar.dart';

/// الإطار بعد الباب: التبويبات الخمسة، وحضور «متصل الآن»، والمكالمة الواردة.
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  late final CaveBackend _backend = ref.read(backendProvider);
  late final AppLifecycleListener _life;
  Timer? _presence;
  StreamSubscription<List<CallDoc>>? _calls;
  final _seenCalls = <String>{};

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _touch);
    _presence = Timer.periodic(const Duration(minutes: 3), (_) {
      // التطبيق في الخلفية ليس «متصلًا الآن».
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused) {
        _touch();
      }
    });
    _touch();
    _listenCalls();
    unawaited(ref.read(pushProvider)(_backend));
  }

  @override
  void dispose() {
    _life.dispose();
    _presence?.cancel();
    _calls?.cancel();
    super.dispose();
  }

  void _touch() => _backend.touchPresence().catchError((Object _) {});

  void _listenCalls() {
    _calls = _backend.incomingCalls().listen((calls) {
      for (final call in calls) {
        if (!mounted || !_seenCalls.add(call.id)) continue;
        final me = ref.read(meProvider);
        if (me?.blockedIds.contains(call.callerId) ?? false) continue;
        if (CallScreen.isOpen) {
          // في مكالمة أخرى: يعرف المتصل فورًا بدل أن ينتظر الرنين كله.
          _backend
              .updateCall(call.id, {'status': 'rejected', 'endedAt': nowMs()})
              .catchError((Object _) {});
          continue;
        }
        context.push(
          Routes.call,
          extra: CallRequest(
            otherId: call.callerId,
            name: call.callerName,
            video: call.video,
            incoming: call,
          ),
        );
        // الشاشة تُسجَّل مفتوحة مع بنائها؛ الواردة التالية تأتي في بث لاحق.
        break;
      }
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(myIdProvider);
    return Scaffold(
      backgroundColor: context.cave.canvas,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: widget.shell,
        ),
      ),
      bottomNavigationBar: CaveNavBar(
        index: widget.shell.currentIndex,
        unread: ref.watch(unreadChatsProvider),
        newStories: ref
            .watch(storyGroupsProvider)
            .where((g) => !g.seen && g.authorId != myId)
            .length,
        onChanged: (i) => widget.shell.goBranch(
          i,
          initialLocation: i == widget.shell.currentIndex,
        ),
      ),
    );
  }
}
