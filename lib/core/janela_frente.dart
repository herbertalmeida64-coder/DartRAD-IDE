// Traz a janela do IDE para a frente (m5-ide-1-2-11): o aviso de confiança para executar não pode ficar escondido
// atrás de outra janela (no guião ficou à espera de um clique que ninguém via). Pela API do Windows (user32.dll),
// sem plugin nativo; fora do Windows, ou se a janela não se encontrar, não faz nada.
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

// A classe da janela que o `flutter create` dá à aplicação (windows/runner/win32_window.cpp).
const _runnerClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

const _swRestore = 9;
const _flashwAll = 3, _flashwTimerNoFg = 12;

final class _FlashWInfo extends Struct {
  @Uint32()
  external int cbSize;
  @IntPtr()
  external int hwnd;
  @Uint32()
  external int dwFlags;
  @Uint32()
  external int uCount;
  @Uint32()
  external int dwTimeout;
}

/// A janela de topo deste processo com a classe do runner do Flutter; 0 se não houver.
int _ownWindow(DynamicLibrary user32) {
  final findWindowEx = user32.lookupFunction<
      IntPtr Function(IntPtr, IntPtr, Pointer<Utf16>, Pointer<Utf16>),
      int Function(int, int, Pointer<Utf16>, Pointer<Utf16>)>('FindWindowExW');
  final threadProcess = user32.lookupFunction<Uint32 Function(IntPtr, Pointer<Uint32>),
      int Function(int, Pointer<Uint32>)>('GetWindowThreadProcessId');
  final cls = _runnerClass.toNativeUtf16();
  final owner = calloc<Uint32>();
  try {
    var h = 0;
    while ((h = findWindowEx(0, h, cls, nullptr)) != 0) {
      threadProcess(h, owner);
      if (owner.value == pid) return h;
    }
    return 0;
  } finally {
    calloc.free(cls);
    calloc.free(owner);
  }
}

/// Restaura a janela do IDE se estiver minimizada, pede-a à frente e faz piscar o botão na barra de tarefas (o
/// Windows pode recusar o primeiro plano a um processo que não está ativo; o piscar avisa na mesma). Devolve se a
/// janela se encontrou.
bool bringIdeWindowToFront() {
  if (!Platform.isWindows) return false;
  try {
    final user32 = DynamicLibrary.open('user32.dll');
    final h = _ownWindow(user32);
    if (h == 0) return false;
    final isIconic = user32.lookupFunction<Int32 Function(IntPtr), int Function(int)>('IsIconic');
    final showWindow = user32.lookupFunction<Int32 Function(IntPtr, Int32), int Function(int, int)>('ShowWindow');
    final setForeground =
        user32.lookupFunction<Int32 Function(IntPtr), int Function(int)>('SetForegroundWindow');
    final flash = user32.lookupFunction<Int32 Function(Pointer<_FlashWInfo>), int Function(Pointer<_FlashWInfo>)>(
        'FlashWindowEx');
    if (isIconic(h) != 0) showWindow(h, _swRestore);
    setForeground(h);
    final info = calloc<_FlashWInfo>();
    try {
      info.ref
        ..cbSize = sizeOf<_FlashWInfo>()
        ..hwnd = h
        ..dwFlags = _flashwAll | _flashwTimerNoFg
        ..uCount = 0
        ..dwTimeout = 0;
      flash(info);
    } finally {
      calloc.free(info);
    }
    return true;
  } on ArgumentError {
    return false; // (uma função que não existe nesta versão do Windows)
  }
}
