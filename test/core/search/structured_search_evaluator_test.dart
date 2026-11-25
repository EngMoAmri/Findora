import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/search_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('filters video records and orders them by size descending', () {
    final records = <FileRecord>[
      _record('/root/clip-small.mp4', extension: 'mp4', size: 10),
      _record('/root/clip-large.mkv', extension: 'mkv', size: 100),
      _record('/root/notes.txt', extension: 'txt', size: 1000),
    ];
    final query = StructuredSearchQuery(
      nameTerms: const <String>[],
      extensions: const <String>['mp4', 'mkv'],
      modifiedFromEpochMs: null,
      modifiedUntilEpochMs: null,
      sort: StructuredSearchSort.sizeDescending,
      confidence: 1,
      understood: true,
    );

    final evaluation = const SearchEvaluator().evaluateStructured(
      records,
      query,
    );

    expect(
      evaluation.orderedResults.map((result) => result.record.name),
      <String>['clip-large.mkv', 'clip-small.mp4'],
    );
  });

  test('matches structured filename terms without directory-only matches', () {
    final records = <FileRecord>[
      _record('/root/homework/report.txt', extension: 'txt', size: 1),
      _record('/root/homework/notes.txt', extension: 'txt', size: 1),
      _record('/root/other/homework-plan.txt', extension: 'txt', size: 1),
    ];
    final query = StructuredSearchQuery(
      nameTerms: const <String>['homework'],
      extensions: const <String>[],
      modifiedFromEpochMs: null,
      modifiedUntilEpochMs: null,
      sort: StructuredSearchSort.relevance,
      confidence: 1,
      understood: true,
    );

    final evaluation = const SearchEvaluator().evaluateStructured(
      records,
      query,
    );

    expect(
      evaluation.orderedResults.map((result) => result.record.name),
      <String>['homework-plan.txt'],
    );
  });
}

FileRecord _record(
  String path, {
  required String extension,
  required int size,
}) {
  final directory = path.substring(0, path.lastIndexOf('/'));
  return FileRecord(
    id: path,
    rootPath: '/root',
    absolutePath: path,
    name: path.substring(path.lastIndexOf('/') + 1),
    extension: extension,
    fileType: extension.toUpperCase(),
    directoryPath: directory,
    sizeBytes: size,
    modifiedAtEpochMs: 1,
  );
}
