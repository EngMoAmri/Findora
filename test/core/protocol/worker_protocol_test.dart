import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips a restore index command', () {
    const root = '/tmp/findora';
    final record = FileRecord(
      id: '$root/example.txt',
      rootPath: root,
      absolutePath: '$root/example.txt',
      name: 'example.txt',
      extension: 'txt',
      fileType: 'TXT',
      directoryPath: root,
      sizeBytes: 42,
      modifiedAtEpochMs: 1000,
    );
    final command = RestoreIndexCommand(
      indexGeneration: 3,
      partitions: <String, RootIndexPartition>{
        root: RootIndexPartition(
          rootPath: root,
          recordsByAbsolutePath: <String, FileRecord>{record.id: record},
        ),
      },
    );

    final decoded = WorkerCommand.fromDto(command.toDto());

    expect(decoded, isA<RestoreIndexCommand>());
    final restored = decoded as RestoreIndexCommand;
    expect(restored.indexGeneration, 3);
    expect(restored.partitions[root]!.recordsByAbsolutePath[record.id], record);
  });

  test('round-trips a restore acknowledgement event', () {
    const event = IndexRestoredEvent(indexGeneration: 5, recordCount: 12);

    final decoded = WorkerEvent.fromDto(event.toDto());

    expect(decoded, isA<IndexRestoredEvent>());
    final restored = decoded as IndexRestoredEvent;
    expect(restored.indexGeneration, 5);
    expect(restored.recordCount, 12);
  });
}
