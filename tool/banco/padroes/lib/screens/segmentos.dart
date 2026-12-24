// Casos reduzidos do `SegmentedButton` do Material 3 → TSegmentedButton.
//
// O feitio é o dos ecrãs reais do banco (um período de relatório, dia ou semana numa agenda, a
// área de uma ficha, o tema nas definições). Escritos de raiz. Cada ecrã mostra por baixo, em
// texto, o que está escolhido: é por aí que o teste de comportamento compara com o original.
import 'package:flutter/material.dart';

enum Period { month, quarter, year, custom }

/// 1. Opções fixas com texto fixo e uma escolha; o valor é um enum. O último segmento tem um
/// ícone, e escolhê-lo faz mais uma coisa além de mudar o estado.
class PeriodScreen extends StatefulWidget {
  const PeriodScreen({super.key});

  @override
  State<PeriodScreen> createState() => _PeriodScreenState();
}

class _PeriodScreenState extends State<PeriodScreen> {
  Period _period = Period.quarter;
  int _picks = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Relatório')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<Period>(
            segments: const [
              ButtonSegment(value: Period.month, label: Text('Mês')),
              ButtonSegment(value: Period.quarter, label: Text('Trimestre')),
              ButtonSegment(value: Period.year, label: Text('Ano')),
              ButtonSegment(value: Period.custom, label: Text('Datas'), icon: Icon(Icons.date_range)),
            ],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (v) {
              setState(() => _period = v.first);
              if (v.first == Period.custom) setState(() => _picks++);
            },
          ),
          const SizedBox(height: 12),
          Text('Período: ${_period.name}'),
          Text('Datas pedidas: $_picks'),
        ],
      ),
    );
  }
}

/// 2. Dois segmentos para um `bool`, e o botão desligado enquanto o ecrã está trancado
/// (`onSelectionChanged: cond ? null : …`).
class DayWeekScreen extends StatefulWidget {
  const DayWeekScreen({super.key});

  @override
  State<DayWeekScreen> createState() => _DayWeekScreenState();
}

class _DayWeekScreenState extends State<DayWeekScreen> {
  bool _week = false;
  bool _locked = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Dia')),
              ButtonSegment(value: true, label: Text('Semana')),
            ],
            selected: {_week},
            onSelectionChanged: _locked ? null : (s) => setState(() => _week = s.first),
          ),
          const SizedBox(height: 12),
          Text(_week ? 'A ver a semana' : 'A ver o dia'),
          SwitchListTile(title: const Text('Trancar'), value: _locked, onChanged: (v) => setState(() => _locked = v)),
        ],
      ),
    );
  }
}

/// 3. As opções vêm de uma lista (`for`), com o texto e o valor tirados de cada elemento.
class AreaScreen extends StatefulWidget {
  const AreaScreen({super.key});

  @override
  State<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends State<AreaScreen> {
  static const _areas = [('a1', 'Sala'), ('a2', 'Estúdio'), ('a3', 'Loja')];
  String _areaId = 'a2';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ficha')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [for (final a in _areas) ButtonSegment(value: a.$1, label: Text(a.$2))],
            selected: {_areaId},
            onSelectionChanged: (s) => setState(() => _areaId = s.first),
          ),
          const SizedBox(height: 12),
          Text('Área: $_areaId'),
        ],
      ),
    );
  }
}

/// 4. Várias escolhas ao mesmo tempo: o estado é um `Set`.
class SizesScreen extends StatefulWidget {
  const SizesScreen({super.key});

  @override
  State<SizesScreen> createState() => _SizesScreenState();
}

class _SizesScreenState extends State<SizesScreen> {
  Set<String> _sizes = {'M'};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tamanhos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'S', label: Text('S')),
              ButtonSegment(value: 'M', label: Text('M')),
              ButtonSegment(value: 'L', label: Text('L')),
            ],
            selected: _sizes,
            multiSelectionEnabled: true,
            emptySelectionAllowed: true,
            onSelectionChanged: (s) => setState(() => _sizes = s),
          ),
          const SizedBox(height: 12),
          Text('Escolhidos: ${(_sizes.toList()..sort()).join(' ')}'),
        ],
      ),
    );
  }
}

/// 5. Fica em código copiado, de propósito: com uma só escolha e `emptySelectionAllowed`, o
/// original pode não ter nada escolhido, e o TSegmentedButton de uma escolha mostra sempre uma.
class OptionalScreen extends StatefulWidget {
  const OptionalScreen({super.key});

  @override
  State<OptionalScreen> createState() => _OptionalScreenState();
}

class _OptionalScreenState extends State<OptionalScreen> {
  String? _who;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Marcação')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ana', label: Text('Ana')),
              ButtonSegment(value: 'rui', label: Text('Rui')),
            ],
            selected: {?_who},
            emptySelectionAllowed: true,
            onSelectionChanged: (s) => setState(() => _who = s.firstOrNull),
          ),
          const SizedBox(height: 12),
          Text('Com: ${_who ?? 'ninguém'}'),
        ],
      ),
    );
  }
}
