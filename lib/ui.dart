import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'theme.dart';

/// ذاكرة لآخر الوسائط المفكوكة: كان كل إعادة بناء تفك الصورة من جديد وتعطي
/// Image.memory بايتات مختلفة، فتُرسم من الصفر وتومض أثناء التمرير.
final _decoded = <String, Uint8List>{};
int _decodedSize = 0;
const _decodedLimit = 24 * 1024 * 1024;

Uint8List? b64Bytes(String? b64) {
  if (b64 == null || b64.isEmpty) return null;
  final hit = _decoded.remove(b64);
  if (hit != null) return _decoded[b64] = hit;
  try {
    final bytes = base64Decode(b64);
    _decoded[b64] = bytes;
    _decodedSize += bytes.length;
    while (_decodedSize > _decodedLimit && _decoded.length > 1) {
      _decodedSize -= _decoded.remove(_decoded.keys.first)!.length;
    }
    return bytes;
  } catch (_) {
    return null;
  }
}

/// اختيار صورة مضغوطة وتحويلها base64 (حد Firestore 1MB للوثيقة).
Future<String?> pickImageB64({bool camera = false}) async {
  final file = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 68,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > 480000) {
    throw 'الصورة كبيرة جدًا حتى بعد الضغط، اختر صورة أصغر';
  }
  return base64Encode(bytes);
}

/// عدة صور مضغوطة. حد الوثيقة لكل صورة على حدة: كل صورة في وثيقتها.
Future<List<String>> pickImagesB64(int limit) async {
  if (limit == 1) return [?await pickImageB64()];
  final files = await ImagePicker().pickMultiImage(
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 68,
    limit: limit,
  );
  final out = <String>[];
  // بعض أجهزة أندرويد تتجاهل limit.
  for (final file in files.take(limit)) {
    final bytes = await file.readAsBytes();
    if (bytes.length > 480000) {
      throw 'إحدى الصور كبيرة جدًا حتى بعد الضغط، اختر صورة أصغر';
    }
    out.add(base64Encode(bytes));
  }
  return out;
}

class CaveAvatar extends StatelessWidget {
  const CaveAvatar({
    super.key,
    required this.name,
    this.avatarB64,
    this.radius = 22,
    this.online = false,
  });
  final String name;
  final String? avatarB64;
  final double radius;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(avatarB64);
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: CaveColors.navy,
          backgroundImage: bytes == null ? null : MemoryImage(bytes),
          child: bytes == null
              ? Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: radius * 0.8,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : null,
        ),
        if (online)
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.55,
              height: radius * 0.55,
              decoration: BoxDecoration(
                color: CaveColors.confirm,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String timeAgo(int ms) {
  if (ms == 0) return '';
  final diff = DateTime.now().millisecondsSinceEpoch - ms;
  final minutes = diff ~/ 60000;
  if (minutes < 1) return 'الآن';
  if (minutes < 60) return 'قبل $minutes د';
  final hours = minutes ~/ 60;
  if (hours < 24) return 'قبل $hours س';
  return 'قبل ${hours ~/ 24} يوم';
}

String membersLabel(int n) => switch (n) {
  0 => '…',
  1 => 'عضو واحد',
  2 => 'عضوان',
  <= 10 => '$n أعضاء',
  _ => '$n عضوًا',
};

void showCaveError(BuildContext context, Object error) {
  final msg = error.toString().replaceFirst('Exception: ', '');
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(LucideIcons.circleAlert, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(msg)),
        ],
      ),
      backgroundColor: CaveColors.danger,
    ),
  );
}

void showCaveOk(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(LucideIcons.circleCheck, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(msg)),
        ],
      ),
      backgroundColor: CaveColors.confirm,
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 34,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// خلفية موشن غرافيك لشاشة الدخول: سماء ليلية عميقة، نجوم تتلألأ،
/// هالة قمر نابضة، كرات ضوئية عائمة، وقوس كهف رملي في الأسفل.
/// تحترم تقليل الحركة في النظام.
class AnimatedCaveBackground extends StatefulWidget {
  const AnimatedCaveBackground({super.key, required this.child});
  final Widget child;
  @override
  State<AnimatedCaveBackground> createState() => _AnimatedCaveBackgroundState();
}

class _AnimatedCaveBackgroundState extends State<AnimatedCaveBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.of(context).disableAnimations || caveReduceMotion.value;
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF04122B), Color(0xFF0A1F44), Color(0xFF10305F)],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) =>
              CustomPaint(painter: _CaveSkyPainter(reduce ? 0.25 : _c.value)),
        ),
        widget.child,
      ],
    );
  }
}

