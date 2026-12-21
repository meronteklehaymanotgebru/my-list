import 'dart:io';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

Future<AppDatabase> openAppDatabase() async {
  final folder = await getApplicationDocumentsDirectory();
  final file = File('${folder.path}/my_list.sqlite');
  return AppDatabase(NativeDatabase.createInBackground(file));
}
