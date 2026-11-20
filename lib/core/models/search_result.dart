import 'file_record.dart';
import 'model_helpers.dart';
import 'search_sort_key.dart';

enum SearchMatchKind {
  namePrefixSubstring,
  nameSubstring,
  directorySubstring,
  fuzzy,
}

/// A record matched by the worker. No filesystem access occurs when rendering it.
final class SearchResult {
  const SearchResult({
    required this.record,
    required this.matchKind,
    required this.sortKey,
  });

  final FileRecord record;
  final SearchMatchKind matchKind;
  final SearchSortKey sortKey;

  Map<String, Object?> toDto() => <String, Object?>{
    'record': record.toDto(),
    'matchKind': matchKind.name,
    'sortKey': sortKey.toDto(),
  };

  factory SearchResult.fromDto(Map<Object?, Object?> dto) => SearchResult(
    record: FileRecord.fromDto(readModelMap(dto['record'], 'record')),
    matchKind: modelEnumByName(
      SearchMatchKind.values,
      readModelString(dto, 'matchKind'),
      'matchKind',
    ),
    sortKey: SearchSortKey.fromDto(readModelMap(dto['sortKey'], 'sortKey')),
  );

  @override
  bool operator ==(Object other) =>
      other is SearchResult &&
      record == other.record &&
      matchKind == other.matchKind &&
      sortKey == other.sortKey;

  @override
  int get hashCode => Object.hash(record, matchKind, sortKey);
}
