import 'dart:io';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'local_database.dart';

Future<LocalDatabase?> openStorage() async {
  if (!Platform.isAndroid) return null;
  try {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}/local_store/thawabiti.sqlite');
    await file.parent.create(recursive: true);
    return await LocalDatabase.open(NativeDatabase.createInBackground(file));
  } on StorageFailure {
    rethrow;
  } catch (_) {
    throw StorageFailure.open;
  }
}