class _CaveSkyPainter extends CustomPainter {
  _CaveSkyPainter(this.t);
  final double t;
  static final _stars = _makeStars();
  static List<Offset> _makeStars() {
    final rnd = Random(42);
    return [
      for (var i = 0; i < 90; i++)
        Offset(rnd.nextDouble(), rnd.nextDouble() * 0.62),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // نجوم تتلألأ
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * sin((t * 2 * pi) + i * 1.7));
      final paint = Paint()
        ..color = const Color(0xFFFFF3C4).withValues(alpha: tw * 0.9);
      canvas.drawCircle(Offset(s.dx * w, s.dy * h), 1.1 + tw * 1.3, paint);
    }
    // هالة القمر النابضة
    final moon = Offset(w * 0.78, h * 0.14);
    final pulse = 1 + 0.06 * sin(t * 2 * pi);
    canvas.drawCircle(
      moon,
      74 * pulse,
      Paint()
        ..color = const Color(0xFFFFD66E).withValues(alpha: 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
    );
    canvas.drawCircle(moon, 34, Paint()..color = const Color(0xFFFFD66E));
    canvas.drawCircle(
      Offset(moon.dx + 15, moon.dy - 9),
      30,
      Paint()..color = const Color(0xFF0A3644),
    );
    // كرات ضوئية عائمة
    for (var i = 0; i < 5; i++) {
      final phase = (t + i * 0.21) % 1.0;
      final x = w * (0.12 + i * 0.19) + 16 * sin(phase * 2 * pi);
      final y = h * (0.86 - phase * 0.55);
      final alpha = sin(phase * pi) * 0.35;
      canvas.drawCircle(
        Offset(x, y),
        5.0 + i,
        Paint()
          ..color = const Color(0xFF7FD1C0).withValues(alpha: alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    // شرائط ضوئية متموّجة (أورورا) تتحرك ببطء
    for (var band = 0; band < 3; band++) {
      final path = Path();
      for (var x = 0.0; x <= w; x += 18) {
        final y =
            h * (0.16 + band * 0.075) +
            26 *
                sin(
                  (x / w * 2.2 + t * (band.isEven ? 1 : -1) + band * 0.35) * pi,
                );
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20 - band * 4
          ..strokeCap = StrokeCap.round
          ..color = [
            const Color(0xFF2EC4A6),
            const Color(0xFF38BDF8),
            const Color(0xFFF5B731),
          ][band].withValues(alpha: 0.10)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    // تلال ليلية متطبقة في الأسفل
    for (var layer = 0; layer < 3; layer++) {
      final base = h * (0.82 + layer * 0.055);
      final hill = Path()
        ..moveTo(0, h)
        ..lineTo(0, base);
      for (var x = 0.0; x <= w; x += 24) {
        hill.lineTo(
          x,
          base - 26 * sin((x / w * 1.6 + layer * 0.7 + t * 0.15) * pi),
        );
      }
      hill
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        hill,
        Paint()
          ..color = [
            const Color(0xFF0B4A57),
            const Color(0xFF083A47),
            const Color(0xFF062E3A),
          ][layer].withValues(alpha: 0.55 + layer * 0.2),
      );
    }
    // قوس الكهف الرملي في الأسفل
    final arch = Path()
      ..moveTo(-w * 0.18, h)
      ..quadraticBezierTo(w * 0.5, h * 0.52, w * 1.18, h)
      ..close();
    canvas.drawPath(
      arch,
      Paint()..color = const Color(0xFFE8C991).withValues(alpha: 0.16),
    );
    final arch2 = Path()
      ..moveTo(-w * 0.05, h)
      ..quadraticBezierTo(w * 0.5, h * 0.62, w * 1.05, h)
      ..close();
    canvas.drawPath(
      arch2,
      Paint()..color = const Color(0xFFE8C991).withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(_CaveSkyPainter old) => old.t != t;
}

/// حالة تحميل هيكلية (Skeleton) بدل دائرة وحدها.
class CaveLoading extends StatelessWidget {
  const CaveLoading({super.key, this.label = 'جارٍ التحميل…'});
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(10),
      ),
    );
    // هيكل بشكل منشور: صورة رمزية، اسم، ثم سطور النص.
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 22, backgroundColor: c),
              const SizedBox(width: 10),
              bar(120, 14),
            ],
          ),
          const SizedBox(height: 16),
          bar(double.infinity, 14),
          const SizedBox(height: 10),
          bar(200, 14),
          const SizedBox(height: 16),
          bar(double.infinity, 140),
          const SizedBox(height: 12),
          Center(
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// حالة خطأ مع زر إعادة محاولة.
class CaveErrorState extends StatelessWidget {
  const CaveErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: Color(0x1FD92D20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.cloudOff,
                size: 34,
                color: CaveColors.danger,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'حدث خطأ',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.refreshCw, size: 18),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// عنوان قسم موحّد مع إجراء اختياري.
class CaveSectionHeader extends StatelessWidget {
  const CaveSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}
