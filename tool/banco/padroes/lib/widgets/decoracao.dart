// A decoração dos campos da app, numa função de outro ficheiro (como a textFieldDecoration do
// dynamic_theme): para o importador, o campo só tem `decoration: fieldDecoration('…')`.
import 'package:flutter/material.dart';

InputDecoration fieldDecoration(String hintText) {
  return InputDecoration(hintText: hintText, border: const OutlineInputBorder());
}
