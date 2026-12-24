import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'strings_ar.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of CaveStrings
/// returned by `CaveStrings.of(context)`.
///
/// Applications need to include `CaveStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: CaveStrings.localizationsDelegates,
///   supportedLocales: CaveStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the CaveStrings.supportedLocales
/// property.
abstract class CaveStrings {
  CaveStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static CaveStrings of(BuildContext context) {
    return Localizations.of<CaveStrings>(context, CaveStrings)!;
  }

  static const LocalizationsDelegate<CaveStrings> delegate =
      _CaveStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar')];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'الكهف'**
  String get appName;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل'**
  String get loading;

  /// No description provided for @loginEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get loginEmail;

  /// No description provided for @loginPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get loginPassword;

  /// No description provided for @showPassword.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get hidePassword;

  /// No description provided for @forgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get signIn;

  /// No description provided for @signInGoogle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بحساب Google'**
  String get signInGoogle;

  /// No description provided for @noAccount.
  ///
  /// In ar, this message translates to:
  /// **'معك دعوة؟'**
  String get noAccount;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ حسابك'**
  String get createAccount;

  /// No description provided for @errEmail.
  ///
  /// In ar, this message translates to:
  /// **'اكتب بريدًا صحيحًا، مثل name@mail.com'**
  String get errEmail;

  /// No description provided for @errPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور 6 أحرف على الأقل'**
  String get errPassword;

  /// No description provided for @pendingTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلبك عند مدير الكهف'**
  String get pendingTitle;

  /// No description provided for @pendingBody.
  ///
  /// In ar, this message translates to:
  /// **'الكهف لأصدقاء يعرف بعضهم بعضًا، لذلك يوافق المدير على كل عضو بنفسه.'**
  String get pendingBody;

  /// No description provided for @pendingStepSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك'**
  String get pendingStepSent;

  /// No description provided for @pendingStepEmail.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد بريدك'**
  String get pendingStepEmail;

  /// No description provided for @pendingStepEmailTodo.
  ///
  /// In ar, this message translates to:
  /// **'افتح الرابط الذي أرسلناه إليك'**
  String get pendingStepEmailTodo;

  /// No description provided for @pendingStepReview.
  ///
  /// In ar, this message translates to:
  /// **'موافقة المدير'**
  String get pendingStepReview;

  /// No description provided for @pendingStepReviewTodo.
  ///
  /// In ar, this message translates to:
  /// **'تدخل فور موافقته، بلا خطوة منك'**
  String get pendingStepReviewTodo;

  /// No description provided for @resendEmail.
  ///
  /// In ar, this message translates to:
  /// **'أعد إرسال الرابط'**
  String get resendEmail;

  /// No description provided for @haveInvite.
  ///
  /// In ar, this message translates to:
  /// **'معك رمز دعوة؟ ادخل الآن'**
  String get haveInvite;

  /// No description provided for @inviteCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدعوة'**
  String get inviteCode;

  /// No description provided for @useInvite.
  ///
  /// In ar, this message translates to:
  /// **'ادخل'**
  String get useInvite;

  /// No description provided for @refreshStatus.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الحالة'**
  String get refreshStatus;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabExplore.
  ///
  /// In ar, this message translates to:
  /// **'استكشاف'**
  String get tabExplore;

  /// No description provided for @tabStories.
  ///
  /// In ar, this message translates to:
  /// **'القصص'**
  String get tabStories;

  /// No description provided for @tabMessages.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get tabMessages;

  /// No description provided for @tabMe.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get tabMe;

  /// No description provided for @create.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء'**
  String get create;

  /// No description provided for @calls.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات'**
  String get calls;

  /// No description provided for @notifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notifications;

  /// No description provided for @composerHint.
  ///
  /// In ar, this message translates to:
  /// **'شارك لحظة…'**
  String get composerHint;

  /// No description provided for @addPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get addPhoto;

  /// No description provided for @pinnedByAdmin.
  ///
  /// In ar, this message translates to:
  /// **'ثبّته المدير'**
  String get pinnedByAdmin;

  /// No description provided for @audienceAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get audienceAll;

  /// No description provided for @audienceClose.
  ///
  /// In ar, this message translates to:
  /// **'الأصدقاء المقربون'**
  String get audienceClose;

  /// No description provided for @like.
  ///
  /// In ar, this message translates to:
  /// **'أعجبني'**
  String get like;

