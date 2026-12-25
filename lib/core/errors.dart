import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;

import '../l10n/gen/strings.dart';

/// كل خطأ يعرفه التطبيق. نصوصها العربية في app_ar.arb وحده.
enum CaveError {
  signedOut,
  rulesOutdated,
  notAllowed,
  offline,
  tooManyRequests,
  quota,
  badCredentials,
  emailInUse,
  weakPassword,
  badEmail,
  accountDisabled,
  googleCancelled,
  googleSetup,
  recentLogin,
  inviteFormat,
  inviteInvalid,
  imageTooBig,
  fileTooBig,
  textTooLong,
  emptyPost,
  emptyStory,
  tooManyImages,
  memberMissing,
  alreadyReported,
  contentGone,
  privatePost,
  notMember,
  groupName,
  onlyAdmin,
  groupCode,
  pinLimit,
  blockedByMe,
  micDenied,
  cameraDenied,
  locationDenied,
  nearbyDenied,
  nearbyFailed,
  callEnded,
  openFailed,
  unknown,
}

/// يحوّل أي استثناء إلى خطأ معروف. الشاشات لا ترى استثناء خامًا أبدًا.
CaveError caveErrorOf(Object e) {
  if (e is CaveError) return e;
  if (e is TimeoutException) return CaveError.offline;
  if (e is FirebaseException) {
    return switch (e.code) {
      'permission-denied' => CaveError.notAllowed,
      'unavailable' ||
      'network-request-failed' ||
      'deadline-exceeded' => CaveError.offline,
      'resource-exhausted' => CaveError.quota,
      'too-many-requests' => CaveError.tooManyRequests,
      'not-found' => CaveError.contentGone,
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'INVALID_LOGIN_CREDENTIALS' => CaveError.badCredentials,
      'email-already-in-use' => CaveError.emailInUse,
      'weak-password' => CaveError.weakPassword,
      'invalid-email' => CaveError.badEmail,
      'user-disabled' => CaveError.accountDisabled,
      'requires-recent-login' => CaveError.recentLogin,
      _ => CaveError.unknown,
    };
  }
  final text = '$e';
  // إضافة Google ترمي PlatformException: 10 = بصمة SHA غير مسجّلة.
  if (text.contains('sign_in_failed')) return CaveError.googleSetup;
  if (text.contains('network_error')) return CaveError.offline;
  if (text.contains('sign_in_canceled')) return CaveError.googleCancelled;
  return CaveError.unknown;
}

String caveErrorText(CaveStrings s, Object e) => switch (caveErrorOf(e)) {
  CaveError.signedOut => s.errSignedOut,
  CaveError.rulesOutdated => s.errRulesOutdated,
  CaveError.notAllowed => s.errNotAllowed,
  CaveError.offline => s.errOffline,
  CaveError.tooManyRequests => s.errTooMany,
  CaveError.quota => s.errQuota,
  CaveError.badCredentials => s.errCredentials,
  CaveError.emailInUse => s.errEmailInUse,
  CaveError.weakPassword => s.errPassword,
  CaveError.badEmail => s.errEmail,
  CaveError.accountDisabled => s.errDisabled,
  CaveError.googleCancelled => s.errGoogleCancelled,
  CaveError.googleSetup => s.errGoogleSetup,
  CaveError.recentLogin => s.errRecentLogin,
  CaveError.inviteFormat => s.errInviteFormat,
  CaveError.inviteInvalid => s.errInviteInvalid,
  CaveError.imageTooBig => s.errImageTooBig,
  CaveError.fileTooBig => s.errFileTooBig,
  CaveError.textTooLong => s.errTextTooLong,
  CaveError.emptyPost => s.errEmptyPost,
  CaveError.emptyStory => s.errEmptyStory,
  CaveError.tooManyImages => s.errTooManyImages,
  CaveError.memberMissing => s.errMemberMissing,
  CaveError.alreadyReported => s.errAlreadyReported,
  CaveError.contentGone => s.errContentGone,
  CaveError.privatePost => s.errPrivatePost,
  CaveError.notMember => s.errNotMember,
  CaveError.groupName => s.errGroupName,
  CaveError.onlyAdmin => s.errOnlyAdmin,
  CaveError.groupCode => s.errGroupCode,
  CaveError.pinLimit => s.errPinLimit,
  CaveError.blockedByMe => s.errBlockedByMe,
  CaveError.micDenied => s.errMic,
  CaveError.cameraDenied => s.errCamera,
  CaveError.locationDenied => s.errLocation,
  CaveError.nearbyDenied => s.errNearbyDenied,
  CaveError.nearbyFailed => s.errNearbyFailed,
  CaveError.callEnded => s.errCallEnded,
  CaveError.openFailed => s.errOpen,
  CaveError.unknown => s.errUnknown,
};
