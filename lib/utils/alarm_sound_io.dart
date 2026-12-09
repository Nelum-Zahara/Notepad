import 'package:flutter/services.dart';

/// Plays a system alert sound and triggers haptic feedback on mobile/desktop.
void playAlarmRingSound() {
  try {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
  } catch (_) {
    // Ignore errors on test bindings or unsupported platforms.
  }
}

void warmUpAlarmSound() {}
