import 'alarm_sound_io.dart'
    if (dart.library.js_interop) 'alarm_sound_web.dart' as impl;

/// Plays an audible alarm ring cue on the active platform.
void playAlarmRingSound() => impl.playAlarmRingSound();

/// Unlocks audio playback on platforms that require user-gesture activation.
void warmUpAlarmSound() => impl.warmUpAlarmSound();
