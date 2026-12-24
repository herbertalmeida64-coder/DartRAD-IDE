// Casos reduzidos da m4-importador-1-1-49 (textos vivos com argumentos mutáveis): o pai muda por dentro
// um objeto que passa ao filho e faz setState. No Flutter o filho recebe o didUpdateWidget e o build
// corre outra vez com o mesmo objeto: o texto atualiza, e o que se escreveu num campo dele fica.
import 'package:flutter/material.dart';

// (o construtor declarado faz dele uma classe de dados para o portão: o FormMostraVivo e o
// FormCampoVivo abrem com um `Contador()` de exemplo)
class Contador {
  Contador();

  int n = 0;
}

/// a) Um filho sem estado (no DartRAD, um cartão em código) que lê o objeto.
class MostraVivo extends StatelessWidget {
  const MostraVivo({super.key, required this.c});
  final Contador c;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Cartão vai em ${c.n}'),
      const TextField(decoration: InputDecoration(labelText: 'Nota do cartão')),
    ],
  );
}

class VivosCartaoScreen extends StatefulWidget {
  const VivosCartaoScreen({super.key});

  @override
  State<VivosCartaoScreen> createState() => _VivosCartaoScreenState();
}

class _VivosCartaoScreenState extends State<VivosCartaoScreen> {
  final c = Contador();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cartão vivo')),
    body: Column(
      children: [
        MostraVivo(c: c),
        ElevatedButton(onPressed: () => setState(() => c.n++), child: const Text('Mais')),
      ],
    ),
  );
}

/// b) Um filho com estado próprio (no DartRAD, uma moldura): o campo dele guarda o que se escreveu.
class CampoVivo extends StatefulWidget {
  const CampoVivo({super.key, required this.c});
  final Contador c;

  @override
  State<CampoVivo> createState() => _CampoVivoState();
}

class _CampoVivoState extends State<CampoVivo> {
  final _nota = TextEditingController();

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Moldura vai em ${widget.c.n}'),
      TextField(controller: _nota, decoration: const InputDecoration(labelText: 'Nota da moldura')),
    ],
  );
}

class VivosMolduraScreen extends StatefulWidget {
  const VivosMolduraScreen({super.key});

  @override
  State<VivosMolduraScreen> createState() => _VivosMolduraScreenState();
}

class _VivosMolduraScreenState extends State<VivosMolduraScreen> {
  final c = Contador();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Moldura viva')),
    body: Column(
      children: [
        CampoVivo(c: c),
        ElevatedButton(onPressed: () => setState(() => c.n++), child: const Text('Mais')),
      ],
    ),
  );
}

/// c) Argumentos que não mudam por dentro (um texto e um número): o filho fica como está.
class EtiquetaFixa extends StatelessWidget {
  const EtiquetaFixa({super.key, required this.texto, required this.n});
  final String texto;
  final int n;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$texto $n'),
      const TextField(decoration: InputDecoration(labelText: 'Nota fixa')),
    ],
  );
}

class VivosFixoScreen extends StatefulWidget {
  const VivosFixoScreen({super.key});

  @override
  State<VivosFixoScreen> createState() => _VivosFixoScreenState();
}

class _VivosFixoScreenState extends State<VivosFixoScreen> {
  int vezes = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fixo')),
    body: Column(
      children: [
        const EtiquetaFixa(texto: 'Sempre', n: 7),
        ElevatedButton(onPressed: () => setState(() => vezes++), child: Text('Carregado $vezes')),
      ],
    ),
  );
}

/// d) Uma lista de itens em que um item muda por dentro (`tarefa.feita = true; setState(…)`): a lista e
/// os itens são os mesmos objetos. No DartRAD, a Lista posta pelo _put.
class Tarefa {
  Tarefa(this.nome);
  final String nome;
  bool feita = false;
}

class LinhaTarefa extends StatelessWidget {
  const LinhaTarefa({super.key, required this.t});
  final Tarefa t;

  @override
  Widget build(BuildContext context) => Text('${t.nome}: ${t.feita ? 'feita' : 'por fazer'}');
}

class VivosListaScreen extends StatefulWidget {
  const VivosListaScreen({super.key});

  @override
  State<VivosListaScreen> createState() => _VivosListaScreenState();
}

class _VivosListaScreenState extends State<VivosListaScreen> {
  final tarefas = [Tarefa('Lavar'), Tarefa('Pintar')];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lista viva')),
    body: Column(
      children: [
        for (final t in tarefas) LinhaTarefa(t: t),
        ElevatedButton(onPressed: () => setState(() => tarefas.first.feita = true), child: const Text('Feita')),
      ],
    ),
  );
}

