// As marcas {0}, {1}… de um texto trocadas pelos valores, numa só passagem (sem Flutter: também a usa
// a referência da Ajuda, em lib/core).

final _marca = RegExp(r'\{(\d+)\}');

/// [text] com cada {N} trocado por [args][N]. Numa só passagem: um valor que traga «{1}» fica como
/// está. Um {N} sem valor (ou com um número que não cabe num int) fica no texto.
String preencheMarcas(String text, List<Object?> args) => text.replaceAllMapped(_marca, (m) {
      final i = int.tryParse(m.group(1)!);
      return i != null && i < args.length ? '${args[i]}' : m.group(0)!;
    });
/// Uma mensagem do core que se traduz no ecrã: o texto em português com marcas {0}… ([modelo]) e
/// os valores. Dada como valor ao trf, traduz-se também (ex.: `trf('Versão {0}', [versao])`).
abstract interface class ComMarcas {
  String get modelo;
  List<Object?> get valores;
}

/// Uma [FormatException] do core com marcas: a message é o texto em português já preenchido e o
/// ecrã traduz o [modelo] (dada como valor a um trf).
class FormatoComMarcas extends FormatException implements ComMarcas {
  FormatoComMarcas(this.modelo, [this.valores = const []]) : super(preencheMarcas(modelo, valores));

  @override
  final String modelo;
  @override
  final List<Object?> valores;

  /// Só o texto (sem «FormatException: »): é o que entra quando vai como valor de outra mensagem.
  @override
  String toString() => message;
}
