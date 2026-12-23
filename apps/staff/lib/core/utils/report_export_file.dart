import 'package:share_plus/share_plus.dart';

import 'report_export_file_web.dart'
    if (dart.library.io) 'report_export_file_io.dart'
    as platform;

Future<XFile> buildSummaryCsvFile(String fileName, String csv) =>
    platform.buildSummaryCsvFile(fileName, csv);
