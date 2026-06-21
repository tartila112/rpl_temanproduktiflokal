import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<String?> saveFile(String filename, List<int> bytes) async {
  final dir  = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes);
  return file.path;
}
