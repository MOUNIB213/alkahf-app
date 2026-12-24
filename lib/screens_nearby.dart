import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'models.dart';
import 'ui.dart';

/// «قريب بلا نت»: رسائل مباشرة بين جهازين قريبين عبر Nearby Connections
/// (بلوتوث + Wi-Fi Direct يختارهما النظام تلقائيًا) — بلا إنترنت وبلا خادم.
/// النقل مشفّر من النظام، والقبول يدوي مع رمز تحقق يظهر على الجهازين.
/// أصغر طريق: جهاز يُعلن نفسه، والآخر يبحث ويتصل، ثم رسائل نصية فورية.
/// المكالمات الصوتية/الفيديو بلا نت تحتاج إشارة WebRTC محلية — خطوة لاحقة.
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key, required this.me});
  final CaveUser me;
  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _Msg {
  _Msg(this.text, this.mine);
  final String text;
  final bool mine;
}

class _NearbyScreenState extends State<NearbyScreen> {
  static const _serviceId = 'com.mounibdev.alkahf';
  final _nearby = Nearby();
  final _input = TextEditingController();
  final _found = <String, String>{}; // endpointId -> name
  final _msgs = <_Msg>[];
  String? _connectedId;
  String? _connectedName;
  bool _advertising = false;
  bool _discovering = false;
  bool _busy = false;
  String _status = 'شغّل البلوتوث والواي فاي والموقع، ثم اختر دورك.';

  @override
  void dispose() {
    _nearby.stopAdvertising();
    _nearby.stopDiscovery();
    _nearby.stopAllEndpoints();
    _input.dispose();
    super.dispose();
  }

  Future<bool> _permissions() async {
    final statuses = await [
      Permission.locationWhenInUse,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.nearbyWifiDevices,
    ].request();
    final ok = statuses.values.every(
      (s) => s.isGranted || s.isLimited || s.isProvisional,
    );
    if (!ok && mounted) {
      showCaveError(context, 'يلزم منح أذونات البلوتوث والموقع للاتصال القريب');
    }
    return ok;
  }

