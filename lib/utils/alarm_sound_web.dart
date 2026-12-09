import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('AudioContext')
external JSFunction? get _audioContextCtor;

@JS('webkitAudioContext')
external JSFunction? get _webkitAudioContextCtor;

JSObject? _sharedContext;

JSObject? _getAudioContext() {
  if (_sharedContext != null) return _sharedContext;
  final ctor = _audioContextCtor ?? _webkitAudioContextCtor;
  if (ctor == null) return null;
  _sharedContext = ctor.callAsConstructor<JSObject>();
  return _sharedContext;
}

/// Resumes the browser AudioContext during a user gesture so scheduled alarms can play audio.
void warmUpAlarmSound() {
  try {
    final ctx = _getAudioContext();
    ctx?.callMethod<JSAny?>('resume'.toJS);
  } catch (_) {}
}

/// Synthesizes a two-tone alarm chime using the browser Web Audio API.
void playAlarmRingSound() {
  try {
    final ctx = _getAudioContext();
    if (ctx == null) return;
    ctx.callMethod<JSAny?>('resume'.toJS);

    final currentTime =
        (ctx.getProperty<JSNumber>('currentTime'.toJS)).toDartDouble;
    _scheduleTone(ctx, frequency: 880, start: currentTime, duration: 0.18);
    _scheduleTone(
      ctx,
      frequency: 1174.66,
      start: currentTime + 0.22,
      duration: 0.18,
    );
    _scheduleTone(
      ctx,
      frequency: 880,
      start: currentTime + 0.44,
      duration: 0.22,
    );
  } catch (_) {}
}

void _scheduleTone(
  JSObject ctx, {
  required double frequency,
  required double start,
  required double duration,
}) {
  final osc = ctx.callMethod<JSObject>('createOscillator'.toJS);
  final gain = ctx.callMethod<JSObject>('createGain'.toJS);

  osc.setProperty('type'.toJS, 'sine'.toJS);
  final freqParam = osc.getProperty<JSObject>('frequency'.toJS);
  freqParam.callMethod<JSAny?>(
    'setValueAtTime'.toJS,
    frequency.toJS,
    start.toJS,
  );

  final gainParam = gain.getProperty<JSObject>('gain'.toJS);
  gainParam.callMethod<JSAny?>(
    'setValueAtTime'.toJS,
    0.001.toJS,
    start.toJS,
  );
  gainParam.callMethod<JSAny?>(
    'exponentialRampToValueAtTime'.toJS,
    0.25.toJS,
    (start + 0.03).toJS,
  );
  gainParam.callMethod<JSAny?>(
    'exponentialRampToValueAtTime'.toJS,
    0.001.toJS,
    (start + duration).toJS,
  );

  osc.callMethod<JSAny?>('connect'.toJS, gain);
  final destination = ctx.getProperty<JSObject>('destination'.toJS);
  gain.callMethod<JSAny?>('connect'.toJS, destination);

  osc.callMethod<JSAny?>('start'.toJS, start.toJS);
  osc.callMethod<JSAny?>('stop'.toJS, (start + duration + 0.02).toJS);
}
