import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'models.dart';
import 'theme.dart';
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
      builder: (ctx) => AlertDialog(
        title: Text('طلب اتصال من ${info.endpointName}'),
        content: Text(
          'رمز التحقق: ${info.authenticationToken}\n'
          'تأكد أنه نفسه على جهاز صديقك قبل القبول.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              _nearby.rejectConnection(id);
              Navigator.pop(ctx);
            },
            child: const Text('رفض'),
          ),
          FilledButton(
            onPressed: () {
              _nearby.acceptConnection(id, onPayLoadRecieved: _onPayload);
              setState(() => _connectedName = info.endpointName);
              Navigator.pop(ctx);
            },
            child: const Text('قبول'),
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
        _status = 'متصل بلا إنترنت ✅ اكتب رسالتك.';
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
  Widget build(BuildContext context) {
    final connected = _connectedId != null;
    return Scaffold(
      appBar: AppBar(title: const Text('قريب بلا نت')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(LucideIcons.bluetooth, color: CaveColors.primary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'رسائل مباشرة بين جهازين قريبين، بلا إنترنت وبلا خادم.',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _status,
                      style: const TextStyle(color: CaveColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy || _advertising || connected
                                ? null
                                : _advertise,
                            icon: const Icon(LucideIcons.bluetooth),
                            label: Text(
                              _advertising ? 'ظاهر الآن' : 'أظهر نفسي',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy || _discovering || connected
                                ? null
                                : _discover,
                            icon: const Icon(LucideIcons.bluetoothSearching),
                            label: Text(
                              _discovering ? 'جارٍ البحث…' : 'ابحث عن صديق',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_found.isNotEmpty && !connected) ...[
                      const SizedBox(height: 12),
                      for (final e in _found.entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE7F0FD),
                            child: Icon(
                              LucideIcons.user,
                              color: CaveColors.primary,
                            ),
                          ),
                          title: Text(
                            e.value,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          trailing: FilledButton(
                            onPressed: () => _connect(e.key, e.value),
                            child: const Text('اتصل'),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _msgs.isEmpty
                ? const Center(
                    child: Text(
                      'لا رسائل بعد في هذه الجلسة القريبة.',
                      style: TextStyle(color: CaveColors.muted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(18),
                    itemCount: _msgs.length,
                    itemBuilder: (_, i) {
                      final m = _msgs[i];
                      return Align(
                        alignment: m.mine
                            ? AlignmentDirectional.centerStart
                            : AlignmentDirectional.centerEnd,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            color: m.mine
                                ? CaveColors.primary
                                : CaveColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: CaveColors.line),
                          ),
                          child: Text(
                            m.text,
                            style: TextStyle(
                              color: m.mine ? Colors.white : CaveColors.ink,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Row(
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
                  IconButton.filled(
                    onPressed: connected ? _send : null,
                    icon: const Icon(LucideIcons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
