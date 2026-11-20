import 'dart:ui' show Locale;

import 'package:intl/intl.dart';

/// Formats raw result metadata with the locale captured when Findora launches.
///
/// The index keeps byte counts and modification timestamps as raw values. This
/// formatter is deliberately UI-only so its output cannot influence matching,
/// ordering, or worker protocol data.
final class ResultValueFormatter {
  ResultValueFormatter(Locale locale)
    : _localeName = locale.countryCode == null || locale.countryCode!.isEmpty
          ? locale.languageCode
          : '${locale.languageCode}_${locale.countryCode}';

  final String _localeName;

  /// Formats a raw byte count while retaining the byte unit required by the UI.
  String formatSizeBytes(int sizeBytes) {
    return '${NumberFormat.decimalPattern(_localeName).format(sizeBytes)} bytes';
  }

  /// Formats an epoch timestamp in the user's local time and launch locale.
  String formatModifiedAt(int modifiedAtEpochMs) {
    final localTime = DateTime.fromMillisecondsSinceEpoch(
      modifiedAtEpochMs,
    ).toLocal();
    return DateFormat.yMMMd(_localeName).add_jm().format(localTime);
  }
}
