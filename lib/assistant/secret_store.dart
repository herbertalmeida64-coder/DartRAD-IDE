// Guarda segredos (chaves de API) encriptados com a proteção de dados do
// Windows (DPAPI, âmbito do utilizador): só a tua conta do Windows os lê.
// A chamada ao Windows é direta (lib/core/windows_dpapi.dart), sem processos.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../core/windows_dpapi.dart';

class SecretStore {
  /// Só para testes: em vez do DPAPI usa este cofre. [proteger] true cifra (base64 de texto →
  /// cifrado), false decifra. O flutter_test_config.dart põe um falso para todos.
  @visibleForTesting
  static Future<String> Function(bool proteger, String entrada)? cofreDeTestes;

  /// base64 → base64, pelo DPAPI. Num isolate: o Windows pode demorar e a interface não espera por ele.
  static Future<String> _dpapi(bool proteger, String entrada) async {
    final falso = cofreDeTestes;
    if (falso != null) return falso(proteger, entrada);
    return Isolate.run(() => base64Encode(windowsDpapi(proteger, base64Decode(entrada))));
  }

  /// Texto → base64 encriptado.
  static Future<String> protect(String plain) async {
    if (!Platform.isWindows) return 'b64:${base64Encode(utf8.encode(plain))}';
    return 'dpapi:${await _dpapi(true, base64Encode(utf8.encode(plain)))}';
  }

  /// base64 encriptado → texto (null se não der para ler).
  static Future<String?> unprotect(String? stored) async {
    if (stored == null || stored.isEmpty) return null;
    try {
      if (stored.startsWith('b64:')) return utf8.decode(base64Decode(stored.substring(4)));
      if (stored.startsWith('dpapi:')) {
        final out = await _dpapi(false, stored.substring(6));
        return utf8.decode(base64Decode(out));
      }
    } catch (_) {}
    return null;
  }
}
