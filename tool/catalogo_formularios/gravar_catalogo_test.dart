// Corrido só pelo tool/form_spec_catalog.dart (flutter test … --dart-define=FORM_SPEC_SAIDA=…).
import 'package:flutter_test/flutter_test.dart';

import 'gravar_catalogo.dart';

void main() {
  test('grava o catálogo dos formulários', () {
    const out = String.fromEnvironment('FORM_SPEC_SAIDA');
    expect(out, isNotEmpty, reason: 'falta --dart-define=FORM_SPEC_SAIDA=<ficheiro>');
    writeFormSpecCatalog(out);
  });
}
