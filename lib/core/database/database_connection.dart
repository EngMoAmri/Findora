import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'findora_database.dart';

Future<FindoraDatabase> openFindoraDatabase({File? databaseFile}) async {
  final file = databaseFile ?? await _defaultDatabaseFile();
  await file.parent.create(recursive: true);

  final executor = NativeDatabase.createInBackground(
    file,
    setup: (database) {
      database.execute('PRAGMA journal_mode = WAL');
      database.execute('PRAGMA synchronous = NORMAL');
    },
  );
  return FindoraDatabase(executor);
}

Future<File> _defaultDatabaseFile() async {
  final supportDirectory = await getApplicationSupportDirectory();
  return File(p.join(supportDirectory.path, 'findora', 'findora.sqlite'));
}
