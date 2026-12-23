import 'dart:async';

/// بث مشترك يعيد آخر قيمة لكل مستمع جديد، ويفتح اشتراكًا واحدًا بالمصدر
/// مهما تعدد المستمعون، ويغلقه مع آخر مستمع.
///
/// السبب: الشاشات تطلب الـStream داخل build؛ وبدون نسخة ثابتة كان كل
/// إعادة بناء يفتح استعلام Firestore جديدًا ويعيد قراءة الوثائق كلها.
class SharedStream<T> {
  SharedStream(this._source);

  final Stream<T> Function() _source;
  final _listeners = <MultiStreamController<T>>{};
  StreamSubscription<T>? _sub;
  bool _hasValue = false;
  late T _last;

  late final Stream<T> stream = Stream<T>.multi((c) {
    _listeners.add(c);
    if (_hasValue) c.add(_last);
    c.onCancel = () => _remove(c);
    _sub ??= _source().listen(
      (value) {
        _last = value;
        _hasValue = true;
        for (final l in _listeners.toList()) {
          l.add(value);
        }
      },
      onError: (Object e, StackTrace st) {
        for (final l in _listeners.toList()) {
          l.addError(e, st);
        }
        // مستمع Firestore يتوقف بعد الخطأ؛ المستمع التالي يفتح مصدرًا جديدًا.
        _reset();
      },
      onDone: () {
        for (final l in _listeners.toList()) {
          l.close();
        }
        _reset();
      },
    );
  });

  void _remove(MultiStreamController<T> c) {
    _listeners.remove(c);
    if (_listeners.isEmpty) _reset();
  }

  void _reset() {
    _sub?.cancel();
    _sub = null;
    _hasValue = false;
  }
}

/// يدمج آخر قيمتين من مصدرين؛ يصدر بعد وصول القيمة الأولى من [a].
/// خطأ [b] لا يوقف [a]: يبقى [initialB].
Stream<R> combineLatest<A, B, R>(
  Stream<A> a,
  Stream<B> b,
  B initialB,
  R Function(A, B) merge,
) {
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  late StreamController<R> out;
  var hasA = false;
  late A lastA;
  var lastB = initialB;
  void emit() {
    if (hasA && !out.isClosed) out.add(merge(lastA, lastB));
  }

  out = StreamController<R>(
    onListen: () {
      subB = b.listen((v) {
        lastB = v;
        emit();
      }, onError: (Object _) {});
      subA = a.listen(
        (v) {
          lastA = v;
          hasA = true;
          emit();
        },
        onError: out.addError,
        onDone: out.close,
      );
    },
    onCancel: () async {
      await subA?.cancel();
      await subB?.cancel();
    },
  );
  return out.stream;
}
