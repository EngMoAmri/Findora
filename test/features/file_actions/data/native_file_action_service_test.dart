import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/file_actions/data/native_file_action_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NativeFileActionService process commands', () {
    test(
      'uses Windows Explorer argument lists to open and reveal a file',
      () async {
        final launcher = _RecordingProcessLauncher();
        final service = NativeFileActionService(
          platform: DesktopPlatform.windows,
          processLauncher: launcher,
        );
        final record = _record(r'C:\Work Files\draft & notes.txt');

        expect((await service.open(record)).succeeded, isTrue);
        expect((await service.reveal(record)).succeeded, isTrue);

        expect(launcher.calls, <_ProcessCall>[
          _ProcessCall('explorer.exe', <String>[record.absolutePath]),
          _ProcessCall('explorer.exe', <String>[
            '/select,',
            record.absolutePath,
          ]),
        ]);
      },
    );

    test(
      'uses macOS open commands with separate reveal and path arguments',
      () async {
        final launcher = _RecordingProcessLauncher();
        final service = NativeFileActionService(
          platform: DesktopPlatform.macos,
          processLauncher: launcher,
        );
        final record = _record('/Users/alex/Work Files/draft & notes.txt');

        await service.open(record);
        await service.reveal(record);

        expect(launcher.calls, <_ProcessCall>[
          _ProcessCall('open', <String>[record.absolutePath]),
          _ProcessCall('open', <String>['-R', record.absolutePath]),
        ]);
      },
    );

    test(
      'uses xdg-open with the file then containing directory on Linux',
      () async {
        final launcher = _RecordingProcessLauncher();
        final service = NativeFileActionService(
          platform: DesktopPlatform.linux,
          processLauncher: launcher,
        );
        final record = _record('/home/alex/Work Files/draft & notes.txt');

        await service.open(record);
        await service.reveal(record);

        expect(launcher.calls, <_ProcessCall>[
          _ProcessCall('xdg-open', <String>[record.absolutePath]),
          _ProcessCall('xdg-open', <String>['/home/alex/Work Files']),
        ]);
      },
    );
  });

  test(
    'copies the absolute path through the Flutter clipboard adapter seam',
    () async {
      final clipboard = _RecordingClipboardWriter();
      final record = _record('/home/alex/report.txt');
      final service = NativeFileActionService(
        platform: DesktopPlatform.linux,
        clipboardWriter: clipboard,
      );

      final result = await service.copyPath(record);

      expect(
        result,
        ActionResult.success(FileAction.copyPath, record.absolutePath),
      );
      expect(clipboard.text, record.absolutePath);
    },
  );

  test(
    'returns an action-specific failure with path for exit and clipboard errors',
    () async {
      final record = _record('/home/alex/report.txt');
      final processService = NativeFileActionService(
        platform: DesktopPlatform.linux,
        processLauncher: _RecordingProcessLauncher(exitCode: 7),
      );
      final clipboardService = NativeFileActionService(
        platform: DesktopPlatform.linux,
        clipboardWriter: _RecordingClipboardWriter(throwsError: true),
      );

      final processFailure = await processService.reveal(record);
      final clipboardFailure = await clipboardService.copyPath(record);

      expect(processFailure.succeeded, isFalse);
      expect(processFailure.action, FileAction.reveal);
      expect(processFailure.absolutePath, record.absolutePath);
      expect(
        processFailure.message,
        contains('Reveal failed for "${record.absolutePath}"'),
      );
      expect(clipboardFailure.succeeded, isFalse);
      expect(clipboardFailure.action, FileAction.copyPath);
      expect(clipboardFailure.absolutePath, record.absolutePath);
      expect(
        clipboardFailure.message,
        contains('Copy path failed for "${record.absolutePath}"'),
      );
    },
  );

  test('rejects a relative path without launching a native process', () async {
    final launcher = _RecordingProcessLauncher();
    final record = _record('reports/report.txt');
    final service = NativeFileActionService(
      platform: DesktopPlatform.linux,
      processLauncher: launcher,
    );

    final result = await service.open(record);

    expect(result.succeeded, isFalse);
    expect(result.action, FileAction.open);
    expect(result.absolutePath, record.absolutePath);
    expect(
      result.message,
      contains('Open failed for "${record.absolutePath}"'),
    );
    expect(launcher.calls, isEmpty);
  });
}

FileRecord _record(String absolutePath) => FileRecord(
  id: absolutePath,
  rootPath: absolutePath,
  absolutePath: absolutePath,
  name: 'report.txt',
  extension: 'txt',
  fileType: 'TXT file',
  directoryPath: absolutePath,
  sizeBytes: 1,
  modifiedAtEpochMs: 0,
);

final class _RecordingProcessLauncher implements ProcessLauncher {
  _RecordingProcessLauncher({this.exitCode = 0});

  final int exitCode;
  final List<_ProcessCall> calls = <_ProcessCall>[];

  @override
  Future<int> run(String executable, List<String> arguments) async {
    calls.add(_ProcessCall(executable, arguments));
    return exitCode;
  }
}

final class _RecordingClipboardWriter implements ClipboardWriter {
  _RecordingClipboardWriter({this.throwsError = false});

  final bool throwsError;
  String? text;

  @override
  Future<void> writeText(String value) async {
    if (throwsError) throw StateError('clipboard unavailable');
    text = value;
  }
}

final class _ProcessCall {
  _ProcessCall(this.executable, List<String> arguments)
    : arguments = List<String>.unmodifiable(arguments);

  final String executable;
  final List<String> arguments;

  @override
  bool operator ==(Object other) =>
      other is _ProcessCall &&
      executable == other.executable &&
      _sameArguments(arguments, other.arguments);

  @override
  int get hashCode => Object.hash(executable, Object.hashAll(arguments));
}

bool _sameArguments(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}
