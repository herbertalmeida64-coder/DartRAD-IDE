// A linha de uma tarefa, usada pelo SectionRowsScreen (abrir_com_dados.dart, caso 4). Fica noutro
// ficheiro de propósito: um widget da app vindo de outro ficheiro entra no formulário dentro de
// um TWidgetHost, como o TaskRow do date_planner. Precisa de uns 60 px de largura (o botão).
import 'package:flutter/cupertino.dart';

class TaskLine extends StatefulWidget {
  const TaskLine({super.key, required this.text, required this.editing});
  final String text;
  final bool editing;

  @override
  State<TaskLine> createState() => _TaskLineState();
}

class _TaskLineState extends State<TaskLine> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CupertinoButton(
          onPressed: widget.editing ? () => setState(() => _done = !_done) : null,
          child: Icon(_done ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle),
        ),
        Expanded(child: Text(widget.text)),
      ],
    );
  }
}
