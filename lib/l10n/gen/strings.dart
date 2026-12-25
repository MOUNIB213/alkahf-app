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
  /// **'جارٍ الكتابة…'**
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
  /// **'منشورات تراها'**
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

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get done;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @saved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ'**
  String get saved;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @copy.
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In ar, this message translates to:
  /// **'نُسخ'**
  String get copied;

  /// No description provided for @more.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get more;

  /// No description provided for @search.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get search;

  /// No description provided for @send.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get send;

  /// No description provided for @errorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الجلب'**
  String get errorTitle;

  /// No description provided for @errSignedOut.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول أولًا'**
  String get errSignedOut;

  /// No description provided for @errRulesOutdated.
  ///
  /// In ar, this message translates to:
  /// **'رفض الخادم تجهيز حسابك، والأرجح أن قواعد الحماية المنشورة أقدم من هذه النسخة. أخبر المدير ثم أعد المحاولة.'**
  String get errRulesOutdated;

  /// No description provided for @errNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'هذا الإجراء غير مسموح لحسابك الآن'**
  String get errNotAllowed;

  /// No description provided for @errOffline.
  ///
  /// In ar, this message translates to:
  /// **'لا اتصال بالإنترنت. تحقق منه ثم أعد المحاولة.'**
  String get errOffline;

  /// No description provided for @errTooMany.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. انتظر دقائق ثم أعد المحاولة.'**
  String get errTooMany;

  /// No description provided for @errQuota.
  ///
  /// In ar, this message translates to:
  /// **'بلغ التطبيق حدّه المجاني لهذا اليوم. يعود غدًا، ولم يُفقد شيء.'**
  String get errQuota;

  /// No description provided for @errCredentials.
  ///
  /// In ar, this message translates to:
  /// **'البريد أو كلمة المرور غير صحيحة'**
  String get errCredentials;

  /// No description provided for @errEmailInUse.
  ///
  /// In ar, this message translates to:
  /// **'لهذا البريد حساب. ادخل به، أو استعد كلمة المرور.'**
  String get errEmailInUse;

  /// No description provided for @errDisabled.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحساب موقوف'**
  String get errDisabled;

  /// No description provided for @errGoogleCancelled.
  ///
  /// In ar, this message translates to:
  /// **'أُلغي الدخول بحساب Google'**
  String get errGoogleCancelled;

  /// No description provided for @errGoogleSetup.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بحساب Google غير مهيأ لهذه النسخة. ادخل بالبريد وكلمة المرور.'**
  String get errGoogleSetup;

  /// No description provided for @errRecentLogin.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الخروج ثم ادخل من جديد، وأعد المحاولة'**
  String get errRecentLogin;

  /// No description provided for @errInviteFormat.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدعوة أحرف إنجليزية وأرقام، من 6 خانات فأكثر'**
  String get errInviteFormat;

  /// No description provided for @errInviteInvalid.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدعوة مستعمل أو منتهٍ أو ملغى. اطلب رمزًا جديدًا.'**
  String get errInviteInvalid;

  /// No description provided for @errImageTooBig.
  ///
  /// In ar, this message translates to:
  /// **'الصورة كبيرة حتى بعد ضغطها. اختر صورة أصغر.'**
  String get errImageTooBig;

  /// No description provided for @errFileTooBig.
  ///
  /// In ar, this message translates to:
  /// **'الملف أكبر من 500 كيلوبايت، وهو أقصى ما يُرسل هنا'**
  String get errFileTooBig;

  /// No description provided for @errTextTooLong.
  ///
  /// In ar, this message translates to:
  /// **'النص أطول من المسموح'**
  String get errTextTooLong;

  /// No description provided for @errEmptyPost.
  ///
  /// In ar, this message translates to:
  /// **'اكتب شيئًا أو أضف صورة'**
  String get errEmptyPost;

  /// No description provided for @errEmptyStory.
  ///
  /// In ar, this message translates to:
  /// **'اكتب نصًا أو اختر صورة'**
  String get errEmptyStory;

  /// No description provided for @errTooManyImages.
  ///
  /// In ar, this message translates to:
  /// **'ست صور كحد أقصى'**
  String get errTooManyImages;

  /// No description provided for @errMemberMissing.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا العضو موجودًا'**
  String get errMemberMissing;

  /// No description provided for @errAlreadyReported.
  ///
  /// In ar, this message translates to:
  /// **'أبلغت عن هذا من قبل'**
  String get errAlreadyReported;

  /// No description provided for @errContentGone.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا المحتوى موجودًا'**
  String get errContentGone;

  /// No description provided for @errPrivatePost.
  ///
  /// In ar, this message translates to:
  /// **'منشور خاص، لا يُرسل إلى غير جمهوره'**
  String get errPrivatePost;

  /// No description provided for @errNotMember.
  ///
  /// In ar, this message translates to:
  /// **'لست عضوًا في هذه المحادثة'**
  String get errNotMember;

  /// No description provided for @errGroupName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المجموعة من حرف إلى 80 حرفًا'**
  String get errGroupName;

  /// No description provided for @errOnlyAdmin.
  ///
  /// In ar, this message translates to:
  /// **'أنت المشرف الوحيد. عيّن مشرفًا آخر قبل المغادرة.'**
  String get errOnlyAdmin;

  /// No description provided for @errGroupCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز المجموعة غير صالح أو أُلغي أو انتهى'**
  String get errGroupCode;

  /// No description provided for @errPinLimit.
  ///
  /// In ar, this message translates to:
  /// **'خمس رسائل مثبتة كحد أقصى'**
  String get errPinLimit;

  /// No description provided for @errBlockedByMe.
  ///
  /// In ar, this message translates to:
  /// **'حظرت هذا العضو. ألغِ الحظر لتراسله.'**
  String get errBlockedByMe;

  /// No description provided for @errMic.
  ///
  /// In ar, this message translates to:
  /// **'اسمح للتطبيق بالميكروفون من إعدادات الهاتف'**
  String get errMic;

  /// No description provided for @errCamera.
  ///
  /// In ar, this message translates to:
  /// **'اسمح للتطبيق بالكاميرا والميكروفون من إعدادات الهاتف'**
  String get errCamera;

  /// No description provided for @errLocation.
  ///
  /// In ar, this message translates to:
  /// **'اسمح للتطبيق بالموقع، وشغّل خدمة الموقع'**
  String get errLocation;

  /// No description provided for @errNearbyDenied.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج الاتصال القريب إذن البلوتوث والأجهزة القريبة'**
  String get errNearbyDenied;

  /// No description provided for @errNearbyFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم يبدأ الاتصال القريب. شغّل البلوتوث والواي فاي والموقع.'**
  String get errNearbyFailed;

  /// No description provided for @errCallEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المكالمة'**
  String get errCallEnded;

  /// No description provided for @errOpen.
  ///
  /// In ar, this message translates to:
  /// **'لا تطبيق على هاتفك يفتح هذا'**
  String get errOpen;

  /// No description provided for @errUnknown.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع. أعد المحاولة.'**
  String get errUnknown;

  /// No description provided for @errName.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك كما يعرفك أصدقاؤك'**
  String get errName;

  /// No description provided for @introTitle1.
  ///
  /// In ar, this message translates to:
  /// **'كهف لأصدقائك'**
  String get introTitle1;

  /// No description provided for @introBody1.
  ///
  /// In ar, this message translates to:
  /// **'منشورات وقصص ورسائل ومكالمات بين أشخاص يعرف بعضهم بعضًا.'**
  String get introBody1;

  /// No description provided for @introTitle2.
  ///
  /// In ar, this message translates to:
  /// **'الباب بدعوة'**
  String get introTitle2;

  /// No description provided for @introBody2.
  ///
  /// In ar, this message translates to:
  /// **'لا يدخل أحد إلا برمز دعوة أو بموافقة المدير، ولا يرى ما في الداخل أحد من الخارج.'**
  String get introBody2;

  /// No description provided for @introTitle3.
  ///
  /// In ar, this message translates to:
  /// **'رسائلك لأصحابها'**
  String get introTitle3;

  /// No description provided for @introBody3.
  ///
  /// In ar, this message translates to:
  /// **'لا يقرأ المحادثة إلا طرفاها، ولا يستثنى المدير. والمكالمة بين هاتفين مباشرة.'**
  String get introBody3;

  /// No description provided for @introNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get introNext;

  /// No description provided for @introStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get introStart;

  /// No description provided for @introSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطَّ'**
  String get introSkip;

  /// No description provided for @signUpTitle.
  ///
  /// In ar, this message translates to:
  /// **'حساب جديد'**
  String get signUpTitle;

  /// No description provided for @signUpName.
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get signUpName;

  /// No description provided for @signUpCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدعوة (اختياري)'**
  String get signUpCode;

  /// No description provided for @signUpCodeNote.
  ///
  /// In ar, this message translates to:
  /// **'برمز صالح تدخل فورًا. بلا رمز ينتظر طلبك موافقة المدير.'**
  String get signUpCodeNote;

  /// No description provided for @signUpAction.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ الحساب'**
  String get signUpAction;

  /// No description provided for @forgotTitle.
  ///
  /// In ar, this message translates to:
  /// **'استعادة كلمة المرور'**
  String get forgotTitle;

  /// No description provided for @forgotBody.
  ///
  /// In ar, this message translates to:
  /// **'نرسل رابطًا إلى بريدك تختار منه كلمة جديدة.'**
  String get forgotBody;

  /// No description provided for @forgotAction.
  ///
  /// In ar, this message translates to:
  /// **'أرسل الرابط'**
  String get forgotAction;

  /// No description provided for @forgotSent.
  ///
  /// In ar, this message translates to:
  /// **'إن كان لهذا البريد حساب فسيصله الرابط'**
  String get forgotSent;

  /// No description provided for @preparingTitle.
  ///
  /// In ar, this message translates to:
  /// **'نجهّز مكانك'**
  String get preparingTitle;

  /// No description provided for @preparingBody.
  ///
  /// In ar, this message translates to:
  /// **'نقرأ حسابك من الخادم.'**
  String get preparingBody;

  /// No description provided for @failedTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم يكتمل تجهيز حسابك'**
  String get failedTitle;

  /// No description provided for @pendingRecreated.
  ///
  /// In ar, this message translates to:
  /// **'كان طلبك غير مكتمل فلم يصل إلى المدير. أرسلناه الآن من جديد.'**
  String get pendingRecreated;

  /// No description provided for @pendingInviteRejected.
  ///
  /// In ar, this message translates to:
  /// **'لم يُقبل رمز الدعوة، فسجّلنا طلبك بانتظار المدير. يمكنك إدخال رمز آخر هنا.'**
  String get pendingInviteRejected;

  /// No description provided for @pendingStill.
  ///
  /// In ar, this message translates to:
  /// **'ما زال طلبك بانتظار المدير'**
  String get pendingStill;

  /// No description provided for @resendIn.
  ///
  /// In ar, this message translates to:
  /// **'أعد الإرسال بعد {n} ث'**
  String resendIn(int n);

  /// No description provided for @resendDone.
  ///
  /// In ar, this message translates to:
  /// **'أُرسل الرابط إلى {email}'**
  String resendDone(String email);

  /// No description provided for @rejectedTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم يُقبل طلبك'**
  String get rejectedTitle;

  /// No description provided for @rejectedBody.
  ///
  /// In ar, this message translates to:
  /// **'لم يوافق المدير على هذا الحساب. إن ظننت أنه خطأ فراسلنا.'**
  String get rejectedBody;

  /// No description provided for @suspendedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابك موقوف مؤقتًا'**
  String get suspendedTitle;

  /// No description provided for @suspendedBody.
  ///
  /// In ar, this message translates to:
  /// **'أوقف المدير حسابك. لا يصلك شيء من الكهف حتى يعيده.'**
  String get suspendedBody;

  /// No description provided for @bannedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابك محظور'**
  String get bannedTitle;

  /// No description provided for @bannedBody.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد لهذا الحساب مكان في الكهف.'**
  String get bannedBody;

  /// No description provided for @contactSupport.
  ///
  /// In ar, this message translates to:
  /// **'راسل الدعم'**
  String get contactSupport;

  /// No description provided for @composeTitle.
  ///
  /// In ar, this message translates to:
  /// **'منشور جديد'**
  String get composeTitle;

  /// No description provided for @composeEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المنشور'**
  String get composeEdit;

  /// No description provided for @composeHint.
  ///
  /// In ar, this message translates to:
  /// **'ماذا تشارك مع أصدقائك؟'**
  String get composeHint;

  /// No description provided for @composePublish.
  ///
  /// In ar, this message translates to:
  /// **'انشر'**
  String get composePublish;

  /// No description provided for @composeSaved.
  ///
  /// In ar, this message translates to:
  /// **'نُشر'**
  String get composeSaved;

  /// No description provided for @composeQueued.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ على هاتفك، ويُنشر عند عودة الاتصال'**
  String get composeQueued;

  /// No description provided for @composeImages.
  ///
  /// In ar, this message translates to:
  /// **'الصور ({n} من 6)'**
  String composeImages(int n);

  /// No description provided for @composeAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف صورًا'**
  String get composeAdd;

  /// No description provided for @composeRemoveImage.
  ///
  /// In ar, this message translates to:
  /// **'احذف الصورة {n}'**
  String composeRemoveImage(int n);

  /// No description provided for @composeAudience.
  ///
  /// In ar, this message translates to:
  /// **'من يراه؟'**
  String get composeAudience;

  /// No description provided for @composeMention.
  ///
  /// In ar, this message translates to:
  /// **'أشر إلى أصدقاء'**
  String get composeMention;

  /// No description provided for @composeDiscardTitle.
  ///
  /// In ar, this message translates to:
  /// **'تترك ما كتبته؟'**
  String get composeDiscardTitle;

  /// No description provided for @composeDiscardBody.
  ///
  /// In ar, this message translates to:
  /// **'لن يُحفظ هذا المنشور.'**
  String get composeDiscardBody;

  /// No description provided for @composeDiscard.
  ///
  /// In ar, this message translates to:
  /// **'اتركه'**
  String get composeDiscard;

  /// No description provided for @audienceCustom.
  ///
  /// In ar, this message translates to:
  /// **'أشخاص تختارهم'**
  String get audienceCustom;

  /// No description provided for @audienceMe.
  ///
  /// In ar, this message translates to:
  /// **'أنا فقط'**
  String get audienceMe;

  /// No description provided for @audienceAllNote.
  ///
  /// In ar, this message translates to:
  /// **'كل من في الكهف'**
  String get audienceAllNote;

  /// No description provided for @audienceCloseNote.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{قائمتك فارغة، أضف إليها من الإعدادات} =1{شخص واحد في قائمتك} =2{شخصان في قائمتك} few{{n} أشخاص في قائمتك} many{{n} شخصًا في قائمتك} other{{n} شخص في قائمتك}}'**
  String audienceCloseNote(int n);

  /// No description provided for @audienceMeNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يراه غيرك، ولا المدير'**
  String get audienceMeNote;

  /// No description provided for @postTitle.
  ///
  /// In ar, this message translates to:
  /// **'المنشور'**
  String get postTitle;

  /// No description provided for @postEdited.
  ///
  /// In ar, this message translates to:
  /// **'معدّل'**
  String get postEdited;

  /// No description provided for @postGoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد المنشور موجودًا'**
  String get postGoneTitle;

  /// No description provided for @postGoneBody.
  ///
  /// In ar, this message translates to:
  /// **'حذفه صاحبه، أو لم تعد من جمهوره.'**
  String get postGoneBody;

  /// No description provided for @postDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف المنشور؟'**
  String get postDeleteTitle;

  /// No description provided for @postDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'تُحذف معه صوره وتعليقاته، ولا يمكن استرجاعها.'**
  String get postDeleteBody;

  /// No description provided for @postPin.
  ///
  /// In ar, this message translates to:
  /// **'ثبّته أعلى الرئيسية'**
  String get postPin;

  /// No description provided for @postUnpin.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ التثبيت'**
  String get postUnpin;

  /// No description provided for @postShare.
  ///
  /// In ar, this message translates to:
  /// **'إرسال إلى محادثة'**
  String get postShare;

  /// No description provided for @postShared.
  ///
  /// In ar, this message translates to:
  /// **'أُرسل المنشور'**
  String get postShared;

  /// No description provided for @postVideo.
  ///
  /// In ar, this message translates to:
  /// **'فيديو من نسخة سابقة. احفظه لتشاهده.'**
  String get postVideo;

  /// No description provided for @showMore.
  ///
  /// In ar, this message translates to:
  /// **'اعرض النص كاملًا'**
  String get showMore;

  /// No description provided for @imageOf.
  ///
  /// In ar, this message translates to:
  /// **'صورة {n} من {total}'**
  String imageOf(int n, int total);

  /// No description provided for @imageFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الصورة'**
  String get imageFailed;

  /// No description provided for @report.
  ///
  /// In ar, this message translates to:
  /// **'إبلاغ'**
  String get report;

  /// No description provided for @commentsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التعليقات'**
  String get commentsTitle;

  /// No description provided for @commentsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا تعليقات بعد'**
  String get commentsEmptyTitle;

  /// No description provided for @commentsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أول تعليق على هذا المنشور.'**
  String get commentsEmptyBody;

  /// No description provided for @commentHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب تعليقًا…'**
  String get commentHint;

  /// No description provided for @commentReply.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get commentReply;

  /// No description provided for @commentReplyTo.
  ///
  /// In ar, this message translates to:
  /// **'رد على {name}'**
  String commentReplyTo(String name);

  /// No description provided for @commentDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف التعليق؟'**
  String get commentDeleteTitle;

  /// No description provided for @savedTitle.
  ///
  /// In ar, this message translates to:
  /// **'المحفوظات'**
  String get savedTitle;

  /// No description provided for @savedEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا محفوظات'**
  String get savedEmptyTitle;

  /// No description provided for @savedEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'اضغط «حفظ» تحت أي منشور فتجده هنا.'**
  String get savedEmptyBody;

  /// No description provided for @loadMore.
  ///
  /// In ar, this message translates to:
  /// **'اعرض منشورات أقدم'**
  String get loadMore;

  /// No description provided for @reactHeart.
  ///
  /// In ar, this message translates to:
  /// **'أحببته'**
  String get reactHeart;

  /// No description provided for @reactLike.
  ///
  /// In ar, this message translates to:
  /// **'موافق'**
  String get reactLike;

  /// No description provided for @reactLaugh.
  ///
  /// In ar, this message translates to:
  /// **'أضحكني'**
  String get reactLaugh;

  /// No description provided for @reactWow.
  ///
  /// In ar, this message translates to:
  /// **'أدهشني'**
  String get reactWow;

  /// No description provided for @reactSad.
  ///
  /// In ar, this message translates to:
  /// **'أحزنني'**
  String get reactSad;

  /// No description provided for @reactFire.
  ///
  /// In ar, this message translates to:
  /// **'رائع'**
  String get reactFire;

  /// No description provided for @reactPick.
  ///
  /// In ar, this message translates to:
  /// **'اختر تفاعلًا'**
  String get reactPick;

  /// No description provided for @reportTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن {what}'**
  String reportTitle(String what);

  /// No description provided for @reportPost.
  ///
  /// In ar, this message translates to:
  /// **'منشور'**
  String get reportPost;

  /// No description provided for @reportComment.
  ///
  /// In ar, this message translates to:
  /// **'تعليق'**
  String get reportComment;

  /// No description provided for @reportStory.
  ///
  /// In ar, this message translates to:
  /// **'قصة'**
  String get reportStory;

  /// No description provided for @reportMessage.
  ///
  /// In ar, this message translates to:
  /// **'رسالة'**
  String get reportMessage;

  /// No description provided for @reportUser.
  ///
  /// In ar, this message translates to:
  /// **'عضو'**
  String get reportUser;

  /// No description provided for @reasonAbuse.
  ///
  /// In ar, this message translates to:
  /// **'إساءة أو تنمّر'**
  String get reasonAbuse;

  /// No description provided for @reasonPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'انتهاك خصوصية'**
  String get reasonPrivacy;

  /// No description provided for @reasonInappropriate.
  ///
  /// In ar, this message translates to:
  /// **'محتوى غير لائق'**
  String get reasonInappropriate;

  /// No description provided for @reasonSpam.
  ///
  /// In ar, this message translates to:
  /// **'إزعاج متكرر'**
  String get reasonSpam;

  /// No description provided for @reasonOther.
  ///
  /// In ar, this message translates to:
  /// **'سبب آخر'**
  String get reasonOther;

  /// No description provided for @reportNote.
  ///
  /// In ar, this message translates to:
  /// **'توضيح (اختياري)'**
  String get reportNote;

  /// No description provided for @reportPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يصل إلى المدير اسمك وجزء من النص. لا يعرف الطرف الآخر من أبلغ.'**
  String get reportPrivacy;

  /// No description provided for @reportSend.
  ///
  /// In ar, this message translates to:
  /// **'أرسل البلاغ'**
  String get reportSend;

  /// No description provided for @reportDone.
  ///
  /// In ar, this message translates to:
  /// **'وصل بلاغك إلى المدير'**
  String get reportDone;

  /// No description provided for @storyCompose.
  ///
  /// In ar, this message translates to:
  /// **'قصة جديدة'**
  String get storyCompose;

  /// No description provided for @storyHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب قصتك…'**
  String get storyHint;

  /// No description provided for @storyPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get storyPhoto;

  /// No description provided for @storyCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get storyCamera;

  /// No description provided for @storyRemovePhoto.
  ///
  /// In ar, this message translates to:
  /// **'احذف الصورة'**
  String get storyRemovePhoto;

  /// No description provided for @storyPublish.
  ///
  /// In ar, this message translates to:
  /// **'انشر القصة'**
  String get storyPublish;

  /// No description provided for @storyPublished.
  ///
  /// In ar, this message translates to:
  /// **'نُشرت قصتك، وتنطفئ بعد 24 ساعة'**
  String get storyPublished;

  /// No description provided for @storyBackground.
  ///
  /// In ar, this message translates to:
  /// **'خلفية {n}'**
  String storyBackground(int n);

  /// No description provided for @storyAudience.
  ///
  /// In ar, this message translates to:
  /// **'يراها كل من في الكهف، ما عدا من أخفيت عنهم قصصك ومن حظرتهم.'**
  String get storyAudience;

  /// No description provided for @storiesEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الجدار مظلم اليوم'**
  String get storiesEmptyTitle;

  /// No description provided for @storiesEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'لا قصص بعد. أشعل أول ضوء.'**
  String get storiesEmptyBody;

  /// No description provided for @storyReplyHint.
  ///
  /// In ar, this message translates to:
  /// **'رد على {name}…'**
  String storyReplyHint(String name);

  /// No description provided for @storyReplied.
  ///
  /// In ar, this message translates to:
  /// **'وصل ردك إلى محادثتكما'**
  String get storyReplied;

  /// No description provided for @storyViews.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{لم يشاهدها أحد بعد} =1{شاهدها شخص واحد} =2{شاهدها شخصان} few{شاهدها {n} أشخاص} many{شاهدها {n} شخصًا} other{شاهدها {n} شخص}}'**
  String storyViews(int n);

  /// No description provided for @storyDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف القصة؟'**
  String get storyDeleteTitle;

  /// No description provided for @storyDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'تختفي عند الجميع الآن.'**
  String get storyDeleteBody;

  /// No description provided for @storyMute.
  ///
  /// In ar, this message translates to:
  /// **'كتم القصص'**
  String get storyMute;

  /// No description provided for @storyMuted.
  ///
  /// In ar, this message translates to:
  /// **'كُتمت قصص {name}'**
  String storyMuted(String name);

  /// No description provided for @storyNext.
  ///
  /// In ar, this message translates to:
  /// **'القصة التالية'**
  String get storyNext;

  /// No description provided for @storyPrevious.
  ///
  /// In ar, this message translates to:
  /// **'القصة السابقة'**
  String get storyPrevious;

  /// No description provided for @storyArchive.
  ///
  /// In ar, this message translates to:
  /// **'أرشيف قصصي'**
  String get storyArchive;

  /// No description provided for @storyArchiveEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأرشيف فارغ'**
  String get storyArchiveEmptyTitle;

  /// No description provided for @storyArchiveEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'تنتقل قصصك إلى هنا بعد أن تنطفئ، ولا يراها غيرك.'**
  String get storyArchiveEmptyBody;

  /// No description provided for @exploreTitle.
  ///
  /// In ar, this message translates to:
  /// **'استكشاف'**
  String get exploreTitle;

  /// No description provided for @exploreHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن عضو أو منشور'**
  String get exploreHint;

  /// No description provided for @exploreMembers.
  ///
  /// In ar, this message translates to:
  /// **'الأعضاء'**
  String get exploreMembers;

  /// No description provided for @exploreOnline.
  ///
  /// In ar, this message translates to:
  /// **'هنا الآن'**
  String get exploreOnline;

  /// No description provided for @explorePosts.
  ///
  /// In ar, this message translates to:
  /// **'المنشورات'**
  String get explorePosts;

  /// No description provided for @exploreEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا نتائج'**
  String get exploreEmptyTitle;

  /// No description provided for @exploreEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'لا عضو ولا منشور يطابق «{q}». يشمل البحث آخر {n} منشورًا.'**
  String exploreEmptyBody(String q, int n);

  /// No description provided for @exploreAloneTitle.
  ///
  /// In ar, this message translates to:
  /// **'أنت أول من دخل'**
  String get exploreAloneTitle;

  /// No description provided for @exploreAloneBody.
  ///
  /// In ar, this message translates to:
  /// **'حين يدخل أصدقاؤك الكهف تجدهم هنا.'**
  String get exploreAloneBody;

  /// No description provided for @seenAt.
  ///
  /// In ar, this message translates to:
  /// **'آخر ظهور {when}'**
  String seenAt(String when);

  /// No description provided for @seenHidden.
  ///
  /// In ar, this message translates to:
  /// **'آخر ظهور مخفي'**
  String get seenHidden;

  /// No description provided for @timeNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get timeNow;

  /// No description provided for @timeMinutes.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{قبل دقيقة} =2{قبل دقيقتين} few{قبل {n} دقائق} many{قبل {n} دقيقة} other{قبل {n} دقيقة}}'**
  String timeMinutes(int n);

  /// No description provided for @timeHours.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{قبل ساعة} =2{قبل ساعتين} few{قبل {n} ساعات} many{قبل {n} ساعة} other{قبل {n} ساعة}}'**
  String timeHours(int n);

  /// No description provided for @timeDays.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =2{قبل يومين} few{قبل {n} أيام} many{قبل {n} يومًا} other{قبل {n} يوم}}'**
  String timeDays(int n);

  /// No description provided for @yesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get yesterday;

  /// No description provided for @yesterdayAt.
  ///
  /// In ar, this message translates to:
  /// **'أمس {time}'**
  String yesterdayAt(String time);

  /// No description provided for @memberFallback.
  ///
  /// In ar, this message translates to:
  /// **'عضو'**
  String get memberFallback;

  /// No description provided for @meTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get meTitle;

  /// No description provided for @meEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الملف'**
  String get meEdit;

  /// No description provided for @meSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get meSettings;

  /// No description provided for @meSaved.
  ///
  /// In ar, this message translates to:
  /// **'المحفوظات'**
  String get meSaved;

  /// No description provided for @meAdmin.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الدائرة'**
  String get meAdmin;

  /// No description provided for @meNearby.
  ///
  /// In ar, this message translates to:
  /// **'قريب بلا نت'**
  String get meNearby;

  /// No description provided for @mePosts.
  ///
  /// In ar, this message translates to:
  /// **'منشوراتي'**
  String get mePosts;

  /// No description provided for @mePostsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم تنشر بعد'**
  String get mePostsEmptyTitle;

  /// No description provided for @mePostsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'ما تنشره يجتمع هنا.'**
  String get mePostsEmptyBody;

  /// No description provided for @friendPostsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا منشورات تراها'**
  String get friendPostsEmptyTitle;

  /// No description provided for @friendPostsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'ما يُشارَك معك من {name} تجده هنا.'**
  String friendPostsEmptyBody(String name);

  /// No description provided for @profileBio.
  ///
  /// In ar, this message translates to:
  /// **'نبذة'**
  String get profileBio;

  /// No description provided for @profileBioHint.
  ///
  /// In ar, this message translates to:
  /// **'سطر يعرّف أصدقاءك بك'**
  String get profileBioHint;

  /// No description provided for @profilePhoto.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الصورة'**
  String get profilePhoto;

  /// No description provided for @profileSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ ملفك'**
  String get profileSaved;

  /// No description provided for @blockAction.
  ///
  /// In ar, this message translates to:
  /// **'حظر'**
  String get blockAction;

  /// No description provided for @unblockAction.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الحظر'**
  String get unblockAction;

  /// No description provided for @blockTitle.
  ///
  /// In ar, this message translates to:
  /// **'حظر {name}؟'**
  String blockTitle(String name);

  /// No description provided for @blockBody.
  ///
  /// In ar, this message translates to:
  /// **'لن تصلك من هذا الحساب رسائل ولا مكالمات، ولن ترى ما يُنشر منه. لا يصل إشعار بذلك.'**
  String get blockBody;

  /// No description provided for @blockedNote.
  ///
  /// In ar, this message translates to:
  /// **'حظرت هذا العضو، فلا رسائل ولا مكالمات بينكما.'**
  String get blockedNote;

  /// No description provided for @muteAction.
  ///
  /// In ar, this message translates to:
  /// **'كتم الإشعارات'**
  String get muteAction;

  /// No description provided for @unmuteAction.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الكتم'**
  String get unmuteAction;

  /// No description provided for @closeAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المقربين'**
  String get closeAdd;

  /// No description provided for @closeRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المقربين'**
  String get closeRemove;

  /// No description provided for @chatsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا محادثات بعد'**
  String get chatsEmptyTitle;

  /// No description provided for @chatsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'اختر صديقًا وابدأ الكلام.'**
  String get chatsEmptyBody;

  /// No description provided for @chatsEmptyAction.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ محادثة'**
  String get chatsEmptyAction;

  /// No description provided for @chatsNoResult.
  ///
  /// In ar, this message translates to:
  /// **'لا محادثة تطابق «{q}»'**
  String chatsNoResult(String q);

  /// No description provided for @chatsErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب محادثاتك'**
  String get chatsErrorTitle;

  /// No description provided for @chatStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الكلام'**
  String get chatStart;

  /// No description provided for @chatYou.
  ///
  /// In ar, this message translates to:
  /// **'أنت: {text}'**
  String chatYou(String text);

  /// No description provided for @chatPin.
  ///
  /// In ar, this message translates to:
  /// **'ثبّتها أعلى القائمة'**
  String get chatPin;

  /// No description provided for @chatUnpin.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ تثبيتها'**
  String get chatUnpin;

  /// No description provided for @chatMute.
  ///
  /// In ar, this message translates to:
  /// **'اكتم إشعاراتها'**
  String get chatMute;

  /// No description provided for @chatUnmute.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ كتمها'**
  String get chatUnmute;

  /// No description provided for @chatPinned.
  ///
  /// In ar, this message translates to:
  /// **'مثبتة'**
  String get chatPinned;

  /// No description provided for @chatMuted.
  ///
  /// In ar, this message translates to:
  /// **'مكتومة'**
  String get chatMuted;

  /// No description provided for @joinGroup.
  ///
  /// In ar, this message translates to:
  /// **'انضم برمز'**
  String get joinGroup;

  /// No description provided for @joinTitle.
  ///
  /// In ar, this message translates to:
  /// **'الانضمام إلى مجموعة'**
  String get joinTitle;

  /// No description provided for @joinHint.
  ///
  /// In ar, this message translates to:
  /// **'الصق رمز المجموعة'**
  String get joinHint;

  /// No description provided for @joinAction.
  ///
  /// In ar, this message translates to:
  /// **'انضم'**
  String get joinAction;

  /// No description provided for @newChatTitle.
  ///
  /// In ar, this message translates to:
  /// **'محادثة جديدة'**
  String get newChatTitle;

  /// No description provided for @newChatEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا أحد لتراسله بعد'**
  String get newChatEmptyTitle;

  /// No description provided for @newChatEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'تظهر هنا أسماء الأعضاء الذين وافق عليهم المدير.'**
  String get newChatEmptyBody;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'قل مرحبًا'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يقرأ هذه المحادثة إلا أعضاؤها.'**
  String get chatEmptyBody;

  /// No description provided for @chatErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب الرسائل'**
  String get chatErrorTitle;

  /// No description provided for @messageDeleted.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت الرسالة'**
  String get messageDeleted;

  /// No description provided for @messageEdited.
  ///
  /// In ar, this message translates to:
  /// **'معدّلة'**
  String get messageEdited;

  /// No description provided for @messageDelivered.
  ///
  /// In ar, this message translates to:
  /// **'وصلت'**
  String get messageDelivered;

  /// No description provided for @messageFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم تُرسل. اضغط للخيارات.'**
  String get messageFailed;

  /// No description provided for @messageRetry.
  ///
  /// In ar, this message translates to:
  /// **'أعد الإرسال'**
  String get messageRetry;

  /// No description provided for @messageDiscard.
  ///
  /// In ar, this message translates to:
  /// **'احذفها من هذا الهاتف'**
  String get messageDiscard;

  /// No description provided for @messageReply.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get messageReply;

  /// No description provided for @messageCopy.
  ///
  /// In ar, this message translates to:
  /// **'انسخ النص'**
  String get messageCopy;

  /// No description provided for @messagePin.
  ///
  /// In ar, this message translates to:
  /// **'ثبّتها'**
  String get messagePin;

  /// No description provided for @messageUnpin.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ التثبيت'**
  String get messageUnpin;

  /// No description provided for @messageDeleteAll.
  ///
  /// In ar, this message translates to:
  /// **'احذفها للجميع'**
  String get messageDeleteAll;

  /// No description provided for @messageDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الرسالة للجميع؟'**
  String get messageDeleteTitle;

  /// No description provided for @messageDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'يُمحى محتواها عند كل الأطراف.'**
  String get messageDeleteBody;

  /// No description provided for @messageEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الرسالة'**
  String get messageEditTitle;

  /// No description provided for @messagePinnedBar.
  ///
  /// In ar, this message translates to:
  /// **'رسالة مثبتة'**
  String get messagePinnedBar;

  /// No description provided for @messageTooOld.
  ///
  /// In ar, this message translates to:
  /// **'الرسالة أقدم من آخر {n} رسالة'**
  String messageTooOld(int n);

  /// No description provided for @messageJump.
  ///
  /// In ar, this message translates to:
  /// **'إلى أحدث رسالة'**
  String get messageJump;

  /// No description provided for @replyingTo.
  ///
  /// In ar, this message translates to:
  /// **'رد على {name}'**
  String replyingTo(String name);

  /// No description provided for @replyCancel.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الرد'**
  String get replyCancel;

  /// No description provided for @attachPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get attachPhoto;

  /// No description provided for @attachCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get attachCamera;

  /// No description provided for @attachVideo.
  ///
  /// In ar, this message translates to:
  /// **'فيديو قصير'**
  String get attachVideo;

  /// No description provided for @attachFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف'**
  String get attachFile;

  /// No description provided for @attachLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقعي'**
  String get attachLocation;

  /// No description provided for @attachLimit.
  ///
  /// In ar, this message translates to:
  /// **'أقصى حجم للفيديو أو الملف 500 كيلوبايت، لأن التخزين مجاني.'**
  String get attachLimit;

  /// No description provided for @kindImage.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get kindImage;

  /// No description provided for @kindVoice.
  ///
  /// In ar, this message translates to:
  /// **'رسالة صوتية'**
  String get kindVoice;

  /// No description provided for @kindVideo.
  ///
  /// In ar, this message translates to:
  /// **'فيديو'**
  String get kindVideo;

  /// No description provided for @kindFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف'**
  String get kindFile;

  /// No description provided for @kindLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقع'**
  String get kindLocation;

  /// No description provided for @kindPost.
  ///
  /// In ar, this message translates to:
  /// **'منشور'**
  String get kindPost;

  /// No description provided for @openMap.
  ///
  /// In ar, this message translates to:
  /// **'افتح في الخرائط'**
  String get openMap;

  /// No description provided for @saveFile.
  ///
  /// In ar, this message translates to:
  /// **'احفظه على هاتفك'**
  String get saveFile;

  /// No description provided for @fileSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ الملف'**
  String get fileSaved;

  /// No description provided for @openPost.
  ///
  /// In ar, this message translates to:
  /// **'افتح المنشور'**
  String get openPost;

  /// No description provided for @recording.
  ///
  /// In ar, this message translates to:
  /// **'يسجّل {time}'**
  String recording(String time);

  /// No description provided for @recordCancel.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ التسجيل'**
  String get recordCancel;

  /// No description provided for @recordSend.
  ///
  /// In ar, this message translates to:
  /// **'أرسل التسجيل'**
  String get recordSend;

  /// No description provided for @stopVoice.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get stopVoice;

  /// No description provided for @chatSearch.
  ///
  /// In ar, this message translates to:
  /// **'بحث في المحادثة'**
  String get chatSearch;

  /// No description provided for @chatSearchNote.
  ///
  /// In ar, this message translates to:
  /// **'يشمل البحث آخر {n} رسالة.'**
  String chatSearchNote(int n);

  /// No description provided for @chatSearchEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا رسالة تطابق «{q}»'**
  String chatSearchEmpty(String q);

  /// No description provided for @blockedComposer.
  ///
  /// In ar, this message translates to:
  /// **'حظرت هذا العضو. ألغِ الحظر من ملفه لتراسله.'**
  String get blockedComposer;

  /// No description provided for @groupNew.
  ///
  /// In ar, this message translates to:
  /// **'مجموعة جديدة'**
  String get groupNew;

  /// No description provided for @groupName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المجموعة'**
  String get groupName;

  /// No description provided for @groupMembers.
  ///
  /// In ar, this message translates to:
  /// **'الأعضاء'**
  String get groupMembers;

  /// No description provided for @groupPick.
  ///
  /// In ar, this message translates to:
  /// **'اختر عضوًا واحدًا على الأقل'**
  String get groupPick;

  /// No description provided for @groupCreate.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ المجموعة'**
  String get groupCreate;

  /// No description provided for @groupInfo.
  ///
  /// In ar, this message translates to:
  /// **'المجموعة'**
  String get groupInfo;

  /// No description provided for @groupRename.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الاسم'**
  String get groupRename;

  /// No description provided for @groupPhoto.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الصورة'**
  String get groupPhoto;

  /// No description provided for @groupAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف أعضاء'**
  String get groupAdd;

  /// No description provided for @groupAdminBadge.
  ///
  /// In ar, this message translates to:
  /// **'مشرف'**
  String get groupAdminBadge;

  /// No description provided for @groupPromote.
  ///
  /// In ar, this message translates to:
  /// **'تعيين للإشراف'**
  String get groupPromote;

  /// No description provided for @groupDemote.
  ///
  /// In ar, this message translates to:
  /// **'إزالة الإشراف'**
  String get groupDemote;

  /// No description provided for @groupRemove.
  ///
  /// In ar, this message translates to:
  /// **'إخراج من المجموعة'**
  String get groupRemove;

  /// No description provided for @groupRemoveTitle.
  ///
  /// In ar, this message translates to:
  /// **'إخراج {name}؟'**
  String groupRemoveTitle(String name);

  /// No description provided for @groupRemoveBody.
  ///
  /// In ar, this message translates to:
  /// **'لا عودة برمز بعد الإخراج، بل بإضافة من مشرف فقط.'**
  String get groupRemoveBody;

  /// No description provided for @groupLeave.
  ///
  /// In ar, this message translates to:
  /// **'غادر المجموعة'**
  String get groupLeave;

  /// No description provided for @groupLeaveTitle.
  ///
  /// In ar, this message translates to:
  /// **'مغادرة المجموعة؟'**
  String get groupLeaveTitle;

  /// No description provided for @groupLeaveBody.
  ///
  /// In ar, this message translates to:
  /// **'لن تصلك رسائلها بعد الآن.'**
  String get groupLeaveBody;

  /// No description provided for @groupInvite.
  ///
  /// In ar, this message translates to:
  /// **'رمز الانضمام'**
  String get groupInvite;

  /// No description provided for @groupInviteNone.
  ///
  /// In ar, this message translates to:
  /// **'لا رمز فعّال'**
  String get groupInviteNone;

  /// No description provided for @groupInviteNote.
  ///
  /// In ar, this message translates to:
  /// **'صالح أسبوعًا. الرمز الجديد يلغي القديم.'**
  String get groupInviteNote;

  /// No description provided for @groupInviteNew.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ رمزًا'**
  String get groupInviteNew;

  /// No description provided for @groupInviteRevoke.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الرمز'**
  String get groupInviteRevoke;

  /// No description provided for @groupLog.
  ///
  /// In ar, this message translates to:
  /// **'سجل التغييرات'**
  String get groupLog;

  /// No description provided for @groupCallNote.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات بين شخصين فقط. الجماعية تحتاج خادمًا مدفوعًا.'**
  String get groupCallNote;

  /// No description provided for @membersCount.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{لا أعضاء} =1{عضو واحد} =2{عضوان} few{{n} أعضاء} many{{n} عضوًا} other{{n} عضو}}'**
  String membersCount(int n);

  /// No description provided for @logRename.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: تغيير الاسم إلى «{target}»'**
  String logRename(String actor, String target);

  /// No description provided for @logAvatar.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: تغيير صورة المجموعة'**
  String logAvatar(String actor);

  /// No description provided for @logAdd.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إضافة {target}'**
  String logAdd(String actor, String target);

  /// No description provided for @logRemove.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إخراج {target}'**
  String logRemove(String actor, String target);

  /// No description provided for @logPromote.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: تعيين {target} للإشراف'**
  String logPromote(String actor, String target);

  /// No description provided for @logDemote.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إزالة إشراف {target}'**
  String logDemote(String actor, String target);

  /// No description provided for @logLeave.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: مغادرة المجموعة'**
  String logLeave(String actor);

  /// No description provided for @logJoin.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: انضمام برمز'**
  String logJoin(String actor);

  /// No description provided for @callsTitle.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات'**
  String get callsTitle;

  /// No description provided for @callsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا مكالمات بعد'**
  String get callsEmptyTitle;

  /// No description provided for @callsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'افتح ملف صديق واختر مكالمة صوتية أو فيديو.'**
  String get callsEmptyBody;

  /// No description provided for @callsEmptyAction.
  ///
  /// In ar, this message translates to:
  /// **'اختر صديقًا'**
  String get callsEmptyAction;

  /// No description provided for @callsLimits.
  ///
  /// In ar, this message translates to:
  /// **'يرنّ الهاتف والتطبيق مفتوح فقط، وبعض الشبكات تمنع الاتصال المباشر.'**
  String get callsLimits;

  /// No description provided for @callStarting.
  ///
  /// In ar, this message translates to:
  /// **'نبدأ الاتصال…'**
  String get callStarting;

  /// No description provided for @callConnecting.
  ///
  /// In ar, this message translates to:
  /// **'يتصل الهاتفان…'**
  String get callConnecting;

  /// No description provided for @callRestoring.
  ///
  /// In ar, this message translates to:
  /// **'انقطع الصوت، نستعيده…'**
  String get callRestoring;

  /// No description provided for @callIncomingVoice.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة صوتية واردة'**
  String get callIncomingVoice;

  /// No description provided for @callIncomingVideo.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة فيديو واردة'**
  String get callIncomingVideo;

  /// No description provided for @callAccept.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get callAccept;

  /// No description provided for @callReject.
  ///
  /// In ar, this message translates to:
  /// **'ارفض'**
  String get callReject;

  /// No description provided for @callRejected.
  ///
  /// In ar, this message translates to:
  /// **'رُفضت المكالمة'**
  String get callRejected;

  /// No description provided for @callEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المكالمة'**
  String get callEnded;

  /// No description provided for @callMissed.
  ///
  /// In ar, this message translates to:
  /// **'لم يُرد عليها'**
  String get callMissed;

  /// No description provided for @callNoPath.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال المباشر بين الشبكتين. جرّب شبكة أخرى.'**
  String get callNoPath;

  /// No description provided for @callDropped.
  ///
  /// In ar, this message translates to:
  /// **'انقطع الاتصال'**
  String get callDropped;

  /// No description provided for @callUnmute.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الكتم'**
  String get callUnmute;

  /// No description provided for @callLogOut.
  ///
  /// In ar, this message translates to:
  /// **'صادرة'**
  String get callLogOut;

  /// No description provided for @callLogIn.
  ///
  /// In ar, this message translates to:
  /// **'واردة'**
  String get callLogIn;

  /// No description provided for @callLogMissed.
  ///
  /// In ar, this message translates to:
  /// **'فائتة'**
  String get callLogMissed;

  /// No description provided for @callLogRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوضة'**
  String get callLogRejected;

  /// No description provided for @callAgain.
  ///
  /// In ar, this message translates to:
  /// **'اتصل'**
  String get callAgain;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا جديد'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'يظهر هنا من تفاعل معك أو علّق أو أشار إليك.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsNew.
  ///
  /// In ar, this message translates to:
  /// **'جديدة'**
  String get notificationsNew;

  /// No description provided for @notificationsOld.
  ///
  /// In ar, this message translates to:
  /// **'سابقة'**
  String get notificationsOld;

  /// No description provided for @notifyLike.
  ///
  /// In ar, this message translates to:
  /// **'تفاعل مع منشورك'**
  String get notifyLike;

  /// No description provided for @notifyComment.
  ///
  /// In ar, this message translates to:
  /// **'تعليق على منشورك'**
  String get notifyComment;

  /// No description provided for @notifyReply.
  ///
  /// In ar, this message translates to:
  /// **'رد على تعليقك'**
  String get notifyReply;

  /// No description provided for @notifyMention.
  ///
  /// In ar, this message translates to:
  /// **'إشارة إليك في منشور'**
  String get notifyMention;

  /// No description provided for @notifyMessages.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{رسالة جديدة} =2{رسالتان جديدتان} few{{n} رسائل جديدة} many{{n} رسالة جديدة} other{{n} رسالة جديدة}}'**
  String notifyMessages(int n);

  /// No description provided for @notifyStory.
  ///
  /// In ar, this message translates to:
  /// **'تفاعل مع قصتك'**
  String get notifyStory;

  /// No description provided for @notifyGroup.
  ///
  /// In ar, this message translates to:
  /// **'إضافتك إلى مجموعة'**
  String get notifyGroup;

  /// No description provided for @notifyCall.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة لك'**
  String get notifyCall;

  /// No description provided for @notificationsLimit.
  ///
  /// In ar, this message translates to:
  /// **'لا تصل الإشعارات والتطبيق مغلق: إرسالها يحتاج خادمًا.'**
  String get notificationsLimit;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @settingsLook.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get settingsLook;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'كالهاتف'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'نهار'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'ليل'**
  String get themeDark;

  /// No description provided for @reduceMotion.
  ///
  /// In ar, this message translates to:
  /// **'تقليل الحركة'**
  String get reduceMotion;

  /// No description provided for @reduceMotionNote.
  ///
  /// In ar, this message translates to:
  /// **'يوقف كل حركة في التطبيق'**
  String get reduceMotionNote;

  /// No description provided for @settingsPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية'**
  String get settingsPrivacy;

  /// No description provided for @hidePresence.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء ظهوري'**
  String get hidePresence;

  /// No description provided for @hidePresenceNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يعرف أحد متى كنت هنا'**
  String get hidePresenceNote;

  /// No description provided for @closeList.
  ///
  /// In ar, this message translates to:
  /// **'الأصدقاء المقربون'**
  String get closeList;

  /// No description provided for @hiddenList.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء قصصي عن'**
  String get hiddenList;

  /// No description provided for @storyMutedList.
  ///
  /// In ar, this message translates to:
  /// **'قصص كتمتها'**
  String get storyMutedList;

  /// No description provided for @blockedList.
  ///
  /// In ar, this message translates to:
  /// **'المحظورون'**
  String get blockedList;

  /// No description provided for @mutedList.
  ///
  /// In ar, this message translates to:
  /// **'من كتمت إشعاراتهم'**
  String get mutedList;

  /// No description provided for @listCount.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{لا أحد} =1{شخص واحد} =2{شخصان} few{{n} أشخاص} many{{n} شخصًا} other{{n} شخص}}'**
  String listCount(int n);

  /// No description provided for @settingsNotify.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات التي تراها'**
  String get settingsNotify;

  /// No description provided for @notifKindSocial.
  ///
  /// In ar, this message translates to:
  /// **'التفاعلات والتعليقات'**
  String get notifKindSocial;

  /// No description provided for @notifKindMessages.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get notifKindMessages;

  /// No description provided for @notifKindStories.
  ///
  /// In ar, this message translates to:
  /// **'القصص'**
  String get notifKindStories;

  /// No description provided for @notifKindCalls.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات'**
  String get notifKindCalls;

  /// No description provided for @settingsAccount.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get settingsAccount;

  /// No description provided for @changePassword.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePassword;

  /// No description provided for @passwordCurrent.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get passwordCurrent;

  /// No description provided for @passwordNew.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get passwordNew;

  /// No description provided for @passwordChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت كلمة المرور'**
  String get passwordChanged;

  /// No description provided for @passwordGoogle.
  ///
  /// In ar, this message translates to:
  /// **'تدخل بحساب Google، فلا كلمة مرور هنا'**
  String get passwordGoogle;

  /// No description provided for @signOutAll.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج من كل الأجهزة'**
  String get signOutAll;

  /// No description provided for @signOutAllBody.
  ///
  /// In ar, this message translates to:
  /// **'تتوقف كل الأجهزة عن القراءة فورًا، ومنها هذا الهاتف.'**
  String get signOutAllBody;

  /// No description provided for @signOutTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج؟'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In ar, this message translates to:
  /// **'تبقى بياناتك محفوظة، وتدخل متى شئت.'**
  String get signOutBody;

  /// No description provided for @deleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get deleteAccount;

  /// No description provided for @deleteAccountBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يحذف التطبيق الحساب وحده: منشوراتك ورسائلك في أماكن كثيرة، وحذف ناقص أسوأ من عدمه. راسلنا من بريد حسابك فيحذفه المدير يدويًا.'**
  String get deleteAccountBody;

  /// No description provided for @settingsAbout.
  ///
  /// In ar, this message translates to:
  /// **'عن الكهف'**
  String get settingsAbout;

  /// No description provided for @aboutBody.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق خاص لدائرة أصدقاء. لا إعلانات ولا متابعة ولا حسابات عامة.'**
  String get aboutBody;

  /// No description provided for @version.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار {v}'**
  String version(String v);

  /// No description provided for @supportEmail.
  ///
  /// In ar, this message translates to:
  /// **'بريد الدعم'**
  String get supportEmail;

  /// No description provided for @pickSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم'**
  String get pickSearch;

  /// No description provided for @pickDone.
  ///
  /// In ar, this message translates to:
  /// **'تم ({n})'**
  String pickDone(int n);

  /// No description provided for @pickEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا أحد هنا بعد'**
  String get pickEmptyTitle;

  /// No description provided for @pickEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'يظهر هنا الأعضاء المعتمدون.'**
  String get pickEmptyBody;

  /// No description provided for @nearbyTitle.
  ///
  /// In ar, this message translates to:
  /// **'قريب بلا نت'**
  String get nearbyTitle;

  /// No description provided for @nearbyLead.
  ///
  /// In ar, this message translates to:
  /// **'رسائل بين هاتفين قريبين، بلا إنترنت.'**
  String get nearbyLead;

  /// No description provided for @nearbyUntested.
  ///
  /// In ar, this message translates to:
  /// **'ميزة تجريبية: لم تُجرَّب بعد على هاتفين حقيقيين.'**
  String get nearbyUntested;

  /// No description provided for @nearbyPermission.
  ///
  /// In ar, this message translates to:
  /// **'يطلب أندرويد إذن البلوتوث والأجهزة القريبة، وفي الهواتف الأقدم إذن الموقع. نستعملها لإيجاد هاتف صديقك فقط.'**
  String get nearbyPermission;

  /// No description provided for @nearbyShow.
  ///
  /// In ar, this message translates to:
  /// **'أظهر هاتفي'**
  String get nearbyShow;

  /// No description provided for @nearbyShowing.
  ///
  /// In ar, this message translates to:
  /// **'هاتفك ظاهر، انتظر صديقك'**
  String get nearbyShowing;

  /// No description provided for @nearbyFind.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن صديق'**
  String get nearbyFind;

  /// No description provided for @nearbyFinding.
  ///
  /// In ar, this message translates to:
  /// **'نبحث حولك…'**
  String get nearbyFinding;

  /// No description provided for @nearbyFound.
  ///
  /// In ar, this message translates to:
  /// **'هواتف قريبة'**
  String get nearbyFound;

  /// No description provided for @nearbyConnect.
  ///
  /// In ar, this message translates to:
  /// **'اتصل'**
  String get nearbyConnect;

  /// No description provided for @nearbyVerifyTitle.
  ///
  /// In ar, this message translates to:
  /// **'اتصال من {name}'**
  String nearbyVerifyTitle(String name);

  /// No description provided for @nearbyVerifyBody.
  ///
  /// In ar, this message translates to:
  /// **'تأكدا أن هذا الرمز نفسه على الهاتفين:'**
  String get nearbyVerifyBody;

  /// No description provided for @nearbyAccept.
  ///
  /// In ar, this message translates to:
  /// **'الرمز مطابق'**
  String get nearbyAccept;

  /// No description provided for @nearbyConnected.
  ///
  /// In ar, this message translates to:
  /// **'متصلان بلا إنترنت'**
  String get nearbyConnected;

  /// No description provided for @nearbyLost.
  ///
  /// In ar, this message translates to:
  /// **'انقطع الاتصال القريب'**
  String get nearbyLost;

  /// No description provided for @nearbyRefused.
  ///
  /// In ar, this message translates to:
  /// **'لم يكتمل الاتصال'**
  String get nearbyRefused;

  /// No description provided for @nearbyHint.
  ///
  /// In ar, this message translates to:
  /// **'رسالة بلا إنترنت…'**
  String get nearbyHint;

  /// No description provided for @nearbyNotSaved.
  ///
  /// In ar, this message translates to:
  /// **'لا تُحفظ هذه الرسائل: تختفي بإغلاق الشاشة.'**
  String get nearbyNotSaved;

  /// No description provided for @nearbyStop.
  ///
  /// In ar, this message translates to:
  /// **'أوقف'**
  String get nearbyStop;

  /// No description provided for @adminMembersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا أعضاء بعد'**
  String get adminMembersEmpty;

  /// No description provided for @adminReportsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا بلاغات مفتوحة'**
  String get adminReportsEmptyTitle;

  /// No description provided for @adminReportsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'حين يبلّغ عضو عن محتوى يظهر هنا مع سببه.'**
  String get adminReportsEmptyBody;

  /// No description provided for @adminInvitesEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا دعوات بعد'**
  String get adminInvitesEmptyTitle;

  /// No description provided for @adminInvitesEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ رمزًا وأرسله إلى صديقك فيدخل فورًا.'**
  String get adminInvitesEmptyBody;

  /// No description provided for @adminLogEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'السجل فارغ'**
  String get adminLogEmptyTitle;

  /// No description provided for @adminLogEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'يُسجَّل هنا كل قرار إداري، ولا يمكن تعديله.'**
  String get adminLogEmptyBody;

  /// No description provided for @adminNoEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد غير متاح'**
  String get adminNoEmail;

  /// No description provided for @adminApproveTitle.
  ///
  /// In ar, this message translates to:
  /// **'قبول {name}؟'**
  String adminApproveTitle(String name);

  /// No description provided for @adminApproveBody.
  ///
  /// In ar, this message translates to:
  /// **'يدخل الكهف فورًا ويرى المنشورات العامة.'**
  String get adminApproveBody;

  /// No description provided for @adminRejectTitle.
  ///
  /// In ar, this message translates to:
  /// **'رفض {name}؟'**
  String adminRejectTitle(String name);

  /// No description provided for @adminRejectBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يدخل، ويستطيع مراسلة الدعم.'**
  String get adminRejectBody;

  /// No description provided for @adminApproved.
  ///
  /// In ar, this message translates to:
  /// **'قُبل طلب {name}'**
  String adminApproved(String name);

  /// No description provided for @adminRejected.
  ///
  /// In ar, this message translates to:
  /// **'رُفض طلب {name}'**
  String adminRejected(String name);

  /// No description provided for @adminDone.
  ///
  /// In ar, this message translates to:
  /// **'نُفّذ القرار وسُجّل'**
  String get adminDone;

  /// No description provided for @adminYou.
  ///
  /// In ar, this message translates to:
  /// **'أنت'**
  String get adminYou;

  /// No description provided for @statusPending.
  ///
  /// In ar, this message translates to:
  /// **'معلّق'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In ar, this message translates to:
  /// **'معتمد'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get statusRejected;

  /// No description provided for @statusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get statusSuspended;

  /// No description provided for @statusBanned.
  ///
  /// In ar, this message translates to:
  /// **'محظور'**
  String get statusBanned;

  /// No description provided for @roleAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مدير'**
  String get roleAdmin;

  /// No description provided for @roleMember.
  ///
  /// In ar, this message translates to:
  /// **'عضو'**
  String get roleMember;

  /// No description provided for @actPromote.
  ///
  /// In ar, this message translates to:
  /// **'تعيين للإدارة'**
  String get actPromote;

  /// No description provided for @actDemote.
  ///
  /// In ar, this message translates to:
  /// **'إزالة الإدارة'**
  String get actDemote;

  /// No description provided for @actSuspend.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get actSuspend;

  /// No description provided for @actBan.
  ///
  /// In ar, this message translates to:
  /// **'حظر من الكهف'**
  String get actBan;

  /// No description provided for @actRestore.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إلى الكهف'**
  String get actRestore;

  /// No description provided for @actRevoke.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء الجلسات على كل الأجهزة'**
  String get actRevoke;

  /// No description provided for @actConfirm.
  ///
  /// In ar, this message translates to:
  /// **'{action}: {name}؟'**
  String actConfirm(String action, String name);

  /// No description provided for @actConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'يُسجَّل القرار باسمك في السجل.'**
  String get actConfirmBody;

  /// No description provided for @reportBy.
  ///
  /// In ar, this message translates to:
  /// **'بلاغ من {name}'**
  String reportBy(String name);

  /// No description provided for @reportAbout.
  ///
  /// In ar, this message translates to:
  /// **'عن {what} لـ{name}'**
  String reportAbout(String what, String name);

  /// No description provided for @reportRemove.
  ///
  /// In ar, this message translates to:
  /// **'احذف المحتوى'**
  String get reportRemove;

  /// No description provided for @reportDismiss.
  ///
  /// In ar, this message translates to:
  /// **'أغلق البلاغ'**
  String get reportDismiss;

  /// No description provided for @reportRemoveTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف المحتوى المبلَّغ عنه؟'**
  String get reportRemoveTitle;

  /// No description provided for @reportRemoveBody.
  ///
  /// In ar, this message translates to:
  /// **'يُحذف نهائيًا ويُسجَّل القرار.'**
  String get reportRemoveBody;

  /// No description provided for @reportUnverified.
  ///
  /// In ar, this message translates to:
  /// **'النص كما أرسله المبلّغ، ولم يتحقق منه الخادم.'**
  String get reportUnverified;

  /// No description provided for @inviteNew.
  ///
  /// In ar, this message translates to:
  /// **'دعوة جديدة'**
  String get inviteNew;

  /// No description provided for @inviteUses.
  ///
  /// In ar, this message translates to:
  /// **'كم شخصًا يدخل بها؟'**
  String get inviteUses;

  /// No description provided for @inviteExpiry.
  ///
  /// In ar, this message translates to:
  /// **'متى تنتهي؟'**
  String get inviteExpiry;

  /// No description provided for @inviteDay.
  ///
  /// In ar, this message translates to:
  /// **'بعد يوم'**
  String get inviteDay;

  /// No description provided for @inviteWeek.
  ///
  /// In ar, this message translates to:
  /// **'بعد أسبوع'**
  String get inviteWeek;

  /// No description provided for @inviteNever.
  ///
  /// In ar, this message translates to:
  /// **'لا تنتهي'**
  String get inviteNever;

  /// No description provided for @inviteCreate.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ الرمز'**
  String get inviteCreate;

  /// No description provided for @inviteUsed.
  ///
  /// In ar, this message translates to:
  /// **'استُعمل {n} من {total}'**
  String inviteUsed(int n, int total);

  /// No description provided for @inviteActive.
  ///
  /// In ar, this message translates to:
  /// **'فعّالة'**
  String get inviteActive;

  /// No description provided for @inviteEnded.
  ///
  /// In ar, this message translates to:
  /// **'منتهية'**
  String get inviteEnded;

  /// No description provided for @inviteRevoked.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get inviteRevoked;

  /// No description provided for @inviteFull.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت'**
  String get inviteFull;

  /// No description provided for @inviteRevoke.
  ///
  /// In ar, this message translates to:
  /// **'ألغِها'**
  String get inviteRevoke;

  /// No description provided for @inviteRevokeTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الدعوة {code}؟'**
  String inviteRevokeTitle(String code);

  /// No description provided for @inviteRevokeBody.
  ///
  /// In ar, this message translates to:
  /// **'لن يدخل بها أحد بعد الآن. من دخل يبقى.'**
  String get inviteRevokeBody;

  /// No description provided for @inviteShare.
  ///
  /// In ar, this message translates to:
  /// **'انسخ رسالة الدعوة'**
  String get inviteShare;

  /// No description provided for @inviteMessage.
  ///
  /// In ar, this message translates to:
  /// **'أدعوك إلى تطبيق «الكهف». رمز دعوتك: {code}'**
  String inviteMessage(String code);

  /// No description provided for @auditStatus.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: حالة {target} من «{from}» إلى «{to}»'**
  String auditStatus(String actor, String target, String from, String to);

  /// No description provided for @auditPromote.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: تعيين {target} للإدارة'**
  String auditPromote(String actor, String target);

  /// No description provided for @auditDemote.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إزالة إدارة {target}'**
  String auditDemote(String actor, String target);

  /// No description provided for @auditRevoke.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إنهاء جلسات {target}'**
  String auditRevoke(String actor, String target);

  /// No description provided for @auditReportRemoved.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: حذف محتوى لـ{target} بعد بلاغ'**
  String auditReportRemoved(String actor, String target);

  /// No description provided for @auditReportDismissed.
  ///
  /// In ar, this message translates to:
  /// **'{actor}: إغلاق بلاغ عن {target}'**
  String auditReportDismissed(String actor, String target);

  /// No description provided for @archiveDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'تُحذف من أرشيفك نهائيًا.'**
  String get archiveDeleteBody;

  /// No description provided for @nearbyTooLong.
  ///
  /// In ar, this message translates to:
  /// **'الرسالة أطول من أن تُرسل بلا إنترنت'**
  String get nearbyTooLong;

  /// No description provided for @muteNote.
  ///
  /// In ar, this message translates to:
  /// **'لا تظهر لك إشعارات هذا الحساب، ولا يصل خبر بذلك.'**
  String get muteNote;

  /// No description provided for @memberGone.
  ///
  /// In ar, this message translates to:
  /// **'هذا العضو لم يعد في الدائرة'**
  String get memberGone;

  /// No description provided for @hiddenListNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يرى هؤلاء قصصك الجديدة، ولا يعرفون ذلك.'**
  String get hiddenListNote;

  /// No description provided for @closeListNote.
  ///
  /// In ar, this message translates to:
  /// **'من يرى منشوراتك المخصصة للمقربين. لا يعرف أحد أنه فيها.'**
  String get closeListNote;

  /// No description provided for @listAdd.
  ///
  /// In ar, this message translates to:
  /// **'اختر الأعضاء'**
  String get listAdd;

  /// No description provided for @listEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا أحد هنا'**
  String get listEmpty;

  /// No description provided for @listRemove.
  ///
  /// In ar, this message translates to:
  /// **'أزل'**
  String get listRemove;

  /// No description provided for @notifyOther.
  ///
  /// In ar, this message translates to:
  /// **'تفاعل جديد'**
  String get notifyOther;

  /// No description provided for @exploreAll.
  ///
  /// In ar, this message translates to:
  /// **'كل الأعضاء'**
  String get exploreAll;

  /// No description provided for @adminMembersSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن عضو'**
  String get adminMembersSearch;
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
