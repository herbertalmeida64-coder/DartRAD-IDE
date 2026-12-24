// Casos reduzidos do Justify do TFlowPanel: onde ficam os filhos, no sentido em que fluem,
// quando sobra espaço. É o `mainAxisAlignment` de uma Row ou de uma Column e o `alignment` de
// um Wrap (start, center, end, spaceBetween, spaceAround e spaceEvenly; os dois últimos desde a
// m4-importador-1-2-35).
//
// 1: linhas numa lista (que as estica): ao centro, ao fim, repartido.
// 2: a coluna que é o corpo da página, ao centro.
// 3: a mesma coluna dentro de um Padding, repartida (em cima, no meio, em baixo).
// 4: dentro de um SafeArea, ao fim.
// 5: Wraps numa lista.
// 6: Center(child: Column(mainAxisAlignment: center)), o ecrã do contador.
// 7: a coluna no Expanded de outra coluna: fica ao centro do que sobra.
// 8: a coluna dentro de um cartão que ocupa a página.
import 'package:flutter/material.dart';

/// 1. Linhas numa lista. A lista estica cada linha à largura toda; o que sobra reparte-se como
/// o `mainAxisAlignment` manda.
class JustifyRowsScreen extends StatelessWidget {
  const JustifyRowsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Linhas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Icon(Icons.info_outline), SizedBox(width: 8), Text('Ao centro')],
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [Text('Cancelar'), SizedBox(width: 8), Text('Guardar')],
          ),
          const SizedBox(height: 12),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Total'), Text('12 euros')]),
          const SizedBox(height: 12),
          const Row(mainAxisAlignment: MainAxisAlignment.start, children: [Text('Ao início'), Text('e logo a seguir')]),
          const SizedBox(height: 12),
          const Row(children: [Text('Sem nada'), Text('e encostado')]),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [Text('Espalhado um'), Text('Espalhado dois')],
          ),
        ],
      ),
    );
  }
}

/// 2. A coluna é o corpo da página: ocupa a altura toda e põe os filhos a meio.
class JustifyColumnScreen extends StatelessWidget {
  const JustifyColumnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vazio')),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Nada por aqui', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          const Text('Volta mais tarde', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// 3. A coluna dentro de um Padding, com o espaço repartido: o primeiro em cima, o último em
/// baixo e o outro a meio.
class JustifyPaddedScreen extends StatelessWidget {
  const JustifyPaddedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Repartido')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Text('Em cima'), Text('No meio'), Text('Em baixo')],
        ),
      ),
    );
  }
}

/// 4. Dentro de um SafeArea, encostada ao fim (o rodapé de um ecrã de entrada).
class JustifyEndScreen extends StatelessWidget {
  const JustifyEndScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ao fim')),
      body: const SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Text('Versão 1.0'), Text('Feito à mão')],
        ),
      ),
    );
  }
}

/// 5. Wraps numa lista: as etiquetas ao centro, ao fim e repartidas.
class JustifyWrapScreen extends StatelessWidget {
  const JustifyWrapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etiquetas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [Text('Centro um'), Text('Centro dois')]),
          SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.end, spacing: 8, children: [Text('Fim um'), Text('Fim dois')]),
          SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [Text('Repartido um'), Text('Repartido dois')],
          ),
          SizedBox(height: 12),
          Wrap(spacing: 8, children: [Text('Início um'), Text('Início dois')]),
        ],
      ),
    );
  }
}

/// 6. O ecrã do contador de um projeto novo: Center com uma coluna que põe os filhos a meio.
class JustifyCounterScreen extends StatefulWidget {
  const JustifyCounterScreen({super.key});

  @override
  State<JustifyCounterScreen> createState() => _JustifyCounterScreenState();
}

class _JustifyCounterScreenState extends State<JustifyCounterScreen> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contador')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Carregaste no botão estas vezes:'),
            Text('$_count'),
            TextButton(onPressed: () => setState(() => _count++), child: const Text('Mais uma')),
          ],
        ),
      ),
    );
  }
}

/// 7. Uma coluna no Expanded de outra: fica com o que sobra da altura e põe o filho a meio.
class JustifyExpandedScreen extends StatelessWidget {
  const JustifyExpandedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('O resto')),
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Cabeçalho'),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Text('No meio do resto')],
            ),
          ),
          Text('Rodapé'),
        ],
      ),
    );
  }
}

/// 8. A coluna dentro de um cartão que ocupa a página (um indicador numa grelha): o cartão dá-lhe
/// a altura toda e ela põe os filhos a meio.
class JustifyCardScreen extends StatelessWidget {
  const JustifyCardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Indicador')),
      body: const Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Text('Vendas do mês'), Text('120 euros')],
          ),
        ),
      ),
    );
  }
}