  /// No description provided for @comment.
  ///
  /// In ar, this message translates to:
  /// **'تعليق'**
  String get comment;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @share.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get share;

  /// No description provided for @postMenu.
  ///
  /// In ar, this message translates to:
  /// **'خيارات المنشور'**
  String get postMenu;

  /// No description provided for @likesCount.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{لا إعجابات} =1{إعجاب واحد} =2{إعجابان} few{{n} إعجابات} many{{n} إعجابًا} other{{n} إعجاب}}'**
  String likesCount(int n);

  /// No description provided for @commentsCount.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{لا تعليقات} =1{تعليق واحد} =2{تعليقان} few{{n} تعليقات} many{{n} تعليقًا} other{{n} تعليق}}'**
  String commentsCount(int n);

  /// No description provided for @feedEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا منشورات بعد'**
  String get feedEmptyTitle;

  /// No description provided for @feedEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'كن أول من يشارك لحظة، ويراها كل من في الكهف.'**
  String get feedEmptyBody;

  /// No description provided for @feedEmptyAction.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أول منشور'**
  String get feedEmptyAction;

  /// No description provided for @feedErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب المنشورات'**
  String get feedErrorTitle;

  /// No description provided for @feedErrorBody.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من اتصالك بالإنترنت ثم أعد المحاولة. لم يُفقد شيء.'**
  String get feedErrorBody;

  /// No description provided for @storyMine.
  ///
  /// In ar, this message translates to:
  /// **'قصتك'**
  String get storyMine;

  /// No description provided for @storyAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف قصة'**
  String get storyAdd;

  /// No description provided for @storiesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قصص اليوم'**
  String get storiesTitle;

  /// No description provided for @storiesNew.
  ///
  /// In ar, this message translates to:
  /// **'لم تشاهدها'**
  String get storiesNew;

  /// No description provided for @storiesSeen.
  ///
  /// In ar, this message translates to:
  /// **'شاهدتها'**
  String get storiesSeen;

  /// No description provided for @storiesNote.
  ///
  /// In ar, this message translates to:
  /// **'تنطفئ القصة بعد 24 ساعة، وتبقى في أرشيف صاحبها.'**
  String get storiesNote;

  /// No description provided for @storyNewOf.
  ///
  /// In ar, this message translates to:
  /// **'قصة جديدة من {name}'**
  String storyNewOf(String name);

  /// No description provided for @storySeenOf.
  ///
  /// In ar, this message translates to:
  /// **'قصة {name}'**
  String storySeenOf(String name);

  /// No description provided for @messagesTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get messagesTitle;

  /// No description provided for @newMessage.
  ///
  /// In ar, this message translates to:
  /// **'محادثة'**
  String get newMessage;

  /// No description provided for @newGroup.
  ///
  /// In ar, this message translates to:
  /// **'مجموعة'**
  String get newGroup;

  /// No description provided for @searchChats.
  ///
  /// In ar, this message translates to:
  /// **'ابحث في محادثاتك'**
  String get searchChats;

  /// No description provided for @typing.
  ///
  /// In ar, this message translates to:
  /// **'يكتب الآن…'**
  String get typing;

  /// No description provided for @online.
  ///
  /// In ar, this message translates to:
  /// **'متصل الآن'**
  String get online;

  /// No description provided for @voiceShort.
  ///
  /// In ar, this message translates to:
  /// **'صوت'**
  String get voiceShort;

  /// No description provided for @videoShort.
  ///
  /// In ar, this message translates to:
  /// **'فيديو'**
  String get videoShort;

  /// No description provided for @messageHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالة…'**
  String get messageHint;

  /// No description provided for @attach.
  ///
  /// In ar, this message translates to:
  /// **'إرفاق'**
  String get attach;

  /// No description provided for @recordVoice.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل صوتي'**
  String get recordVoice;

  /// No description provided for @sendMessage.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرسالة'**
  String get sendMessage;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today;

  /// No description provided for @messageQueued.
  ///
  /// In ar, this message translates to:
  /// **'تُرسل عند عودة الاتصال'**
  String get messageQueued;

  /// No description provided for @messageRead.
  ///
  /// In ar, this message translates to:
  /// **'قُرئت'**
  String get messageRead;

  /// No description provided for @messageSent.
  ///
  /// In ar, this message translates to:
  /// **'أُرسلت'**
  String get messageSent;

  /// No description provided for @playVoice.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل الرسالة الصوتية'**
  String get playVoice;

