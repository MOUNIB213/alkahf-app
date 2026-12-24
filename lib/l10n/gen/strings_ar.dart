// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class CaveStringsAr extends CaveStrings {
  CaveStringsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'الكهف';

  @override
  String get back => 'رجوع';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get loginEmail => 'البريد الإلكتروني';

  @override
  String get loginPassword => 'كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get signIn => 'دخول';

  @override
  String get signInGoogle => 'الدخول بحساب Google';

  @override
  String get noAccount => 'معك دعوة؟';

  @override
  String get createAccount => 'أنشئ حسابك';

  @override
  String get errEmail => 'اكتب بريدًا صحيحًا، مثل name@mail.com';

  @override
  String get errPassword => 'كلمة المرور 6 أحرف على الأقل';

  @override
  String get pendingTitle => 'طلبك عند مدير الكهف';

  @override
  String get pendingBody =>
      'الكهف لأصدقاء يعرف بعضهم بعضًا، لذلك يوافق المدير على كل عضو بنفسه.';

  @override
  String get pendingStepSent => 'وصل طلبك';

  @override
  String get pendingStepEmail => 'تأكيد بريدك';

  @override
  String get pendingStepEmailTodo => 'افتح الرابط الذي أرسلناه إليك';

  @override
  String get pendingStepReview => 'موافقة المدير';

  @override
  String get pendingStepReviewTodo => 'تدخل فور موافقته، بلا خطوة منك';

  @override
  String get resendEmail => 'أعد إرسال الرابط';

  @override
  String get haveInvite => 'معك رمز دعوة؟ ادخل الآن';

  @override
  String get inviteCode => 'رمز الدعوة';

  @override
  String get useInvite => 'ادخل';

  @override
  String get refreshStatus => 'تحديث الحالة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabExplore => 'استكشاف';

  @override
  String get tabStories => 'القصص';

  @override
  String get tabMessages => 'الرسائل';

  @override
  String get tabMe => 'حسابي';

  @override
  String get create => 'إنشاء';

  @override
  String get calls => 'المكالمات';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get composerHint => 'شارك لحظة…';

  @override
  String get addPhoto => 'صورة';

  @override
  String get pinnedByAdmin => 'ثبّته المدير';

  @override
  String get audienceAll => 'الكل';

  @override
  String get audienceClose => 'الأصدقاء المقربون';

  @override
  String get like => 'أعجبني';

  @override
  String get comment => 'تعليق';

  @override
  String get save => 'حفظ';

  @override
  String get share => 'إرسال';

  @override
  String get postMenu => 'خيارات المنشور';

  @override
  String likesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n إعجاب',
      many: '$n إعجابًا',
      few: '$n إعجابات',
      two: 'إعجابان',
      one: 'إعجاب واحد',
      zero: 'لا إعجابات',
    );
    return '$_temp0';
  }

  @override
  String commentsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n تعليق',
      many: '$n تعليقًا',
      few: '$n تعليقات',
      two: 'تعليقان',
      one: 'تعليق واحد',
      zero: 'لا تعليقات',
    );
    return '$_temp0';
  }

  @override
  String get feedEmptyTitle => 'لا منشورات بعد';

  @override
  String get feedEmptyBody => 'كن أول من يشارك لحظة، ويراها كل من في الكهف.';

  @override
  String get feedEmptyAction => 'اكتب أول منشور';

  @override
  String get feedErrorTitle => 'تعذّر جلب المنشورات';

  @override
  String get feedErrorBody =>
      'تحقق من اتصالك بالإنترنت ثم أعد المحاولة. لم يُفقد شيء.';

  @override
  String get storyMine => 'قصتك';

  @override
  String get storyAdd => 'أضف قصة';

  @override
  String get storiesTitle => 'قصص اليوم';

  @override
  String get storiesNew => 'لم تشاهدها';

  @override
  String get storiesSeen => 'شاهدتها';

  @override
  String get storiesNote => 'تنطفئ القصة بعد 24 ساعة، وتبقى في أرشيف صاحبها.';

  @override
  String storyNewOf(String name) {
    return 'قصة جديدة من $name';
  }

  @override
  String storySeenOf(String name) {
    return 'قصة $name';
  }

  @override
  String get messagesTitle => 'الرسائل';

  @override
  String get newMessage => 'محادثة';

  @override
  String get newGroup => 'مجموعة';

  @override
  String get searchChats => 'ابحث في محادثاتك';

  @override
  String get typing => 'يكتب الآن…';

  @override
  String get online => 'متصل الآن';

  @override
  String get voiceShort => 'صوت';

  @override
  String get videoShort => 'فيديو';

  @override
  String get messageHint => 'اكتب رسالة…';

  @override
  String get attach => 'إرفاق';

  @override
  String get recordVoice => 'تسجيل صوتي';

  @override
  String get sendMessage => 'إرسال الرسالة';

  @override
  String get today => 'اليوم';

  @override
  String get messageQueued => 'تُرسل عند عودة الاتصال';

  @override
  String get messageRead => 'قُرئت';

  @override
  String get messageSent => 'أُرسلت';

  @override
  String get playVoice => 'تشغيل الرسالة الصوتية';

  @override
  String callRinging(String name) {
    return 'يرنّ عند $name';
  }

  @override
  String get callConnected => 'المكالمة متصلة';

  @override
  String get callVoice => 'مكالمة صوتية';

  @override
  String get callVideo => 'مكالمة فيديو';

  @override
  String get callMute => 'كتم';

  @override
  String get callSpeaker => 'مكبّر';

  @override
  String get callCamera => 'الكاميرا';

  @override
  String get callFlip => 'قلب';

  @override
  String get callEnd => 'إنهاء المكالمة';

  @override
  String get callNetworkNote =>
      'بعض الشبكات تمنع الاتصال المباشر. إن لم تتصل فجرّب شبكة أخرى.';

  @override
  String get message => 'رسالة';

  @override
  String get profilePosts => 'منشوراته التي تراها';

  @override
  String get profileMore => 'حظر وكتم وإبلاغ';

  @override
  String get adminTitle => 'إدارة الدائرة';

  @override
  String get adminPending => 'طلبات';

  @override
  String get adminMembers => 'أعضاء';

  @override
  String get adminReports => 'بلاغات';

  @override
  String get adminInvites => 'دعوات';

  @override
  String get adminLog => 'السجل';

  @override
  String get adminTabRequests => 'الطلبات';

  @override
  String get adminTabMembers => 'الأعضاء';

  @override
  String get adminTabReports => 'البلاغات';

  @override
  String get adminTabInvites => 'الدعوات';

  @override
  String get adminCountFailed => 'تعذّر جلب هذا العدد';

  @override
  String adminJoined(String when) {
    return 'طلب الانضمام $when';
  }

  @override
  String get adminNoInvite => 'بلا رمز دعوة';

  @override
  String adminWithInvite(String code) {
    return 'برمز $code';
  }

  @override
  String get approve => 'قبول';

  @override
  String get reject => 'رفض';

  @override
  String get adminEmptyTitle => 'لا طلبات معلقة';

  @override
  String get adminEmptyBody => 'حين ينشئ صديق حسابًا بلا دعوة يظهر طلبه هنا.';

  @override
  String get adminEmptyAction => 'أنشئ رمز دعوة';
}
