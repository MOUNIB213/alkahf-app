import 'package:firebase_core/firebase_core.dart';

/// إعداد Firebase الحقيقي لمشروع «الكهف» alkahf-mounib (Spark مجاني)،
/// مولّد من google-services.json الرسمي. هذه القيم تعريفية لا أسرار:
/// الحماية الحقيقية في firestore.rules وقواعد Auth.
abstract final class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAnlTOiHUwj_wx3ed2iZ28Zv1kZHeqzNhs',
    appId: '1:567669761235:android:3d54e2be8bd28f375be026',
    messagingSenderId: '567669761235',
    projectId: 'alkahf-mounib',
    storageBucket: 'alkahf-mounib.firebasestorage.app',
  );
}
