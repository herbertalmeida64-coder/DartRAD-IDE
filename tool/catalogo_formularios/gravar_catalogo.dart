// Grava o formSpecCatalog() tal e qual. Precisa do dart:ui (o assistente importa-o), por isso
// corre dentro do `flutter test` que o tool/form_spec_catalog.dart lança.
import 'dart:io';

import 'package:dartrad_studio/assistant/form_from_description.dart';

void writeFormSpecCatalog(String path) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(formSpecCatalog());
}
