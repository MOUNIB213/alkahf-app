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
  String get typing => 'جارٍ الكتابة…';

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
  String get profilePosts => 'منشورات تراها';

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

  @override
  String get cancel => 'إلغاء';

  @override
  String get done => 'تم';

  @override
  String get close => 'إغلاق';

  @override
  String get saved => 'حُفظ';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get copy => 'نسخ';

  @override
  String get copied => 'نُسخ';

  @override
  String get more => 'المزيد';

  @override
  String get search => 'بحث';

  @override
  String get send => 'إرسال';

  @override
  String get errorTitle => 'تعذّر الجلب';

  @override
  String get errSignedOut => 'سجّل الدخول أولًا';

  @override
  String get errRulesOutdated =>
      'رفض الخادم تجهيز حسابك، والأرجح أن قواعد الحماية المنشورة أقدم من هذه النسخة. أخبر المدير ثم أعد المحاولة.';

  @override
  String get errNotAllowed => 'هذا الإجراء غير مسموح لحسابك الآن';

  @override
  String get errOffline => 'لا اتصال بالإنترنت. تحقق منه ثم أعد المحاولة.';

  @override
  String get errTooMany => 'محاولات كثيرة. انتظر دقائق ثم أعد المحاولة.';

  @override
  String get errQuota =>
      'بلغ التطبيق حدّه المجاني لهذا اليوم. يعود غدًا، ولم يُفقد شيء.';

  @override
  String get errCredentials => 'البريد أو كلمة المرور غير صحيحة';

  @override
  String get errEmailInUse =>
      'لهذا البريد حساب. ادخل به، أو استعد كلمة المرور.';

  @override
  String get errDisabled => 'هذا الحساب موقوف';

  @override
  String get errGoogleCancelled => 'أُلغي الدخول بحساب Google';

  @override
  String get errGoogleSetup =>
      'الدخول بحساب Google غير مهيأ لهذه النسخة. ادخل بالبريد وكلمة المرور.';

  @override
  String get errRecentLogin => 'سجّل الخروج ثم ادخل من جديد، وأعد المحاولة';

  @override
  String get errInviteFormat =>
      'رمز الدعوة أحرف إنجليزية وأرقام، من 6 خانات فأكثر';

  @override
  String get errInviteInvalid =>
      'رمز الدعوة مستعمل أو منتهٍ أو ملغى. اطلب رمزًا جديدًا.';

  @override
  String get errImageTooBig => 'الصورة كبيرة حتى بعد ضغطها. اختر صورة أصغر.';

  @override
  String get errFileTooBig =>
      'الملف أكبر من 500 كيلوبايت، وهو أقصى ما يُرسل هنا';

  @override
  String get errTextTooLong => 'النص أطول من المسموح';

  @override
  String get errEmptyPost => 'اكتب شيئًا أو أضف صورة';

  @override
  String get errEmptyStory => 'اكتب نصًا أو اختر صورة';

  @override
  String get errTooManyImages => 'ست صور كحد أقصى';

  @override
  String get errMemberMissing => 'لم يعد هذا العضو موجودًا';

  @override
  String get errAlreadyReported => 'أبلغت عن هذا من قبل';

  @override
  String get errContentGone => 'لم يعد هذا المحتوى موجودًا';

  @override
  String get errPrivatePost => 'منشور خاص، لا يُرسل إلى غير جمهوره';

  @override
  String get errNotMember => 'لست عضوًا في هذه المحادثة';

  @override
  String get errGroupName => 'اسم المجموعة من حرف إلى 80 حرفًا';

  @override
  String get errOnlyAdmin => 'أنت المشرف الوحيد. عيّن مشرفًا آخر قبل المغادرة.';

  @override
  String get errGroupCode => 'رمز المجموعة غير صالح أو أُلغي أو انتهى';

  @override
  String get errPinLimit => 'خمس رسائل مثبتة كحد أقصى';

  @override
  String get errBlockedByMe => 'حظرت هذا العضو. ألغِ الحظر لتراسله.';

  @override
  String get errMic => 'اسمح للتطبيق بالميكروفون من إعدادات الهاتف';

  @override
  String get errCamera =>
      'اسمح للتطبيق بالكاميرا والميكروفون من إعدادات الهاتف';

  @override
  String get errLocation => 'اسمح للتطبيق بالموقع، وشغّل خدمة الموقع';

  @override
  String get errNearbyDenied =>
      'يحتاج الاتصال القريب إذن البلوتوث والأجهزة القريبة';

  @override
  String get errNearbyFailed =>
      'لم يبدأ الاتصال القريب. شغّل البلوتوث والواي فاي والموقع.';

  @override
  String get errCallEnded => 'انتهت المكالمة';

  @override
  String get errOpen => 'لا تطبيق على هاتفك يفتح هذا';

  @override
  String get errUnknown => 'حدث خطأ غير متوقع. أعد المحاولة.';

  @override
  String get errName => 'اكتب اسمك كما يعرفك أصدقاؤك';

  @override
  String get introTitle1 => 'كهف لأصدقائك';

  @override
  String get introBody1 =>
      'منشورات وقصص ورسائل ومكالمات بين أشخاص يعرف بعضهم بعضًا.';

  @override
  String get introTitle2 => 'الباب بدعوة';

  @override
  String get introBody2 =>
      'لا يدخل أحد إلا برمز دعوة أو بموافقة المدير، ولا يرى ما في الداخل أحد من الخارج.';

  @override
  String get introTitle3 => 'رسائلك لأصحابها';

  @override
  String get introBody3 =>
      'لا يقرأ المحادثة إلا طرفاها، ولا يستثنى المدير. والمكالمة بين هاتفين مباشرة.';

  @override
  String get introNext => 'التالي';

  @override
  String get introStart => 'ابدأ';

  @override
  String get introSkip => 'تخطَّ';

  @override
  String get signUpTitle => 'حساب جديد';

  @override
  String get signUpName => 'اسمك';

  @override
  String get signUpCode => 'رمز الدعوة (اختياري)';

  @override
  String get signUpCodeNote =>
      'برمز صالح تدخل فورًا. بلا رمز ينتظر طلبك موافقة المدير.';

  @override
  String get signUpAction => 'أنشئ الحساب';

  @override
  String get forgotTitle => 'استعادة كلمة المرور';

  @override
  String get forgotBody => 'نرسل رابطًا إلى بريدك تختار منه كلمة جديدة.';

  @override
  String get forgotAction => 'أرسل الرابط';

  @override
  String get forgotSent => 'إن كان لهذا البريد حساب فسيصله الرابط';

  @override
  String get preparingTitle => 'نجهّز مكانك';

  @override
  String get preparingBody => 'نقرأ حسابك من الخادم.';

  @override
  String get failedTitle => 'لم يكتمل تجهيز حسابك';

  @override
  String get pendingRecreated =>
      'كان طلبك غير مكتمل فلم يصل إلى المدير. أرسلناه الآن من جديد.';

  @override
  String get pendingInviteRejected =>
      'لم يُقبل رمز الدعوة، فسجّلنا طلبك بانتظار المدير. يمكنك إدخال رمز آخر هنا.';

  @override
  String get pendingStill => 'ما زال طلبك بانتظار المدير';

  @override
  String resendIn(int n) {
    return 'أعد الإرسال بعد $n ث';
  }

  @override
  String resendDone(String email) {
    return 'أُرسل الرابط إلى $email';
  }

  @override
  String get rejectedTitle => 'لم يُقبل طلبك';

  @override
  String get rejectedBody =>
      'لم يوافق المدير على هذا الحساب. إن ظننت أنه خطأ فراسلنا.';

  @override
  String get suspendedTitle => 'حسابك موقوف مؤقتًا';

  @override
  String get suspendedBody =>
      'أوقف المدير حسابك. لا يصلك شيء من الكهف حتى يعيده.';

  @override
  String get bannedTitle => 'حسابك محظور';

  @override
  String get bannedBody => 'لم يعد لهذا الحساب مكان في الكهف.';

  @override
  String get contactSupport => 'راسل الدعم';

  @override
  String get composeTitle => 'منشور جديد';

  @override
  String get composeEdit => 'تعديل المنشور';

  @override
  String get composeHint => 'ماذا تشارك مع أصدقائك؟';

  @override
  String get composePublish => 'انشر';

  @override
  String get composeSaved => 'نُشر';

  @override
  String get composeQueued => 'حُفظ على هاتفك، ويُنشر عند عودة الاتصال';

  @override
  String composeImages(int n) {
    return 'الصور ($n من 6)';
  }

  @override
  String get composeAdd => 'أضف صورًا';

  @override
  String composeRemoveImage(int n) {
    return 'احذف الصورة $n';
  }

  @override
  String get composeAudience => 'من يراه؟';

  @override
  String get composeMention => 'أشر إلى أصدقاء';

  @override
  String get composeDiscardTitle => 'تترك ما كتبته؟';

  @override
  String get composeDiscardBody => 'لن يُحفظ هذا المنشور.';

  @override
  String get composeDiscard => 'اتركه';

  @override
  String get audienceCustom => 'أشخاص تختارهم';

  @override
  String get audienceMe => 'أنا فقط';

  @override
  String get audienceAllNote => 'كل من في الكهف';

  @override
  String audienceCloseNote(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n شخص في قائمتك',
      many: '$n شخصًا في قائمتك',
      few: '$n أشخاص في قائمتك',
      two: 'شخصان في قائمتك',
      one: 'شخص واحد في قائمتك',
      zero: 'قائمتك فارغة، أضف إليها من الإعدادات',
    );
    return '$_temp0';
  }

  @override
  String get audienceMeNote => 'لا يراه غيرك، ولا المدير';

  @override
  String get postTitle => 'المنشور';

  @override
  String get postEdited => 'معدّل';

  @override
  String get postGoneTitle => 'لم يعد المنشور موجودًا';

  @override
  String get postGoneBody => 'حذفه صاحبه، أو لم تعد من جمهوره.';

  @override
  String get postDeleteTitle => 'حذف المنشور؟';

  @override
  String get postDeleteBody => 'تُحذف معه صوره وتعليقاته، ولا يمكن استرجاعها.';

  @override
  String get postPin => 'ثبّته أعلى الرئيسية';

  @override
  String get postUnpin => 'ألغِ التثبيت';

  @override
  String get postShare => 'إرسال إلى محادثة';

  @override
  String get postShared => 'أُرسل المنشور';

  @override
  String get postVideo => 'فيديو من نسخة سابقة. احفظه لتشاهده.';

  @override
  String get showMore => 'اعرض النص كاملًا';

  @override
  String imageOf(int n, int total) {
    return 'صورة $n من $total';
  }

  @override
  String get imageFailed => 'تعذّر تحميل الصورة';

  @override
  String get report => 'إبلاغ';

  @override
  String get commentsTitle => 'التعليقات';

  @override
  String get commentsEmptyTitle => 'لا تعليقات بعد';

  @override
  String get commentsEmptyBody => 'اكتب أول تعليق على هذا المنشور.';

  @override
  String get commentHint => 'اكتب تعليقًا…';

  @override
  String get commentReply => 'رد';

  @override
  String commentReplyTo(String name) {
    return 'رد على $name';
  }

  @override
  String get commentDeleteTitle => 'حذف التعليق؟';

  @override
  String get savedTitle => 'المحفوظات';

  @override
  String get savedEmptyTitle => 'لا محفوظات';

  @override
  String get savedEmptyBody => 'اضغط «حفظ» تحت أي منشور فتجده هنا.';

  @override
  String get loadMore => 'اعرض منشورات أقدم';

  @override
  String get reactHeart => 'أحببته';

  @override
  String get reactLike => 'موافق';

  @override
  String get reactLaugh => 'أضحكني';

  @override
  String get reactWow => 'أدهشني';

  @override
  String get reactSad => 'أحزنني';

  @override
  String get reactFire => 'رائع';

  @override
  String get reactPick => 'اختر تفاعلًا';

  @override
  String reportTitle(String what) {
    return 'الإبلاغ عن $what';
  }

  @override
  String get reportPost => 'منشور';

  @override
  String get reportComment => 'تعليق';

  @override
  String get reportStory => 'قصة';

  @override
  String get reportMessage => 'رسالة';

  @override
  String get reportUser => 'عضو';

  @override
  String get reasonAbuse => 'إساءة أو تنمّر';

  @override
  String get reasonPrivacy => 'انتهاك خصوصية';

  @override
  String get reasonInappropriate => 'محتوى غير لائق';

  @override
  String get reasonSpam => 'إزعاج متكرر';

  @override
  String get reasonOther => 'سبب آخر';

  @override
  String get reportNote => 'توضيح (اختياري)';

  @override
  String get reportPrivacy =>
      'يصل إلى المدير اسمك وجزء من النص. لا يعرف الطرف الآخر من أبلغ.';

  @override
  String get reportSend => 'أرسل البلاغ';

  @override
  String get reportDone => 'وصل بلاغك إلى المدير';

  @override
  String get storyCompose => 'قصة جديدة';

  @override
  String get storyHint => 'اكتب قصتك…';

  @override
  String get storyPhoto => 'صورة';

  @override
  String get storyCamera => 'الكاميرا';

  @override
  String get storyRemovePhoto => 'احذف الصورة';

  @override
  String get storyPublish => 'انشر القصة';

  @override
  String get storyPublished => 'نُشرت قصتك، وتنطفئ بعد 24 ساعة';

  @override
  String storyBackground(int n) {
    return 'خلفية $n';
  }

  @override
  String get storyAudience =>
      'يراها كل من في الكهف، ما عدا من أخفيت عنهم قصصك ومن حظرتهم.';

  @override
  String get storiesEmptyTitle => 'الجدار مظلم اليوم';

  @override
  String get storiesEmptyBody => 'لا قصص بعد. أشعل أول ضوء.';

  @override
  String storyReplyHint(String name) {
    return 'رد على $name…';
  }

  @override
  String get storyReplied => 'وصل ردك إلى محادثتكما';

  @override
  String storyViews(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'شاهدها $n شخص',
      many: 'شاهدها $n شخصًا',
      few: 'شاهدها $n أشخاص',
      two: 'شاهدها شخصان',
      one: 'شاهدها شخص واحد',
      zero: 'لم يشاهدها أحد بعد',
    );
    return '$_temp0';
  }

  @override
  String get storyDeleteTitle => 'حذف القصة؟';

  @override
  String get storyDeleteBody => 'تختفي عند الجميع الآن.';

  @override
  String get storyMute => 'كتم القصص';

  @override
  String storyMuted(String name) {
    return 'كُتمت قصص $name';
  }

  @override
  String get storyNext => 'القصة التالية';

  @override
  String get storyPrevious => 'القصة السابقة';

  @override
  String get storyArchive => 'أرشيف قصصي';

  @override
  String get storyArchiveEmptyTitle => 'الأرشيف فارغ';

  @override
  String get storyArchiveEmptyBody =>
      'تنتقل قصصك إلى هنا بعد أن تنطفئ، ولا يراها غيرك.';

  @override
  String get exploreTitle => 'استكشاف';

  @override
  String get exploreHint => 'ابحث عن عضو أو منشور';

  @override
  String get exploreMembers => 'الأعضاء';

  @override
  String get exploreOnline => 'هنا الآن';

  @override
  String get explorePosts => 'المنشورات';

  @override
  String get exploreEmptyTitle => 'لا نتائج';

  @override
  String exploreEmptyBody(String q, int n) {
    return 'لا عضو ولا منشور يطابق «$q». يشمل البحث آخر $n منشورًا.';
  }

  @override
  String get exploreAloneTitle => 'أنت أول من دخل';

  @override
  String get exploreAloneBody => 'حين يدخل أصدقاؤك الكهف تجدهم هنا.';

  @override
  String seenAt(String when) {
    return 'آخر ظهور $when';
  }

  @override
  String get seenHidden => 'آخر ظهور مخفي';

  @override
  String get timeNow => 'الآن';

  @override
  String timeMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'قبل $n دقيقة',
      many: 'قبل $n دقيقة',
      few: 'قبل $n دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String timeHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'قبل $n ساعة',
      many: 'قبل $n ساعة',
      few: 'قبل $n ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
    );
    return '$_temp0';
  }

  @override
  String timeDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'قبل $n يوم',
      many: 'قبل $n يومًا',
      few: 'قبل $n أيام',
      two: 'قبل يومين',
    );
    return '$_temp0';
  }

  @override
  String get yesterday => 'أمس';

  @override
  String yesterdayAt(String time) {
    return 'أمس $time';
  }

  @override
  String get memberFallback => 'عضو';

  @override
  String get meTitle => 'حسابي';

  @override
  String get meEdit => 'تعديل الملف';

  @override
  String get meSettings => 'الإعدادات';

  @override
  String get meSaved => 'المحفوظات';

  @override
  String get meAdmin => 'إدارة الدائرة';

  @override
  String get meNearby => 'قريب بلا نت';

  @override
  String get mePosts => 'منشوراتي';

  @override
  String get mePostsEmptyTitle => 'لم تنشر بعد';

  @override
  String get mePostsEmptyBody => 'ما تنشره يجتمع هنا.';

  @override
  String get friendPostsEmptyTitle => 'لا منشورات تراها';

  @override
  String friendPostsEmptyBody(String name) {
    return 'ما يُشارَك معك من $name تجده هنا.';
  }

  @override
  String get profileBio => 'نبذة';

  @override
  String get profileBioHint => 'سطر يعرّف أصدقاءك بك';

  @override
  String get profilePhoto => 'غيّر الصورة';

  @override
  String get profileSaved => 'حُفظ ملفك';

  @override
  String get blockAction => 'حظر';

  @override
  String get unblockAction => 'ألغِ الحظر';

  @override
  String blockTitle(String name) {
    return 'حظر $name؟';
  }

  @override
  String get blockBody =>
      'لن تصلك من هذا الحساب رسائل ولا مكالمات، ولن ترى ما يُنشر منه. لا يصل إشعار بذلك.';

  @override
  String get blockedNote => 'حظرت هذا العضو، فلا رسائل ولا مكالمات بينكما.';

  @override
  String get muteAction => 'كتم الإشعارات';

  @override
  String get unmuteAction => 'ألغِ الكتم';

  @override
  String get closeAdd => 'إضافة إلى المقربين';

  @override
  String get closeRemove => 'إزالة من المقربين';

  @override
  String get chatsEmptyTitle => 'لا محادثات بعد';

  @override
  String get chatsEmptyBody => 'اختر صديقًا وابدأ الكلام.';

  @override
  String get chatsEmptyAction => 'ابدأ محادثة';

  @override
  String chatsNoResult(String q) {
    return 'لا محادثة تطابق «$q»';
  }

  @override
  String get chatsErrorTitle => 'تعذّر جلب محادثاتك';

  @override
  String get chatStart => 'ابدأ الكلام';

  @override
  String chatYou(String text) {
    return 'أنت: $text';
  }

  @override
  String get chatPin => 'ثبّتها أعلى القائمة';

  @override
  String get chatUnpin => 'ألغِ تثبيتها';

  @override
  String get chatMute => 'اكتم إشعاراتها';

  @override
  String get chatUnmute => 'ألغِ كتمها';

  @override
  String get chatPinned => 'مثبتة';

  @override
  String get chatMuted => 'مكتومة';

  @override
  String get joinGroup => 'انضم برمز';

  @override
  String get joinTitle => 'الانضمام إلى مجموعة';

  @override
  String get joinHint => 'الصق رمز المجموعة';

  @override
  String get joinAction => 'انضم';

  @override
  String get newChatTitle => 'محادثة جديدة';

  @override
  String get newChatEmptyTitle => 'لا أحد لتراسله بعد';

  @override
  String get newChatEmptyBody =>
      'تظهر هنا أسماء الأعضاء الذين وافق عليهم المدير.';

  @override
  String get chatEmptyTitle => 'قل مرحبًا';

  @override
  String get chatEmptyBody => 'لا يقرأ هذه المحادثة إلا أعضاؤها.';

  @override
  String get chatErrorTitle => 'تعذّر جلب الرسائل';

  @override
  String get messageDeleted => 'حُذفت الرسالة';

  @override
  String get messageEdited => 'معدّلة';

  @override
  String get messageDelivered => 'وصلت';

  @override
  String get messageFailed => 'لم تُرسل. اضغط للخيارات.';

  @override
  String get messageRetry => 'أعد الإرسال';

  @override
  String get messageDiscard => 'احذفها من هذا الهاتف';

  @override
  String get messageReply => 'رد';

  @override
  String get messageCopy => 'انسخ النص';

  @override
  String get messagePin => 'ثبّتها';

  @override
  String get messageUnpin => 'ألغِ التثبيت';

  @override
  String get messageDeleteAll => 'احذفها للجميع';

  @override
  String get messageDeleteTitle => 'حذف الرسالة للجميع؟';

  @override
  String get messageDeleteBody => 'يُمحى محتواها عند كل الأطراف.';

  @override
  String get messageEditTitle => 'تعديل الرسالة';

  @override
  String get messagePinnedBar => 'رسالة مثبتة';

  @override
  String messageTooOld(int n) {
    return 'الرسالة أقدم من آخر $n رسالة';
  }

  @override
  String get messageJump => 'إلى أحدث رسالة';

  @override
  String replyingTo(String name) {
    return 'رد على $name';
  }

  @override
  String get replyCancel => 'ألغِ الرد';

  @override
  String get attachPhoto => 'صورة';

  @override
  String get attachCamera => 'الكاميرا';

  @override
  String get attachVideo => 'فيديو قصير';

  @override
  String get attachFile => 'ملف';

  @override
  String get attachLocation => 'موقعي';

  @override
  String get attachLimit =>
      'أقصى حجم للفيديو أو الملف 500 كيلوبايت، لأن التخزين مجاني.';

  @override
  String get kindImage => 'صورة';

  @override
  String get kindVoice => 'رسالة صوتية';

  @override
  String get kindVideo => 'فيديو';

  @override
  String get kindFile => 'ملف';

  @override
  String get kindLocation => 'موقع';

  @override
  String get kindPost => 'منشور';

  @override
  String get openMap => 'افتح في الخرائط';

  @override
  String get saveFile => 'احفظه على هاتفك';

  @override
  String get fileSaved => 'حُفظ الملف';

  @override
  String get openPost => 'افتح المنشور';

  @override
  String recording(String time) {
    return 'يسجّل $time';
  }

  @override
  String get recordCancel => 'ألغِ التسجيل';

  @override
  String get recordSend => 'أرسل التسجيل';

  @override
  String get stopVoice => 'إيقاف';

  @override
  String get chatSearch => 'بحث في المحادثة';

  @override
  String chatSearchNote(int n) {
    return 'يشمل البحث آخر $n رسالة.';
  }

  @override
  String chatSearchEmpty(String q) {
    return 'لا رسالة تطابق «$q»';
  }

  @override
  String get blockedComposer => 'حظرت هذا العضو. ألغِ الحظر من ملفه لتراسله.';

  @override
  String get groupNew => 'مجموعة جديدة';

  @override
  String get groupName => 'اسم المجموعة';

  @override
  String get groupMembers => 'الأعضاء';

  @override
  String get groupPick => 'اختر عضوًا واحدًا على الأقل';

  @override
  String get groupCreate => 'أنشئ المجموعة';

  @override
  String get groupInfo => 'المجموعة';

  @override
  String get groupRename => 'غيّر الاسم';

  @override
  String get groupPhoto => 'غيّر الصورة';

  @override
  String get groupAdd => 'أضف أعضاء';

  @override
  String get groupAdminBadge => 'مشرف';

  @override
  String get groupPromote => 'تعيين للإشراف';

  @override
  String get groupDemote => 'إزالة الإشراف';

  @override
  String get groupRemove => 'إخراج من المجموعة';

  @override
  String groupRemoveTitle(String name) {
    return 'إخراج $name؟';
  }

  @override
  String get groupRemoveBody =>
      'لا عودة برمز بعد الإخراج، بل بإضافة من مشرف فقط.';

  @override
  String get groupLeave => 'غادر المجموعة';

  @override
  String get groupLeaveTitle => 'مغادرة المجموعة؟';

  @override
  String get groupLeaveBody => 'لن تصلك رسائلها بعد الآن.';

  @override
  String get groupInvite => 'رمز الانضمام';

  @override
  String get groupInviteNone => 'لا رمز فعّال';

  @override
  String get groupInviteNote => 'صالح أسبوعًا. الرمز الجديد يلغي القديم.';

  @override
  String get groupInviteNew => 'أنشئ رمزًا';

  @override
  String get groupInviteRevoke => 'ألغِ الرمز';

  @override
  String get groupLog => 'سجل التغييرات';

  @override
  String get groupCallNote =>
      'المكالمات بين شخصين فقط. الجماعية تحتاج خادمًا مدفوعًا.';

  @override
  String membersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n عضو',
      many: '$n عضوًا',
      few: '$n أعضاء',
      two: 'عضوان',
      one: 'عضو واحد',
      zero: 'لا أعضاء',
    );
    return '$_temp0';
  }

  @override
  String logRename(String actor, String target) {
    return '$actor: تغيير الاسم إلى «$target»';
  }

  @override
  String logAvatar(String actor) {
    return '$actor: تغيير صورة المجموعة';
  }

  @override
  String logAdd(String actor, String target) {
    return '$actor: إضافة $target';
  }

  @override
  String logRemove(String actor, String target) {
    return '$actor: إخراج $target';
  }

  @override
  String logPromote(String actor, String target) {
    return '$actor: تعيين $target للإشراف';
  }

  @override
  String logDemote(String actor, String target) {
    return '$actor: إزالة إشراف $target';
  }

  @override
  String logLeave(String actor) {
    return '$actor: مغادرة المجموعة';
  }

  @override
  String logJoin(String actor) {
    return '$actor: انضمام برمز';
  }

  @override
  String get callsTitle => 'المكالمات';

  @override
  String get callsEmptyTitle => 'لا مكالمات بعد';

  @override
  String get callsEmptyBody => 'افتح ملف صديق واختر مكالمة صوتية أو فيديو.';

  @override
  String get callsEmptyAction => 'اختر صديقًا';

  @override
  String get callsLimits =>
      'يرنّ الهاتف والتطبيق مفتوح فقط، وبعض الشبكات تمنع الاتصال المباشر.';

  @override
  String get callStarting => 'نبدأ الاتصال…';

  @override
  String get callConnecting => 'يتصل الهاتفان…';

  @override
  String get callRestoring => 'انقطع الصوت، نستعيده…';

  @override
  String get callIncomingVoice => 'مكالمة صوتية واردة';

  @override
  String get callIncomingVideo => 'مكالمة فيديو واردة';

  @override
  String get callAccept => 'رد';

  @override
  String get callReject => 'ارفض';

  @override
  String get callRejected => 'رُفضت المكالمة';

  @override
  String get callEnded => 'انتهت المكالمة';

  @override
  String get callMissed => 'لم يُرد عليها';

  @override
  String get callNoPath =>
      'تعذّر الاتصال المباشر بين الشبكتين. جرّب شبكة أخرى.';

  @override
  String get callDropped => 'انقطع الاتصال';

  @override
  String get callUnmute => 'ألغِ الكتم';

  @override
  String get callLogOut => 'صادرة';

  @override
  String get callLogIn => 'واردة';

  @override
  String get callLogMissed => 'فائتة';

  @override
  String get callLogRejected => 'مرفوضة';

  @override
  String get callAgain => 'اتصل';

  @override
  String get notificationsEmptyTitle => 'لا جديد';

  @override
  String get notificationsEmptyBody =>
      'يظهر هنا من تفاعل معك أو علّق أو أشار إليك.';

  @override
  String get notificationsNew => 'جديدة';

  @override
  String get notificationsOld => 'سابقة';

  @override
  String get notifyLike => 'تفاعل مع منشورك';

  @override
  String get notifyComment => 'تعليق على منشورك';

  @override
  String get notifyReply => 'رد على تعليقك';

  @override
  String get notifyMention => 'إشارة إليك في منشور';

  @override
  String notifyMessages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n رسالة جديدة',
      many: '$n رسالة جديدة',
      few: '$n رسائل جديدة',
      two: 'رسالتان جديدتان',
      one: 'رسالة جديدة',
    );
    return '$_temp0';
  }

  @override
  String get notifyStory => 'تفاعل مع قصتك';

  @override
  String get notifyGroup => 'إضافتك إلى مجموعة';

  @override
  String get notifyCall => 'مكالمة لك';

  @override
  String get notificationsLimit =>
      'لا تصل الإشعارات والتطبيق مغلق: إرسالها يحتاج خادمًا.';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLook => 'المظهر';

  @override
  String get themeSystem => 'كالهاتف';

  @override
  String get themeLight => 'نهار';

  @override
  String get themeDark => 'ليل';

  @override
  String get reduceMotion => 'تقليل الحركة';

  @override
  String get reduceMotionNote => 'يوقف كل حركة في التطبيق';

  @override
  String get settingsPrivacy => 'الخصوصية';

  @override
  String get hidePresence => 'إخفاء ظهوري';

  @override
  String get hidePresenceNote => 'لا يعرف أحد متى كنت هنا';

  @override
  String get closeList => 'الأصدقاء المقربون';

  @override
  String get hiddenList => 'إخفاء قصصي عن';

  @override
  String get storyMutedList => 'قصص كتمتها';

  @override
  String get blockedList => 'المحظورون';

  @override
  String get mutedList => 'من كتمت إشعاراتهم';

  @override
  String listCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n شخص',
      many: '$n شخصًا',
      few: '$n أشخاص',
      two: 'شخصان',
      one: 'شخص واحد',
      zero: 'لا أحد',
    );
    return '$_temp0';
  }

  @override
  String get settingsNotify => 'الإشعارات التي تراها';

  @override
  String get notifKindSocial => 'التفاعلات والتعليقات';

  @override
  String get notifKindMessages => 'الرسائل';

  @override
  String get notifKindStories => 'القصص';

  @override
  String get notifKindCalls => 'المكالمات';

  @override
  String get settingsAccount => 'الحساب';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get passwordCurrent => 'كلمة المرور الحالية';

  @override
  String get passwordNew => 'كلمة المرور الجديدة';

  @override
  String get passwordChanged => 'تغيّرت كلمة المرور';

  @override
  String get passwordGoogle => 'تدخل بحساب Google، فلا كلمة مرور هنا';

  @override
  String get signOutAll => 'تسجيل الخروج من كل الأجهزة';

  @override
  String get signOutAllBody =>
      'تتوقف كل الأجهزة عن القراءة فورًا، ومنها هذا الهاتف.';

  @override
  String get signOutTitle => 'تسجيل الخروج؟';

  @override
  String get signOutBody => 'تبقى بياناتك محفوظة، وتدخل متى شئت.';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountBody =>
      'لا يحذف التطبيق الحساب وحده: منشوراتك ورسائلك في أماكن كثيرة، وحذف ناقص أسوأ من عدمه. راسلنا من بريد حسابك فيحذفه المدير يدويًا.';

  @override
  String get settingsAbout => 'عن الكهف';

  @override
  String get aboutBody =>
      'تطبيق خاص لدائرة أصدقاء. لا إعلانات ولا متابعة ولا حسابات عامة.';

  @override
  String version(String v) {
    return 'الإصدار $v';
  }

  @override
  String get supportEmail => 'بريد الدعم';

  @override
  String get pickSearch => 'ابحث بالاسم';

  @override
  String pickDone(int n) {
    return 'تم ($n)';
  }

  @override
  String get pickEmptyTitle => 'لا أحد هنا بعد';

  @override
  String get pickEmptyBody => 'يظهر هنا الأعضاء المعتمدون.';

  @override
  String get nearbyTitle => 'قريب بلا نت';

  @override
  String get nearbyLead => 'رسائل بين هاتفين قريبين، بلا إنترنت.';

  @override
  String get nearbyUntested =>
      'ميزة تجريبية: لم تُجرَّب بعد على هاتفين حقيقيين.';

  @override
  String get nearbyPermission =>
      'يطلب أندرويد إذن البلوتوث والأجهزة القريبة، وفي الهواتف الأقدم إذن الموقع. نستعملها لإيجاد هاتف صديقك فقط.';

  @override
  String get nearbyShow => 'أظهر هاتفي';

  @override
  String get nearbyShowing => 'هاتفك ظاهر، انتظر صديقك';

  @override
  String get nearbyFind => 'ابحث عن صديق';

  @override
  String get nearbyFinding => 'نبحث حولك…';

  @override
  String get nearbyFound => 'هواتف قريبة';

  @override
  String get nearbyConnect => 'اتصل';

  @override
  String nearbyVerifyTitle(String name) {
    return 'اتصال من $name';
  }

  @override
  String get nearbyVerifyBody => 'تأكدا أن هذا الرمز نفسه على الهاتفين:';

  @override
  String get nearbyAccept => 'الرمز مطابق';

  @override
  String get nearbyConnected => 'متصلان بلا إنترنت';

  @override
  String get nearbyLost => 'انقطع الاتصال القريب';

  @override
  String get nearbyRefused => 'لم يكتمل الاتصال';

  @override
  String get nearbyHint => 'رسالة بلا إنترنت…';

  @override
  String get nearbyNotSaved => 'لا تُحفظ هذه الرسائل: تختفي بإغلاق الشاشة.';

  @override
  String get nearbyStop => 'أوقف';

  @override
  String get adminMembersEmpty => 'لا أعضاء بعد';

  @override
  String get adminReportsEmptyTitle => 'لا بلاغات مفتوحة';

  @override
  String get adminReportsEmptyBody =>
      'حين يبلّغ عضو عن محتوى يظهر هنا مع سببه.';

  @override
  String get adminInvitesEmptyTitle => 'لا دعوات بعد';

  @override
  String get adminInvitesEmptyBody =>
      'أنشئ رمزًا وأرسله إلى صديقك فيدخل فورًا.';

  @override
  String get adminLogEmptyTitle => 'السجل فارغ';

  @override
  String get adminLogEmptyBody => 'يُسجَّل هنا كل قرار إداري، ولا يمكن تعديله.';

  @override
  String get adminNoEmail => 'البريد غير متاح';

  @override
  String adminApproveTitle(String name) {
    return 'قبول $name؟';
  }

  @override
  String get adminApproveBody => 'يدخل الكهف فورًا ويرى المنشورات العامة.';

  @override
  String adminRejectTitle(String name) {
    return 'رفض $name؟';
  }

  @override
  String get adminRejectBody => 'لا يدخل، ويستطيع مراسلة الدعم.';

  @override
  String adminApproved(String name) {
    return 'قُبل طلب $name';
  }

  @override
  String adminRejected(String name) {
    return 'رُفض طلب $name';
  }

  @override
  String get adminDone => 'نُفّذ القرار وسُجّل';

  @override
  String get adminYou => 'أنت';

  @override
  String get statusPending => 'معلّق';

  @override
  String get statusApproved => 'معتمد';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get statusSuspended => 'موقوف';

  @override
  String get statusBanned => 'محظور';

  @override
  String get roleAdmin => 'مدير';

  @override
  String get roleMember => 'عضو';

  @override
  String get actPromote => 'تعيين للإدارة';

  @override
  String get actDemote => 'إزالة الإدارة';

  @override
  String get actSuspend => 'إيقاف مؤقت';

  @override
  String get actBan => 'حظر من الكهف';

  @override
  String get actRestore => 'إعادة إلى الكهف';

  @override
  String get actRevoke => 'إنهاء الجلسات على كل الأجهزة';

  @override
  String actConfirm(String action, String name) {
    return '$action: $name؟';
  }

  @override
  String get actConfirmBody => 'يُسجَّل القرار باسمك في السجل.';

  @override
  String reportBy(String name) {
    return 'بلاغ من $name';
  }

  @override
  String reportAbout(String what, String name) {
    return 'عن $what لـ$name';
  }

  @override
  String get reportRemove => 'احذف المحتوى';

  @override
  String get reportDismiss => 'أغلق البلاغ';

  @override
  String get reportRemoveTitle => 'حذف المحتوى المبلَّغ عنه؟';

  @override
  String get reportRemoveBody => 'يُحذف نهائيًا ويُسجَّل القرار.';

  @override
  String get reportUnverified =>
      'النص كما أرسله المبلّغ، ولم يتحقق منه الخادم.';

  @override
  String get inviteNew => 'دعوة جديدة';

  @override
  String get inviteUses => 'كم شخصًا يدخل بها؟';

  @override
  String get inviteExpiry => 'متى تنتهي؟';

  @override
  String get inviteDay => 'بعد يوم';

  @override
  String get inviteWeek => 'بعد أسبوع';

  @override
  String get inviteNever => 'لا تنتهي';

  @override
  String get inviteCreate => 'أنشئ الرمز';

  @override
  String inviteUsed(int n, int total) {
    return 'استُعمل $n من $total';
  }

  @override
  String get inviteActive => 'فعّالة';

  @override
  String get inviteEnded => 'منتهية';

  @override
  String get inviteRevoked => 'ملغاة';

  @override
  String get inviteFull => 'اكتملت';

  @override
  String get inviteRevoke => 'ألغِها';

  @override
  String inviteRevokeTitle(String code) {
    return 'إلغاء الدعوة $code؟';
  }

  @override
  String get inviteRevokeBody => 'لن يدخل بها أحد بعد الآن. من دخل يبقى.';

  @override
  String get inviteShare => 'انسخ رسالة الدعوة';

  @override
  String inviteMessage(String code) {
    return 'أدعوك إلى تطبيق «الكهف». رمز دعوتك: $code';
  }

  @override
  String auditStatus(String actor, String target, String from, String to) {
    return '$actor: حالة $target من «$from» إلى «$to»';
  }

  @override
  String auditPromote(String actor, String target) {
    return '$actor: تعيين $target للإدارة';
  }

  @override
  String auditDemote(String actor, String target) {
    return '$actor: إزالة إدارة $target';
  }

  @override
  String auditRevoke(String actor, String target) {
    return '$actor: إنهاء جلسات $target';
  }

  @override
  String auditReportRemoved(String actor, String target) {
    return '$actor: حذف محتوى لـ$target بعد بلاغ';
  }

  @override
  String auditReportDismissed(String actor, String target) {
    return '$actor: إغلاق بلاغ عن $target';
  }

  @override
  String get archiveDeleteBody => 'تُحذف من أرشيفك نهائيًا.';

  @override
  String get nearbyTooLong => 'الرسالة أطول من أن تُرسل بلا إنترنت';

  @override
  String get muteNote => 'لا تظهر لك إشعارات هذا الحساب، ولا يصل خبر بذلك.';

  @override
  String get memberGone => 'هذا العضو لم يعد في الدائرة';

  @override
  String get hiddenListNote => 'لا يرى هؤلاء قصصك الجديدة، ولا يعرفون ذلك.';

  @override
  String get closeListNote =>
      'من يرى منشوراتك المخصصة للمقربين. لا يعرف أحد أنه فيها.';

  @override
  String get listAdd => 'اختر الأعضاء';

  @override
  String get listEmpty => 'لا أحد هنا';

  @override
  String get listRemove => 'أزل';

  @override
  String get notifyOther => 'تفاعل جديد';

  @override
  String get exploreAll => 'كل الأعضاء';

  @override
  String get adminMembersSearch => 'ابحث عن عضو';
}
