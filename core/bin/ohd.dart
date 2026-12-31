import 'dart:convert';
import 'dart:io';

import 'package:horn_kern/src/io/cli.dart';

Future<void> main(List<String> a) async {
  stdout.encoding = utf8;
  stderr.encoding = utf8;
  try {
    final c = await kommandozeile(a);
    await stdout.flush();
    exit(c);
  } on FileSystemException {
    exit(0); // Ausgabe wurde abgeschnitten, z. B. durch "| head"
  }
}