  /// No description provided for @callRinging.
  ///
  /// In ar, this message translates to:
  /// **'يرنّ عند {name}'**
  String callRinging(String name);

  /// No description provided for @callConnected.
  ///
  /// In ar, this message translates to:
  /// **'المكالمة متصلة'**
  String get callConnected;

  /// No description provided for @callVoice.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة صوتية'**
  String get callVoice;

  /// No description provided for @callVideo.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة فيديو'**
  String get callVideo;

  /// No description provided for @callMute.
  ///
  /// In ar, this message translates to:
  /// **'كتم'**
  String get callMute;

  /// No description provided for @callSpeaker.
  ///
  /// In ar, this message translates to:
  /// **'مكبّر'**
  String get callSpeaker;

  /// No description provided for @callCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get callCamera;

  /// No description provided for @callFlip.
  ///
  /// In ar, this message translates to:
  /// **'قلب'**
  String get callFlip;

  /// No description provided for @callEnd.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء المكالمة'**
  String get callEnd;

  /// No description provided for @callNetworkNote.
  ///
  /// In ar, this message translates to:
  /// **'بعض الشبكات تمنع الاتصال المباشر. إن لم تتصل فجرّب شبكة أخرى.'**
  String get callNetworkNote;

  /// No description provided for @message.
  ///
  /// In ar, this message translates to:
  /// **'رسالة'**
  String get message;

  /// No description provided for @profilePosts.
  ///
  /// In ar, this message translates to:
  /// **'منشوراته التي تراها'**
  String get profilePosts;

  /// No description provided for @profileMore.
  ///
  /// In ar, this message translates to:
  /// **'حظر وكتم وإبلاغ'**
  String get profileMore;

  /// No description provided for @adminTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الدائرة'**
  String get adminTitle;

  /// No description provided for @adminPending.
  ///
  /// In ar, this message translates to:
  /// **'طلبات'**
  String get adminPending;

  /// No description provided for @adminMembers.
  ///
  /// In ar, this message translates to:
  /// **'أعضاء'**
  String get adminMembers;

  /// No description provided for @adminReports.
  ///
  /// In ar, this message translates to:
  /// **'بلاغات'**
  String get adminReports;

  /// No description provided for @adminInvites.
  ///
  /// In ar, this message translates to:
  /// **'دعوات'**
  String get adminInvites;

  /// No description provided for @adminLog.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get adminLog;

  /// No description provided for @adminTabRequests.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات'**
  String get adminTabRequests;

  /// No description provided for @adminTabMembers.
  ///
  /// In ar, this message translates to:
  /// **'الأعضاء'**
  String get adminTabMembers;

  /// No description provided for @adminTabReports.
  ///
  /// In ar, this message translates to:
  /// **'البلاغات'**
  String get adminTabReports;

  /// No description provided for @adminTabInvites.
  ///
  /// In ar, this message translates to:
  /// **'الدعوات'**
  String get adminTabInvites;

  /// No description provided for @adminCountFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب هذا العدد'**
  String get adminCountFailed;

  /// No description provided for @adminJoined.
  ///
  /// In ar, this message translates to:
  /// **'طلب الانضمام {when}'**
  String adminJoined(String when);

  /// No description provided for @adminNoInvite.
  ///
  /// In ar, this message translates to:
  /// **'بلا رمز دعوة'**
  String get adminNoInvite;

  /// No description provided for @adminWithInvite.
  ///
  /// In ar, this message translates to:
  /// **'برمز {code}'**
  String adminWithInvite(String code);

  /// No description provided for @approve.
  ///
  /// In ar, this message translates to:
  /// **'قبول'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get reject;

  /// No description provided for @adminEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا طلبات معلقة'**
  String get adminEmptyTitle;

  /// No description provided for @adminEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'حين ينشئ صديق حسابًا بلا دعوة يظهر طلبه هنا.'**
  String get adminEmptyBody;

  /// No description provided for @adminEmptyAction.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ رمز دعوة'**
  String get adminEmptyAction;
}

class _CaveStringsDelegate extends LocalizationsDelegate<CaveStrings> {
  const _CaveStringsDelegate();

  @override
  Future<CaveStrings> load(Locale locale) {
    return SynchronousFuture<CaveStrings>(lookupCaveStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar'].contains(locale.languageCode);

  @override
  bool shouldReload(_CaveStringsDelegate old) => false;
}

CaveStrings lookupCaveStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return CaveStringsAr();
  }

  throw FlutterError(
    'CaveStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
