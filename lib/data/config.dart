/// إعدادات «الكهف» الثابتة. لا تُكتب هنا مفاتيح سرية: المستودع عام.
abstract final class CaveConfig {
  /// صاحب هذا البريد مدير معتمد متى تأكد بريده. القواعد تفرض ذلك أيضًا.
  static const adminEmail = 'khaldimounib1@gmail.com';
  static const supportEmail = 'khaldimounib3@gmail.com';

  /// اسم مستخدم TURN من لوحة Metered. فارغ هنا دائمًا.
  /// يملؤه صاحب التطبيق قبل البناء في أسرار GitHub باسم `TURN_USERNAME`
  /// (انظر SETUP.md)، ومنها يصل إلى البناء دون أن يُحفظ في المستودع.
  static const turnUsername = String.fromEnvironment('TURN_USERNAME');

  /// كلمة مرور TURN من المكان نفسه، واسمها في الأسرار `TURN_PASSWORD`.
  /// إن بقيت إحدى القيمتين فارغة تعمل المكالمات بخوادم STUN وحدها.
  static const turnPassword = String.fromEnvironment('TURN_PASSWORD');
}
