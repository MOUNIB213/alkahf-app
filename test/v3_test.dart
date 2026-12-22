import 'package:alkahf/intro_animation.dart';
import 'package:alkahf/local_backend.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('v3 models', () {
    test('message rich roundtrip: voice/reply/reaction/read', () {
      const m = Message(
        id: 'm1',
        senderId: 'u1',
        senderName: 'منيب',
        kind: 'voice',
        mediaB64: 'AA==',
        durationMs: 3000,
        replyToId: 'm0',
        replyText: 'سلام',
        reactions: {'u2': '❤️'},
        readBy: ['u1', 'u2'],
        createdAt: 1,
      );
      final back = Message.fromMap('m1', m.toMap());
      expect(back.kind, 'voice');
      expect(back.reactions['u2'], '❤️');
      expect(back.readBy, contains('u2'));
      expect(back.replyText, 'سلام');
    });

    test('group conversation + typing roundtrip', () {
      const c = Conversation(
        id: 'g1',
        members: ['a', 'b', 'c'],
        title: 'الأصدقاء',
        isGroup: true,
        adminIds: ['a'],
        typing: {'b': 123},
      );
      final back = Conversation.fromMap('g1', c.toMap());
      expect(back.isGroup, isTrue);
      expect(back.typing['b'], 123);
      expect(back.adminIds, ['a']);
    });

    test('hide presence makes user offline; story viewers; saved post', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final u = CaveUser(
        id: 'u',
        name: 'x',
        email: 'e',
        lastSeen: now,
        hidePresence: true,
        blockedIds: const ['z'],
      );
      expect(u.isOnline, isFalse);
      expect(CaveUser.fromMap('u', u.toMap()).blockedIds, ['z']);
      const s = Story(
        id: 's',
        authorId: 'u',
        authorName: 'x',
        viewers: ['a', 'b'],
        createdAt: 1,
      );
      expect(Story.fromMap('s', s.toMap()).viewers.length, 2);
      const p = Post(
        id: 'p',
        authorId: 'u',
        authorName: 'x',
        savedBy: ['me'],
        mentions: ['friend'],
      );
      expect(Post.fromMap('p', p.toMap()).savedBy, ['me']);
    });

    test('deleted message display', () {
      const m = Message(id: 'm', senderId: 'u', text: 'x', deleted: true);
      expect(m.displayText, 'حُذفت الرسالة');
    });
  });

  group('v3 local backend', () {
    late LocalBackend backend;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      backend = LocalBackend(await SharedPreferences.getInstance());
      await backend.signUp('منيب', 'm@example.com', 'secret1');
    });

    test('save post + hide presence + block/mute', () async {
      await backend.createPost('منشور');
      var posts = await backend.posts().first;
      await backend.toggleSavePost(posts.first);
      posts = await backend.posts().first;
      expect(posts.first.savedBy, contains('local-me'));
      await backend.setHidePresence(true);
      expect(backend.currentUser!.hidePresence, isTrue);
      await backend.toggleBlock('x');
      await backend.toggleMuteUser('y');
      expect(backend.currentUser!.blockedIds, ['x']);
      expect(backend.currentUser!.mutedIds, ['y']);
    });
  });

  testWidgets('dark theme builds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: caveTheme(dark: true),
        home: const Scaffold(body: Text('الكهف')),
      ),
    );
    expect(find.text('الكهف'), findsOneWidget);
  });
  testWidgets('intro animation shows then reveals login', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CaveIntro(child: Text('login'))),
    );
    expect(find.text('الكهف'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('login'), findsOneWidget);
  });
}
