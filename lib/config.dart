/// إعدادات «الكهف».
/// مربوط بمشروع Firebase alkahf-mounib (Spark مجاني) — وضع الأصدقاء مفعّل.
/// راجع SETUP.md لما تبقّى (قواعد Firestore وSHA-1 لدخول Google).
abstract final class CaveConfig {
  /// بريد منيب: أول حساب بهذا البريد يصبح مديرًا معتمدًا تلقائيًا.
  static const adminEmail = 'khaldimounib1@gmail.com';

  /// true: وضع الأصدقاء عبر Firebase. false: وضع التجربة المحلي فقط.
  static const firebaseConfigured = true;
}
