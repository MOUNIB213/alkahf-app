import 'package:alkahf/data/config.dart';
import 'package:alkahf/features/calls/data/call_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const google = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
  ];

  test('المستودع لا يحمل بيانات TURN، فالإعداد الافتراضي STUN وحده', () {
    expect(CaveConfig.turnUsername, isEmpty);
    expect(CaveConfig.turnPassword, isEmpty);
    expect(callConfig()['iceServers'], google);
  });

  test('بلا بيانات TURN كاملة: STUN وحده كما كان', () {
    for (final (user, pass) in [('', ''), ('u', ''), ('', 'p'), (' ', '\n')]) {
      expect(callConfig(username: user, password: pass), {
        'iceServers': google,
        'sdpSemantics': 'unified-plan',
      }, reason: '«$user» «$pass»');
    }
  });

  test('ببيانات TURN: مداخل Metered الخمسة، والبيانات على مداخل TURN', () {
    Map<String, String> turn(String url) => {
      'urls': url,
      'username': 'test-user',
      'credential': 'test-pass',
    };
    expect(callConfig(username: 'test-user', password: ' test-pass\n'), {
      'iceServers': [
        ...google,
        {'urls': 'stun:stun.relay.metered.ca:80'},
        turn('turn:global.relay.metered.ca:80'),
        turn('turn:global.relay.metered.ca:80?transport=tcp'),
        turn('turn:global.relay.metered.ca:443'),
        turn('turns:global.relay.metered.ca:443?transport=tcp'),
      ],
      'sdpSemantics': 'unified-plan',
    });
  });
}
