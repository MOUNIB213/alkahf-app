import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/send_bar.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';

/// رسائل بين هاتفين قريبين عبر البلوتوث وواي فاي المباشر، بلا إنترنت ولا
/// خادم. لا شيء منها يُحفظ أو يمر بحساباتنا.
class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  static const _service = 'com.mounibdev.alkahf';
  final _nearby = Nearby();
  final _input = TextEditingController();
  final _found = <String, String>{};
  final _messages = <({String text, bool mine})>[];
  String? _peer;
  String _peerName = '', _note = '';
  bool _showing = false, _finding = false, _busy = false;

  String get _me => ref.read(meProvider)?.name ?? '';

  @override
  void dispose() {
    _stopAll();
    _input.dispose();
    super.dispose();
  }

  void _stopAll() {
    _nearby.stopAdvertising();
    _nearby.stopDiscovery();
    _nearby.stopAllEndpoints();
  }

  Future<void> _run(Future<bool> Function() start, VoidCallback on) async {
    if (_busy) return;
    setState(() => _busy = true);
    await attempt(context, () async {
      final granted = await [
        Permission.locationWhenInUse,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.nearbyWifiDevices,
      ].request();
      if (granted.values.any((p) => !p.isGranted && !p.isLimited)) {
        throw CaveError.nearbyDenied;
      }
      final bool started;
      try {
        started = await start();
      } catch (_) {
        // البلوتوث أو الموقع مغلق غالبًا؛ رسالة المكتبة تقنية.
        throw CaveError.nearbyFailed;
      }
      if (!started) throw CaveError.nearbyFailed;
      if (mounted) setState(on);
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _show() => _run(
    () => _nearby.startAdvertising(
      _me,
      Strategy.P2P_POINT_TO_POINT,
      serviceId: _service,
      onConnectionInitiated: _verify,
      onConnectionResult: _result,
      onDisconnected: _lost,
    ),
    () => _showing = true,
  );

  Future<void> _find() => _run(
    () => _nearby.startDiscovery(
      _me,
      Strategy.P2P_POINT_TO_POINT,
      serviceId: _service,
      onEndpointFound: (id, name, _) {
        if (mounted) setState(() => _found[id] = name);
      },
      onEndpointLost: (id) {
        if (mounted) setState(() => _found.remove(id));
      },
    ),
    () => _finding = true,
  );

  void _connect(String id) => _run(
    () => _nearby.requestConnection(
      _me,
      id,
      onConnectionInitiated: _verify,
      onConnectionResult: _result,
      onDisconnected: _lost,
    ),
    () {},
  );

  /// الرمز نفسه على الهاتفين يمنع أن ينتحل غريب قريب اسم صديقك.
  Future<void> _verify(String id, ConnectionInfo info) async {
    if (!mounted) return;
    final s = CaveStrings.of(context);
    final ok = await confirmCave(
      context,
      title: s.nearbyVerifyTitle(info.endpointName),
      body: '${s.nearbyVerifyBody}\n${info.authenticationToken}',
      action: s.nearbyAccept,
      danger: false,
    );
    if (!mounted) return;
    if (!ok) {
      await _nearby.rejectConnection(id);
      return;
    }
    _peerName = info.endpointName;
    await attempt(
      context,
      () => _nearby.acceptConnection(id, onPayLoadRecieved: _received),
    );
  }

  void _result(String id, Status status) {
    if (!mounted) return;
    final s = CaveStrings.of(context);
    setState(() {
      if (status != Status.CONNECTED) {
        _note = s.nearbyRefused;
        return;
      }
      _peer = id;
      _note = '';
      _nearby.stopDiscovery();
      _nearby.stopAdvertising();
      _finding = _showing = false;
      _found.clear();
    });
  }

  void _lost(String id) {
    if (!mounted || id != _peer) return;
    setState(() {
      _peer = null;
      _note = CaveStrings.of(context).nearbyLost;
    });
  }

  void _received(String id, Payload payload) {
    final bytes = payload.bytes;
    if (payload.type != PayloadType.BYTES || bytes == null || !mounted) return;
    try {
      final text = (jsonDecode(utf8.decode(bytes)) as Map)['text'];
      if (text is String && text.isNotEmpty) {
        setState(() => _messages.add((text: text, mine: false)));
      }
    } catch (_) {
      // حمولة ليست من تطبيقنا.
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final peer = _peer;
    if (text.isEmpty || peer == null) return;
    final ok = await attempt(context, () async {
      final bytes = Uint8List.fromList(
        utf8.encode(jsonEncode({'name': _me, 'text': text})),
      );
      if (bytes.length > 30000) throw CaveError.textTooLong;
      await _nearby.sendBytesPayload(peer, bytes);
    });
    if (!ok || !mounted) return;
    setState(() => _messages.add((text: text, mine: true)));
    _input.clear();
  }

  void _stop() {
    _stopAll();
    setState(() {
      _peer = null;
      _note = '';
      _showing = _finding = false;
      _found.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    final active = _peer != null || _showing || _finding;
    return CavePage(
      title: s.nearbyTitle,
      actions: [
        if (active)
          LabeledIcon(
            icon: LucideIcons.circleStop,
            label: s.nearbyStop,
            onTap: _stop,
          ),
      ],
      bottom: _peer == null
          ? null
          : SendBar(controller: _input, hint: s.nearbyHint, onSend: _send),
      body: _peer != null || _messages.isNotEmpty ? _chat(s) : _start(s),
    );
  }

  Widget _start(CaveStrings s) {
    final t = context.cave;
    final body = CaveType.body.copyWith(color: t.inkSoft);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Icon(LucideIcons.bluetooth, size: 40, color: t.steel),
        const SizedBox(height: 14),
        Text(
          s.nearbyLead,
          textAlign: TextAlign.center,
          style: CaveType.heading.copyWith(color: t.ink),
        ),
        const SizedBox(height: 8),
        Text(s.nearbyPermission, textAlign: TextAlign.center, style: body),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: t.amberTint,
            borderRadius: BorderRadius.circular(CaveSpace.rControl),
          ),
          child: Text(
            s.nearbyUntested,
            textAlign: TextAlign.center,
            style: CaveType.caption.copyWith(color: t.amberInk),
          ),
        ),
        if (_note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              _note,
              textAlign: TextAlign.center,
              style: CaveType.label.copyWith(color: t.stopInk),
            ),
          ),
        const SizedBox(height: 22),
        CaveButton(
          _showing ? s.nearbyShowing : s.nearbyShow,
          icon: LucideIcons.smartphone,
          onTap: _showing || _finding || _busy ? null : _show,
        ),
        const SizedBox(height: 10),
        CaveButton(
          _finding ? s.nearbyFinding : s.nearbyFind,
          icon: LucideIcons.search,
          tone: CaveTone.quiet,
          onTap: _showing || _finding || _busy ? null : _find,
        ),
        if (_found.isNotEmpty) SectionTitle(s.nearbyFound),
        for (final e in _found.entries)
          CaveRow(
            key: ValueKey(e.key),
            leading: CaveAvatar(name: e.value),
            title: e.value,
            trailing: Text(
              s.nearbyConnect,
              style: CaveType.label.copyWith(color: t.steel),
            ),
            onTap: () => _connect(e.key),
          ),
      ],
    );
  }

  Widget _chat(CaveStrings s) {
    final t = context.cave;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: _peer == null ? t.stopTint : t.tint,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            _peer == null ? s.nearbyLost : '$_peerName، ${s.nearbyConnected}',
            style: CaveType.label.copyWith(
              color: _peer == null ? t.stopInk : t.onTint,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Text(
            s.nearbyNotSaved,
            style: CaveType.caption.copyWith(color: t.inkMute),
          ),
        ),
        Expanded(
          child: ListView(
            reverse: true,
            padding: const EdgeInsets.all(14),
            children: [
              for (final m in _messages.reversed)
                Align(
                  alignment: m.mine
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .78,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: m.mine ? t.bubble : t.sunken,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      m.text,
                      style: CaveType.body.copyWith(
                        color: m.mine ? t.onBubble : t.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_peer == null)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CaveButton(
                s.retry,
                onTap: () => setState(_messages.clear),
              ),
            ),
          ),
      ],
    );
  }
}
