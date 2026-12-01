import 'dart:io';

import 'package:crypto/crypto.dart';

/// A hash of [bytes], equal for equal content wherever it came from.
String contentHash(List<int> bytes) => sha1.convert(bytes).toString();

/// The [contentHash] of [file], read as a stream so the file is never held in
/// memory whole.
Future<String> fileContentHash(File file) async =>
    (await sha1.bind(file.openRead()).first).toString();
