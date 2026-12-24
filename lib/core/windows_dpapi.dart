// A proteção de dados do Windows (DPAPI, âmbito do utilizador) chamada diretamente, sem lançar
// processos. O formato é o do .NET ProtectedData sem entropia: o que as versões anteriores gravaram
// pelo PowerShell continua a ler-se.
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import 'windows_tools.dart';

/// O DATA_BLOB do wincrypt.h.
final class _Blob extends Struct {
  @Uint32()
  external int size;
  external Pointer<Uint8> data;
}

// A descrição, a entropia, o reservado e o pedido ao utilizador vão sempre nulos.
typedef _CryptC = Int32 Function(
    Pointer<_Blob>, Pointer<Void>, Pointer<_Blob>, Pointer<Void>, Pointer<Void>, Uint32, Pointer<_Blob>);
typedef _CryptD = int Function(
    Pointer<_Blob>, Pointer<Void>, Pointer<_Blob>, Pointer<Void>, Pointer<Void>, int, Pointer<_Blob>);
typedef _LocalFree = Pointer<Void> Function(Pointer<Void>);
typedef _LastErrorC = Uint32 Function();
typedef _LastError = int Function();

const _uiForbidden = 0x1; // CRYPTPROTECT_UI_FORBIDDEN: nunca abre uma janela.

/// Cifra ([protect] true) ou decifra [input]. Só no Windows; falha com [StateError].
Uint8List windowsDpapi(bool protect, Uint8List input) {
  // Pelo caminho completo: só o nome procurava-se também na pasta atual.
  final system32 = p.join(windowsDir(), 'System32');
  final crypt = DynamicLibrary.open(p.join(system32, 'crypt32.dll'))
      .lookupFunction<_CryptC, _CryptD>(protect ? 'CryptProtectData' : 'CryptUnprotectData');
  final kernel = DynamicLibrary.open(p.join(system32, 'kernel32.dll'));
  final localFree = kernel.lookupFunction<_LocalFree, _LocalFree>('LocalFree');
  final lastError = kernel.lookupFunction<_LastErrorC, _LastError>('GetLastError');
  return using((arena) {
    final entrada = arena<_Blob>();
    final saida = arena<_Blob>();
    // Um segredo vazio também precisa de um ponteiro válido.
    final dados = arena<Uint8>(input.isEmpty ? 1 : input.length);
    dados.asTypedList(input.length).setAll(0, input);
    entrada.ref
      ..size = input.length
      ..data = dados;
    try {
      if (crypt(entrada, nullptr, nullptr, nullptr, nullptr, _uiForbidden, saida) == 0) {
        // O código só serve de pista: a VM pode ter mexido no último erro entre a chamada e esta leitura.
        throw StateError('DPAPI falhou (Win32 ${lastError()})');
      }
      final resultado = saida.ref.data.asTypedList(saida.ref.size);
      try {
        return Uint8List.fromList(resultado);
      } finally {
        // O texto em claro não fica na memória nativa.
        resultado.fillRange(0, resultado.length, 0);
        localFree(saida.ref.data.cast());
      }
    } finally {
      dados.asTypedList(input.length).fillRange(0, input.length, 0);
    }
  }, calloc);
}
