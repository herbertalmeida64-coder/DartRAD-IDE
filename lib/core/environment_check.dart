// Só leitura. A lógica da deteção está em ambiente.dart.
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import 'ambiente.dart';

export 'ambiente.dart';

// Nomes usados pela primeira revisão do assistente.
typedef EnvironmentFiles = SistemaAmbiente;
typedef EnvironmentCheck = AmbienteDetecao;
typedef ToolStatus = ItemAmbiente;

class WindowsEnvironmentFiles implements SistemaAmbiente {
  const WindowsEnvironmentFiles();

  @override
  Map<String, String> get variables => Platform.environment;

  @override
  String get appDirectory => p.dirname(Platform.resolvedExecutable);

  @override
  bool exists(String path) => FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.file;

  @override
  bool directoryExists(String path) =>
      FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.directory;

  @override
  String? read(String path) {
    if (!exists(path)) return null;
    try {
      final file = File(path).openSync();
      try {
        return utf8.decode(file.readSync(65536), allowMalformed: true);
      } finally {
        file.closeSync();
      }
    } on FileSystemException {
      return null;
    }
  }

  @override
  Iterable<String> directories(String root) {
    if (!Platform.isWindows || !directoryExists(root)) return const [];
    // Directory.listSync materializa a pasta inteira antes de se poder aplicar o limite.
    return using((arena) {
      final data = arena<_FindData>();
      final pattern = p.windows.join(root, '*').toNativeUtf16(allocator: arena);
      final handle = _first(pattern, data);
      final dirs = <String>[];
      if (handle == -1) return dirs;
      try {
        for (var n = 0; n < maxEnvironmentEntries; n++) {
          if (n != 0 && _next(handle, data) == 0) break;
          const directory = 0x10, reparse = 0x400;
          if (data.ref.attributes & (directory | reparse) != directory) continue;
          final chars = data.ref.name;
          var length = 0;
          while (length < 260 && chars[length] != 0) {
            length++;
          }
          final name = String.fromCharCodes([for (var i = 0; i < length; i++) chars[i]]);
          if (name != '.' && name != '..') dirs.add(p.windows.join(root, name));
        }
      } finally {
        _close(handle);
      }
      return dirs;
    });
  }

  @override
  Iterable<String> registryValues(String key, String name) {
    if (!Platform.isWindows) return const [];
    return using((arena) {
      final path = key.toNativeUtf16(allocator: arena);
      final value = name.toNativeUtf16(allocator: arena);
      final bytes = arena<Uint32>();
      const capacity = 32768;
      final data = arena<Uint16>(capacity);
      final results = <String>{};
      // HKCU e HKLM são identificadores predefinidos, com extensão de sinal de LONG.
      const currentUser = -2147483647, localMachine = -2147483646;
      const string = 0x2, view64 = 0x10000, view32 = 0x20000;
      for (final hive in [currentUser, localMachine]) {
        for (final view in [view64, view32]) {
          bytes.value = capacity * sizeOf<Uint16>();
          final code = _getValue(hive, path, value, string | view, nullptr, data.cast(), bytes);
          if (code != 0 || bytes.value < 4 || bytes.value.isOdd || bytes.value > capacity * 2) continue;
          final text = data.cast<Utf16>().toDartString(length: bytes.value ~/ 2 - 1);
          if (!text.contains('\x00')) results.add(text);
        }
      }
      return results;
    });
  }
}

final _getValue = DynamicLibrary.open('advapi32.dll')
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<Utf16>, Pointer<Utf16>, Uint32, Pointer<Uint32>, Pointer<Void>, Pointer<Uint32>),
      int Function(int, Pointer<Utf16>, Pointer<Utf16>, int, Pointer<Uint32>, Pointer<Void>, Pointer<Uint32>)
    >('RegGetValueW');

// WIN32_FIND_DATAW de minwinbase.h. Os três FILETIME ocupam seis DWORD.
final class _FindData extends Struct {
  @Uint32()
  external int attributes;
  @Array(10)
  external Array<Uint32> timesSizesAndReserved;
  @Array(260)
  external Array<Uint16> name;
  @Array(14)
  external Array<Uint16> alternate;
}

final _kernel = DynamicLibrary.open('kernel32.dll');
final _first = _kernel
    .lookupFunction<
      IntPtr Function(Pointer<Utf16>, Pointer<_FindData>),
      int Function(Pointer<Utf16>, Pointer<_FindData>)
    >('FindFirstFileW');
final _next = _kernel.lookupFunction<Int32 Function(IntPtr, Pointer<_FindData>), int Function(int, Pointer<_FindData>)>(
  'FindNextFileW',
);
final _close = _kernel.lookupFunction<Int32 Function(IntPtr), int Function(int)>('FindClose');
