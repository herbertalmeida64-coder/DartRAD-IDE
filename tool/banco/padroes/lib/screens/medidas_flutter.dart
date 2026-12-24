// Casos reduzidos das medidas dos botões e dos campos do Flutter (fidelidade do banco todo,
// 05/12/2026). Escritos de raiz, com os widgets do Material 3 sem tema próprio:
//
//  1. MetricsButtonsScreen: os quatro botões do Material numa coluna. No Flutter cada um tem 40
//     de altura e 48 de área de toque (no telemóvel), e 12 (TextButton) ou 24 px de margem dos
//     lados; o TButton compacto do DartRAD tinha 40 de caixa e 6 de margem. Os textos ficavam
//     mais acima e mais à esquerda do que no original.
//  2. MetricsFieldsScreen: um campo com labelText e outro com hintText. O labelText do Flutter
//     fica dentro do campo vazio e sobe para a borda quando se escreve; o importador punha-o no
//     TextHint, e o campo denso do DartRAD tem 40 de altura em vez de 56.
import 'package:flutter/material.dart';

// 1 ------------------------------------------------------------------------------------------

class MetricsButtonsScreen extends StatelessWidget {
  const MetricsButtonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton(onPressed: () {}, child: const Text('Texto')),
            FilledButton(onPressed: () {}, child: const Text('Cheio')),
            ElevatedButton(onPressed: () {}, child: const Text('Elevado')),
            OutlinedButton(onPressed: () {}, child: const Text('Contorno')),
            const Text('Fim dos botões'),
          ],
        ),
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class MetricsFieldsScreen extends StatelessWidget {
  const MetricsFieldsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(decoration: InputDecoration(labelText: 'Nome')),
            TextField(decoration: InputDecoration(hintText: 'Procurar')),
            Text('Fim dos campos'),
          ],
        ),
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------
//
// TonalButtonsScreen: FilledButton.tonalIcon (o "Ler a política completa" da Privacidade de
// uma app real) e FilledButton.tonal. O botão com ícone saía sem texto (o importador só lia o `label`
// dos construtores `icon` e `extended`), e os dois com a cor do FilledButton normal.
class TonalButtonsScreen extends StatelessWidget {
  const TonalButtonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.tonalIcon(
            onPressed: () {},
            icon: const Icon(Icons.open_in_new),
            label: const Text('Ler a política completa'),
          ),
          FilledButton.tonal(onPressed: () {}, child: const Text('Mais tarde')),
        ],
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------
//
// SegmentsCounterScreen (ronda de uma app real, Definições e Equipe): um SegmentedButton (no Flutter,
// 40 px com 48 de área de toque no telemóvel; saía com 40 fixos) e um campo com maxLength, cujo
// contador "0/120" o Flutter mostra por baixo (o campo tem 76 px; saía sem contador, com 56).
class SegmentsCounterScreen extends StatefulWidget {
  const SegmentsCounterScreen({super.key});

  @override
  State<SegmentsCounterScreen> createState() => _SegmentsCounterScreenState();
}

class _SegmentsCounterScreenState extends State<SegmentsCounterScreen> {
  String _theme = 'claro';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'claro', label: Text('Claro')),
              ButtonSegment(value: 'escuro', label: Text('Escuro')),
            ],
            selected: {_theme},
            onSelectionChanged: (s) => setState(() => _theme = s.first),
          ),
          const Text('Depois dos segmentos'),
          const TextField(maxLength: 120, decoration: InputDecoration(labelText: 'Mensagem')),
          const Text('Depois do campo'),
        ],
      ),
    );
  }
}

// 5 ------------------------------------------------------------------------------------------
//
// HelperFieldScreen (ronda de uma app real, Senha): um campo com helperText que é um texto com
// interpolação. O texto de ajuda perdia-se (só passava um texto escrito).
const kMinPassword = 8;

class HelperFieldScreen extends StatelessWidget {
  const HelperFieldScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            decoration: InputDecoration(labelText: 'Nova senha', helperText: 'Mínimo $kMinPassword caracteres'),
          ),
          Text('Depois do campo'),
        ],
      ),
    );
  }
}

// 6 ------------------------------------------------------------------------------------------
//
// WideFieldScreen (ronda de uma app real, Senha a 1280 px): campos numa Column que não estica (ao
// centro), um deles dentro de um Padding, ao lado de um texto. No Flutter um TextField ocupa a
// largura toda da coluna; o importador deixava-os com os 360 de omissão, e a 1280 px o texto de
// ajuda partia-se em duas linhas.
class WideFieldScreen extends StatelessWidget {
  const WideFieldScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Mude a senha'),
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TextField(decoration: InputDecoration(labelText: 'Nova senha')),
            ),
            TextField(decoration: InputDecoration(labelText: 'Repita a senha')),
          ],
        ),
      ),
    );
  }
}

// 7 ------------------------------------------------------------------------------------------
//
// ExtendedFabScreen (padroes/FormFabState na medida): um FloatingActionButton.extended. No
// Flutter tem 56 de altura; o TButton saía com 40.
class ExtendedFabScreen extends StatelessWidget {
  const ExtendedFabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Text('Contas'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        icon: const Icon(Icons.add),
        label: const Text('Nova conta'),
      ),
    );
  }
}
