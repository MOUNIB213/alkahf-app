import 'models.dart';

/// أين يقف صاحب الجهاز الآن.
enum SessionStage {
  /// لا حساب على هذا الجهاز.
  signedOut,

  /// دخل، ونقرأ وثيقته أو ننشئها إن كانت مفقودة.
  preparing,

  /// دخل لكن تعذّر تجهيز وثيقته؛ السبب في [Session.error] ومعه إعادة محاولة.
  failed,

  /// وثيقته موجودة؛ حالته (معلّق، معتمد، موقوف…) في [Session.user].
  ready,
}

enum SessionNote {
  /// كان الحساب بلا وثيقة، فلم يكن المدير يرى طلبه. أنشأناها الآن.
  requestRecreated,

  /// سُجّل بلا اعتماد لأن رمز الدعوة لم يُقبل.
  inviteRejected,
}

class Session {
  const Session.signedOut()
    : stage = SessionStage.signedOut,
      user = null,
      error = null,
      note = null,
      email = '',
      emailVerified = false;
  const Session.preparing({this.email = ''})
    : stage = SessionStage.preparing,
      user = null,
      error = null,
      note = null,
      emailVerified = false;
  const Session.failed(this.error, {this.email = ''})
    : stage = SessionStage.failed,
      user = null,
      note = null,
      emailVerified = false;
  const Session.ready(
    CaveUser this.user, {
    this.email = '',
    this.emailVerified = true,
    this.note,
  }) : stage = SessionStage.ready,
       error = null;

  final SessionStage stage;
  final CaveUser? user;
  final Object? error;
  final SessionNote? note;
  final String email;
  final bool emailVerified;

  bool get isOpen => user?.isApproved ?? false;
}
