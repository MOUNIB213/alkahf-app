import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/errors.dart';
import '../../../core/ui/feedback.dart';
import '../../../l10n/gen/strings.dart';
import 'entrance_screen.dart';

/// يربط باب الكهف بالحساب: الدخول، وGoogle، واستعادة كلمة المرور.
class EntranceFlow extends ConsumerStatefulWidget {
  const EntranceFlow({super.key});

  /// المقدمة مرة واحدة في الجلسة، لا بعد كل خروج.
  static bool introPlayed = false;

  @override
  ConsumerState<EntranceFlow> createState() => _EntranceFlowState();
}

class _EntranceFlowState extends ConsumerState<EntranceFlow> {
  late final _playIntro = !EntranceFlow.introPlayed;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    EntranceFlow.introPlayed = true;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    Object? error;
    try {
      await action();
    } catch (e) {
      error = e;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _forgot() async {
    final s = CaveStrings.of(context);
    final email = await askCave(
      context,
      title: s.forgotTitle,
      body: s.forgotBody,
      hint: s.loginEmail,
      action: s.forgotAction,
      keyboard: TextInputType.emailAddress,
      ltr: true,
      maxLength: 120,
    );
    if (email == null || !mounted) return;
    await attempt(context, () async {
      try {
        await ref.read(backendProvider).resetPassword(email);
      } catch (e) {
        // لا نكشف إن كان البريد مسجّلًا: الجملة واحدة في الحالتين.
        if (caveErrorOf(e) != CaveError.badCredentials) rethrow;
      }
    }, done: s.forgotSent);
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.read(backendProvider);
    return EntranceScreen(
      playIntro: _playIntro,
      busy: _busy,
      error: _error == null
          ? null
          : caveErrorText(CaveStrings.of(context), _error!),
      onSignIn: (email, password) => _run(() => b.signIn(email, password)),
      onGoogle: () => _run(b.signInGoogle),
      onForgot: _forgot,
      onCreateAccount: () => context.push(Routes.join),
    );
  }
}