  void _onInitiated(String id, ConnectionInfo info) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon3D(Ico.link, size: 58),
        title: Text(
          'طلب اتصال من ${info.endpointName}',
          textAlign: TextAlign.center,
        ),
        content: Text(
          'رمز التحقق: ${info.authenticationToken}\n'
          'تأكد أنه نفسه على جهاز صديقك قبل القبول.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Button3D(
            'رفض',
            small: true,
            tone: Tone.plain,
            onPressed: () {
              _nearby.rejectConnection(id);
              Navigator.pop(ctx);
            },
          ),
          Button3D(
            'قبول',
            small: true,
            tone: Tone.confirm,
            onPressed: () {
              _nearby.acceptConnection(id, onPayLoadRecieved: _onPayload);
              setState(() => _connectedName = info.endpointName);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _onResult(String id, Status status) {
    if (!mounted) return;
    setState(() {
      if (status == Status.CONNECTED) {
        _connectedId = id;
        _status = 'متصل بلا إنترنت، اكتب رسالتك.';
        _nearby.stopDiscovery();
        _discovering = false;
      } else {
        _status = 'لم يتم الاتصال، حاول مجددًا.';
      }
    });
  }

  void _onDisconnected(String id) {
    if (!mounted) return;
    setState(() {
      if (_connectedId == id) {
        _connectedId = null;
        _status = 'انقطع الاتصال القريب.';
      }
    });
  }

  void _onPayload(String id, Payload payload) {
    if (payload.type != PayloadType.BYTES || payload.bytes == null) return;
    try {
      final map = jsonDecode(utf8.decode(payload.bytes!)) as Map;
      final text = (map['text'] ?? '').toString();
      if (text.isNotEmpty && mounted) {
        setState(() => _msgs.add(_Msg(text, false)));
      }
    } catch (_) {
      // حمولة غير مفهومة: تجاهلها بصمت.
    }
  }

  Future<void> _advertise() async {
    if (!await _permissions()) return;
    setState(() => _busy = true);
    try {
      final ok = await _nearby.startAdvertising(
        widget.me.name,
        Strategy.P2P_POINT_TO_POINT,
        serviceId: _serviceId,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
      );
      if (mounted) {
        setState(() {
          _advertising = ok;
          _status = ok
              ? 'أنت ظاهر الآن لصديقك القريب، انتظر طلبه.'
              : 'تعذّر الإعلان، تأكد من البلوتوث والموقع.';
        });
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discover() async {
    if (!await _permissions()) return;
    setState(() => _busy = true);
    try {
      final ok = await _nearby.startDiscovery(
        widget.me.name,
        Strategy.P2P_POINT_TO_POINT,
        serviceId: _serviceId,
        onEndpointFound: (id, name, service) {
          if (mounted) setState(() => _found[id] = name);
        },
        onEndpointLost: (id) {
          if (mounted) setState(() => _found.remove(id));
        },
      );
      if (mounted) {
        setState(() {
          _discovering = ok;
          _status = ok
              ? 'جارٍ البحث عن أصدقاء الكهف القريبين…'
              : 'تعذّر البحث، تأكد من البلوتوث والموقع.';
        });
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connect(String id, String name) async {
    setState(() => _connectedName = name);
    try {
      await _nearby.requestConnection(
        widget.me.name,
        id,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final id = _connectedId;
    if (text.isEmpty || id == null) return;
    final bytes = Uint8List.fromList(
      utf8.encode(jsonEncode({'name': widget.me.name, 'text': text})),
    );
    if (bytes.length > 30000) {
      showCaveError(context, 'الرسالة طويلة جدًا للاتصال القريب');
      return;
    }
    await _nearby.sendBytesPayload(id, bytes);
    if (mounted) {
      setState(() {
        _msgs.add(_Msg(text, true));
        _input.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('قريب بلا نت')),
    body: _connectedId == null && _msgs.isEmpty ? _radar() : _chat(),
  );

  /// الدوائر تتحرك فقط أثناء إعلان أو بحث فعلي.
  Widget _radar() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
    children: [
      Center(
        child: Ripples(
          color: context.c.primary,
          active: _advertising || _discovering,
          child: const Icon3D(Ico.antenna, size: 112),
        ),
      ),
      const Text(
        'رسائل مباشرة بين جهازين قريبين، بلا إنترنت وبلا خادم.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Text(
        _status,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.muted, fontSize: 16),
      ),
      const SizedBox(height: 22),
      Row(
        spacing: 12,
        children: [
          Expanded(
            child: Button3D(
              _advertising ? 'ظاهر الآن' : 'أظهر نفسي',
              ico: Ico.wave,
              onPressed: _busy || _advertising ? null : _advertise,
            ),
          ),
          Expanded(
            child: Button3D(
              _discovering ? 'جارٍ البحث…' : 'ابحث',
              ico: Ico.search,
              tone: Tone.plain,
              onPressed: _busy || _discovering ? null : _discover,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      for (final e in _found.entries)
        Appear(
          key: ValueKey(e.key),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CaveAvatar(name: e.value, radius: 26),
            title: Text(e.value),
            trailing: Button3D(
              'اتصل',
              small: true,
              tone: Tone.mint,
              onPressed: () => _connect(e.key, e.value),
            ),
          ),
        ),
    ],
  );

  Widget _chat() {
    final connected = _connectedId != null;
    return Column(
      children: [
        Material(
          color: context.c.surface,
          child: ListTile(
            leading: Icon3D(connected ? Ico.link : Ico.warning, size: 32),
            title: Text(_connectedName ?? 'صديقك'),
            subtitle: Text(_status),
          ),
        ),
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(14),
            itemCount: _msgs.length,
            itemBuilder: (context, i) {
              final m = _msgs[_msgs.length - 1 - i];
              return Align(
                alignment: m.mine
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(
                    color: m.mine ? CaveColors.primary : context.c.surface,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: Text(
                    m.text,
                    style: TextStyle(
                      color: m.mine ? Colors.white : context.ink,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        ComposerBar(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                enabled: connected,
                decoration: InputDecoration(
                  hintText: connected
                      ? 'رسالة إلى ${_connectedName ?? 'صديقك'} بلا نت…'
                      : 'اتصل أولًا لكتابة رسالة',
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            Round3D(
              tooltip: 'إرسال',
              icon: LucideIcons.sendHorizontal,
              tone: Tone.primary,
              size: 48,
              onPressed: connected ? _send : null,
            ),
          ],
        ),
      ],
    );
  }
}
