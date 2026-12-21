import 'package:alkahf/local_backend.dart';
import 'package:alkahf/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('النماذج', () {
    test('CaveUser roundtrip وحالة الاتصال', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final user = CaveUser(
        id: 'u1',
        name: 'منيب',
        email: 'a@b.c',
        role: 'admin',
        status: 'approved',
        lastSeen: now,
      );
      final back = CaveUser.fromMap('u1', user.toMap());
      expect(back.name, 'منيب');
      expect(back.isAdmin, isTrue);
      expect(back.isApproved, isTrue);
      expect(back.isOnline, isTrue);
    });

    test('القصة تنتهي بعد 24 ساعة', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final fresh = Story(
        id: 's1',
        authorId: 'u1',
        authorName: 'منيب',
        createdAt: now,
      );
      final old = Story(
        id: 's2',
        authorId: 'u1',
        authorName: 'منيب',
        createdAt: now - 25 * 3600 * 1000,
      );
      expect(fresh.isLive, isTrue);
      expect(old.isLive, isFalse);
    });

    test('الطرف الآخر في المحادثة', () {
      const conv = Conversation(id: 'c', members: ['a', 'b']);
      expect(conv.otherId('a'), 'b');
      expect(conv.otherId('b'), 'a');
    });
  });

  group('الوضع المحلي', () {
    late LocalBackend backend;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      backend = LocalBackend(await SharedPreferences.getInstance());
    });

    test('يبدأ فارغًا بلا بيانات وهمية', () async {
      expect(await backend.posts().first, isEmpty);
      expect(await backend.authState().first, isNull);
    });

    test('حساب ثم منشور وإعجاب وتعليق وقصة', () async {
      await backend.signUp('منيب', 'm@example.com', 'secret1');
      final me = await backend.authState().first;
      expect(me?.isApproved, isTrue);

      await backend.createPost('أول منشور في الكهف');
      var posts = await backend.posts().first;
      expect(posts, hasLength(1));
      expect(posts.first.text, 'أول منشور في الكهف');

      await backend.toggleLike(posts.first);
      posts = await backend.posts().first;
      expect(posts.first.likes, hasLength(1));

      await backend.addComment(posts.first, 'تعليق');
      final comments = await backend.comments(posts.first.id).first;
      expect(comments, hasLength(1));
      posts = await backend.posts().first;
      expect(posts.first.commentCount, 1);

      await backend.addStory(caption: 'قصتي');
      expect(await backend.stories().first, hasLength(1));
    });

    test('الخروج ثم الدخول بكلمة المرور الصحيحة فقط', () async {
      await backend.signUp('منيب', 'm@example.com', 'secret1');
      await backend.signOut();
      expect(await backend.authState().first, isNull);
      expect(() => backend.signIn('m@example.com', 'wrong'), throwsA(anything));
      await backend.signIn('m@example.com', 'secret1');
      expect((await backend.authState().first)?.name, 'منيب');
    });

    test('الرسائل والمكالمات محليًا ترفض بوضوح', () async {
      await backend.signUp('منيب', 'm@example.com', 'secret1');
      expect(() => backend.openConversation('x'), throwsA(anything));
      expect(
        () => backend.startCall(calleeId: 'x', video: true, offerSdp: ''),
        throwsA(anything),
      );
    });
  });
}
