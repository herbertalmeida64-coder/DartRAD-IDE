// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: JANELA, parte do Windows (ver dartrad_window.dart).
// Muda o título da janela pela API do Windows (user32.dll), sem plugin nativo.
// Este ficheiro só é importado onde existe dart:ffi; fora do Windows não faz nada.
// =============================================================================
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

// A classe da janela que o `flutter create` dá à aplicação (windows/runner/win32_window.cpp).
const _runnerClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

final DynamicLibrary _user32 = DynamicLibrary.open('user32.dll');

final int Function(int parent, int after, Pointer<Utf16> cls, Pointer<Utf16> title) _findWindowEx = _user32
    .lookupFunction<
      IntPtr Function(IntPtr, IntPtr, Pointer<Utf16>, Pointer<Utf16>),
      int Function(int, int, Pointer<Utf16>, Pointer<Utf16>)
    >('FindWindowExW');

final int Function(int hwnd, Pointer<Uint32> pid) _getWindowThreadProcessId = _user32
    .lookupFunction<Uint32 Function(IntPtr, Pointer<Uint32>), int Function(int, Pointer<Uint32>)>(
      'GetWindowThreadProcessId',
    );

final int Function(int hwnd, Pointer<Utf16> text) _setWindowText = _user32
    .lookupFunction<Int32 Function(IntPtr, Pointer<Utf16>), int Function(int, Pointer<Utf16>)>('SetWindowTextW');

final int Function(int hwnd) _isWindow = _user32.lookupFunction<Int32 Function(IntPtr), int Function(int)>('IsWindow');

int _hwnd = 0;

/// A janela principal deste processo: a primeira janela de topo com a classe do runner
/// do Flutter que pertence a este processo. 0 se não houver.
int _findWindow() {
  final cls = _runnerClass.toNativeUtf16();
  final owner = calloc<Uint32>();
  try {
    var h = 0;
    while ((h = _findWindowEx(0, h, cls, nullptr)) != 0) {
      _getWindowThreadProcessId(h, owner);
      if (owner.value == pid) return h;
    }
    return 0;
  } finally {
    calloc.free(cls);
    calloc.free(owner);
  }
}

/// Põe [title] na barra de título da janela da aplicação. Devolve false se não é
/// Windows ou se a janela não se encontra (um runner com outra classe de janela).
bool radSetNativeWindowTitle(String title) {
  if (!Platform.isWindows) return false;
  if (_hwnd == 0 || _isWindow(_hwnd) == 0) _hwnd = _findWindow();
  if (_hwnd == 0) return false;
  final text = title.toNativeUtf16();
  try {
    return _setWindowText(_hwnd, text) != 0;
  } finally {
    calloc.free(text);
  }
}
