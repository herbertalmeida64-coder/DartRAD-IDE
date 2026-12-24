// Uma unidade de uma app gerada com funções de topo chamadas tr e trf, como o lib/app/textos.dart
// da prova do zero (ou o tr de um pacote). Serve ao test/traducao_designer_test.dart: a app importa
// isto e o runtime juntos, sem hide, e tem de compilar.
String tr(String pt) => 'app:$pt';

String trf(String pt, List<Object> args) {
  var s = tr(pt);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}
