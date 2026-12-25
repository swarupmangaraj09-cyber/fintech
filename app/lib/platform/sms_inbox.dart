import 'package:flutter/services.dart';

/// One message as the phone holds it.
class RawSms {
  final int id;
  final String sender, body;
  final int dateMs;
  const RawSms(this.id, this.sender, this.body, this.dateMs);
}

/// The phone's message inbox. The Android version lives in android_overlay/MainActivity.kt.
/// Only messages from the bank names we pass in are handed over; all other messages stay
/// inside the phone's own message store and are never read.
abstract class SmsInbox {
  /// False on a phone or platform with no reader (an iPhone cannot read messages).
  Future<bool> get supported;
  Future<bool> granted();

  /// Shows the system permission question. Returns whether the person said yes.
  Future<bool> request();
  Future<List<RawSms>> read({required List<String> headers, required int sinceMs});

  /// A private folder for this app.
  Future<String?> filesDir();
}

class ChannelSmsInbox implements SmsInbox {
  static const _ch = MethodChannel('fm/sms');

  @override
  Future<bool> get supported async {
    try {
      await _ch.invokeMethod<bool>('status');
      return true;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> granted() async => (await _ch.invokeMethod<bool>('status')) ?? false;

  @override
  Future<bool> request() async => (await _ch.invokeMethod<bool>('request')) ?? false;

  @override
  Future<List<RawSms>> read({required List<String> headers, required int sinceMs}) async {
    final rows = await _ch.invokeListMethod<Map<Object?, Object?>>('read', {'headers': headers, 'sinceMs': sinceMs});
    return [
      for (final r in rows ?? const <Map<Object?, Object?>>[])
        RawSms((r['id'] as num).toInt(), '${r['address']}', '${r['body']}', (r['date'] as num).toInt()),
    ];
  }

  @override
  Future<String?> filesDir() async {
    try {
      return await _ch.invokeMethod<String>('dir');
    } on MissingPluginException {
      return null;
    }
  }
}
