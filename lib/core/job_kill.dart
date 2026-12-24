// Job Objects do Windows com KILL_ON_JOB_CLOSE, um por sessão (uma pré-visualização, uma execução):
// os processos que lá entram (e os filhos que eles criarem depois) morrem quando o IDE fecha, mesmo
// num crash, porque o Windows fecha os handles dos jobs com o processo do IDE. O killJobTree mata a
// árvore de uma sessão a pedido (o Parar), sem fechar o IDE. Serve a pré-visualização com dados de
// desenho (código do utilizador), que não pode ficar a correr sozinha.
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

const _jobObjectExtendedLimitInformation = 9;
const _killOnJobClose = 0x2000;
const _processSetQuota = 0x0100;
const _processTerminate = 0x0001;

/// O tamanho do JOBOBJECT_EXTENDED_LIMIT_INFORMATION em 64 bits, e onde fica o LimitFlags.
const _extendedLimitSize = 144;
const _limitFlagsOffset = 16;

typedef _CreateJobC = IntPtr Function(Pointer<Void>, Pointer<Utf16>);
typedef _CreateJobD = int Function(Pointer<Void>, Pointer<Utf16>);
typedef _SetInfoC = Int32 Function(IntPtr, Int32, Pointer<Void>, Uint32);
typedef _SetInfoD = int Function(int, int, Pointer<Void>, int);
typedef _OpenProcessC = IntPtr Function(Uint32, Int32, Uint32);
typedef _OpenProcessD = int Function(int, int, int);
typedef _AssignC = Int32 Function(IntPtr, IntPtr);
typedef _AssignD = int Function(int, int);
typedef _TerminateC = Int32 Function(IntPtr, Uint32);
typedef _TerminateD = int Function(int, int);
typedef _CloseC = Int32 Function(IntPtr);
typedef _CloseD = int Function(int);

/// O job de uma sessão: a árvore de processos que nasceu do processo que lá se meteu.
class JobSession {
  JobSession._(this._handle);
  int? _handle;

  /// Se o job ainda está aberto (não foi morto nem fechado).
  bool get open => _handle != null;
}

/// Cria um job para a sessão do processo [pid] e mete-o lá. Devolve null fora do Windows (64 bits) ou
/// se o Windows recusar; aí o processo continua só com o Parar e o tempo limite de sempre.
JobSession? startJobSession(int pid) {
  if (!Platform.isWindows || sizeOf<IntPtr>() != 8) return null;
  try {
    final h = _create();
    if (h == null) return null;
    if (!_assign(h, pid)) {
      _k.close(h);
      return null;
    }
    return JobSession._(h);
  } on ArgumentError {
    return null; // o kernel32 ou uma função não se encontrou
  }
}

/// Mata a árvore toda da sessão [s] a pedido (o Parar), sem fechar o IDE, e fecha o job. Devolve
/// se o Windows a matou; um job já fechado devolve false.
bool killJobTree(JobSession s, {int exitCode = 1}) {
  final h = s._handle;
  if (h == null) return false;
  s._handle = null;
  try {
    final ok = _k.terminate(h, exitCode) != 0;
    _k.close(h);
    return ok;
  } on ArgumentError {
    return false;
  }
}

/// Fecha o job da sessão [s] quando ela acabou sozinha. Com o KILL_ON_JOB_CLOSE, o que ainda lá
/// estiver a correr morre com ele.
void closeJobSession(JobSession s) {
  final h = s._handle;
  if (h == null) return;
  s._handle = null;
  try {
    _k.close(h);
  } on ArgumentError {
    return;
  }
}

/// Mete o processo [pid] num job que mata tudo quando o IDE fecha (um job novo para ele). Devolve
/// false fora do Windows (64 bits) ou se o Windows recusar. O job fica aberto até o IDE fechar; para
/// o poder matar a pedido, usa-se o [startJobSession].
bool killWithIde(int pid) => startJobSession(pid) != null;

/// As funções do kernel32, procuradas uma vez.
class _Kernel32 {
  _Kernel32() {
    final k = DynamicLibrary.open('kernel32.dll');
    create = k.lookupFunction<_CreateJobC, _CreateJobD>('CreateJobObjectW');
    setInfo = k.lookupFunction<_SetInfoC, _SetInfoD>('SetInformationJobObject');
    open = k.lookupFunction<_OpenProcessC, _OpenProcessD>('OpenProcess');
    assign = k.lookupFunction<_AssignC, _AssignD>('AssignProcessToJobObject');
    terminate = k.lookupFunction<_TerminateC, _TerminateD>('TerminateJobObject');
    close = k.lookupFunction<_CloseC, _CloseD>('CloseHandle');
  }
  late final _CreateJobD create;
  late final _SetInfoD setInfo;
  late final _OpenProcessD open;
  late final _AssignD assign;
  late final _TerminateD terminate;
  late final _CloseD close;
}

_Kernel32? _kernel;
_Kernel32 get _k => _kernel ??= _Kernel32();

/// Um job novo com KILL_ON_JOB_CLOSE, ou null.
int? _create() {
  final job = _k.create(nullptr, nullptr);
  if (job == 0) return null;
  final info = calloc<Uint8>(_extendedLimitSize);
  try {
    (info + _limitFlagsOffset).cast<Uint32>().value = _killOnJobClose;
    if (_k.setInfo(job, _jobObjectExtendedLimitInformation, info.cast(), _extendedLimitSize) == 0) {
      _k.close(job);
      return null;
    }
  } finally {
    calloc.free(info);
  }
  return job;
}

bool _assign(int job, int pid) {
  final h = _k.open(_processSetQuota | _processTerminate, 0, pid);
  if (h == 0) return false;
  try {
    return _k.assign(job, h) != 0;
  } finally {
    _k.close(h);
  }
}
