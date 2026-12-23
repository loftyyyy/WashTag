import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<XFile> buildSummaryCsvFile(String fileName, String csv) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$fileName');
  await file.writeAsString(csv);
  return XFile(file.path, mimeType: 'text/csv', name: fileName);
}
