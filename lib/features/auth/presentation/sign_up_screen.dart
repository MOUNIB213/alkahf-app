import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _hidden = true, _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    // عند النجاح ينقل حارس المسارات إلى الانتظار أو إلى الداخل.
    await attempt(
      context,
      () => ref
          .read(backendProvider)
          .signUp(
            _name.text.trim(),
            _email.text.trim(),
            _password.text,
            inviteCode: _code.text.trim(),
          ),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.signUpTitle,
      body: Form(
        key: _form,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
            children: [
              TextFormField(
                key: const ValueKey('name'),
                controller: _name,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                maxLength: 60,
                decoration: InputDecoration(
                  hintText: s.signUpName,
                  counterText: '',
                  prefixIcon: const Icon(LucideIcons.user, size: 20),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? s.errName : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: s.loginEmail,
                  prefixIcon: const Icon(LucideIcons.mail, size: 20),
                ),
                validator: (v) =>
                    RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim())
                    ? null
                    : s.errEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('password'),
                controller: _password,
                obscureText: _hidden,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: s.loginPassword,
                  prefixIcon: const Icon(LucideIcons.lock, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _hidden ? s.showPassword : s.hidePassword,
                    icon: Icon(
                      _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
                ),
                validator: (v) => (v ?? '').length < 6 ? s.errPassword : null,
              ),
              const SizedBox(height: 22),
              TextFormField(
                key: const ValueKey('code'),
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: s.signUpCode,
                  hintTextDirection: TextDirection.rtl,
                  prefixIcon: const Icon(LucideIcons.ticket, size: 20),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.signUpCodeNote,
                style: CaveType.caption.copyWith(color: t.inkSoft),
              ),
              const SizedBox(height: 24),
              CaveButton(s.signUpAction, busy: _busy, onTap: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
