import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/services/application_services.dart';

/// The supported desktop operating systems for native file actions.
enum DesktopPlatform { windows, macos, linux, unsupported }

/// Starts a native program with discrete executable and argument values.
///
/// Implementations must not invoke a shell. Keeping this seam explicit lets
/// tests inspect exact command arguments without launching an application.
abstract interface class ProcessLauncher {
  Future<int> run(String executable, List<String> arguments);
}

/// Runs native programs through Dart's argument-list process API.
final class LocalProcessLauncher implements ProcessLauncher {
  const LocalProcessLauncher();

  @override
  Future<int> run(String executable, List<String> arguments) async {
    final result = await Process.run(executable, arguments, runInShell: false);
    return result.exitCode;
  }
}

/// Writes text to the system clipboard.
abstract interface class ClipboardWriter {
  Future<void> writeText(String text);
}

/// Clipboard adapter backed by Flutter's desktop clipboard API.
final class FlutterClipboardWriter implements ClipboardWriter {
  const FlutterClipboardWriter();

  @override
  Future<void> writeText(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}

/// Performs platform-safe native actions for indexed file records.
///
/// File paths always remain individual process arguments. This service does
/// not check or alter displayed results; its caller decides how to present an
/// [ActionResult] failure while retaining UI state.
final class NativeFileActionService implements FileActionService {
  NativeFileActionService({
    DesktopPlatform? platform,
    ProcessLauncher? processLauncher,
    ClipboardWriter? clipboardWriter,
  }) : _platform = platform ?? _currentPlatform(),
       _processLauncher = processLauncher ?? const LocalProcessLauncher(),
       _clipboardWriter = clipboardWriter ?? const FlutterClipboardWriter();

  final DesktopPlatform _platform;
  final ProcessLauncher _processLauncher;
  final ClipboardWriter _clipboardWriter;

  @override
  Future<ActionResult> open(FileRecord record) => _runProcessAction(
    FileAction.open,
    record.absolutePath,
    _openCommand(record.absolutePath),
  );

  @override
  Future<ActionResult> reveal(FileRecord record) => _runProcessAction(
    FileAction.reveal,
    record.absolutePath,
    _revealCommand(record.absolutePath),
  );

  @override
  Future<ActionResult> copyPath(FileRecord record) async {
    final path = record.absolutePath;
    final validationFailure = _validateAbsolutePath(FileAction.copyPath, path);
    if (validationFailure != null) return validationFailure;

    try {
      await _clipboardWriter.writeText(path);
      return ActionResult.success(FileAction.copyPath, path);
    } catch (error) {
      return _failure(
        FileAction.copyPath,
        path,
        'clipboard error: ${error.runtimeType}',
      );
    }
  }

  _ProcessCommand? _openCommand(String path) => switch (_platform) {
    DesktopPlatform.windows => _ProcessCommand('explorer.exe', <String>[path]),
    DesktopPlatform.macos => _ProcessCommand('open', <String>[path]),
    DesktopPlatform.linux => _ProcessCommand('xdg-open', <String>[path]),
    DesktopPlatform.unsupported => null,
  };

  _ProcessCommand? _revealCommand(String path) => switch (_platform) {
    DesktopPlatform.windows => _ProcessCommand('explorer.exe', <String>[
      '/select,',
      path,
    ]),
    DesktopPlatform.macos => _ProcessCommand('open', <String>['-R', path]),
    DesktopPlatform.linux => _ProcessCommand('xdg-open', <String>[
      _pathContext.dirname(path),
    ]),
    DesktopPlatform.unsupported => null,
  };

  Future<ActionResult> _runProcessAction(
    FileAction action,
    String path,
    _ProcessCommand? command,
  ) async {
    final validationFailure = _validateAbsolutePath(action, path);
    if (validationFailure != null) return validationFailure;
    if (command == null) {
      return _failure(action, path, 'no supported native command is available');
    }

    try {
      final exitCode = await _processLauncher.run(
        command.executable,
        command.arguments,
      );
      if (exitCode == 0) return ActionResult.success(action, path);
      return _failure(
        action,
        path,
        'native command exited with code $exitCode',
      );
    } catch (error) {
      return _failure(
        action,
        path,
        'native command error: ${error.runtimeType}',
      );
    }
  }

  ActionResult? _validateAbsolutePath(FileAction action, String path) {
    if (_pathContext.isAbsolute(path)) return null;
    return _failure(action, path, 'path is not absolute');
  }

  p.Context get _pathContext => switch (_platform) {
    DesktopPlatform.windows => p.Context(style: p.Style.windows),
    DesktopPlatform.macos ||
    DesktopPlatform.linux ||
    DesktopPlatform.unsupported => p.Context(style: p.Style.posix),
  };

  ActionResult _failure(FileAction action, String path, String cause) {
    return ActionResult.failure(
      action,
      path,
      '${_actionName(action)} failed for "$path": $cause.',
    );
  }
}

DesktopPlatform _currentPlatform() {
  if (Platform.isWindows) return DesktopPlatform.windows;
  if (Platform.isMacOS) return DesktopPlatform.macos;
  if (Platform.isLinux) return DesktopPlatform.linux;
  return DesktopPlatform.unsupported;
}

String _actionName(FileAction action) => switch (action) {
  FileAction.open => 'Open',
  FileAction.reveal => 'Reveal',
  FileAction.copyPath => 'Copy path',
};

final class _ProcessCommand {
  _ProcessCommand(this.executable, List<String> arguments)
    : arguments = List<String>.unmodifiable(arguments);

  final String executable;
  final List<String> arguments;
}
