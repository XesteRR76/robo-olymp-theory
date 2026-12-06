import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class CppRunResult {
  final bool compilerAvailable;
  final bool compiled;
  final bool executed;
  final String stdoutText;
  final String stderrText;
  final String? virtualStateSummary;
  final String? platformNote;

  const CppRunResult({
    required this.compilerAvailable,
    required this.compiled,
    required this.executed,
    required this.stdoutText,
    required this.stderrText,
    this.virtualStateSummary,
    this.platformNote,
  });
}

class CppRunnerService {
  static String? _cachedMockHeader;

  static Future<String> _loadMockHeader() async {
    if (_cachedMockHeader != null) return _cachedMockHeader!;
    try {
      _cachedMockHeader = await rootBundle.loadString('assets/cpp/arduino_mock.hpp');
    } catch (_) {
      // Fallback for unit tests where rootBundle may not be initialized
      final localFile = File('assets/cpp/arduino_mock.hpp');
      if (await localFile.exists()) {
        _cachedMockHeader = await localFile.readAsString();
      } else {
        _cachedMockHeader = '';
      }
    }
    return _cachedMockHeader!;
  }

  static Future<String?> detectCompiler() async {
    if (Platform.isAndroid || Platform.isIOS) return null;
    for (final bin in ['g++', 'clang++']) {
      try {
        final res = await Process.run(bin, ['--version']).timeout(
          const Duration(seconds: 3),
        );
        if (res.exitCode == 0) return bin;
      } catch (_) {}
    }
    return null;
  }

  static Future<CppRunResult> compileAndRun(String userCode) async {
    if (Platform.isAndroid || Platform.isIOS) {
      return const CppRunResult(
        compilerAvailable: false,
        compiled: false,
        executed: false,
        stdoutText: '',
        stderrText: '',
        platformNote:
            'На Android локальная компиляция и запуск нативных бинарников C++ ограничены политикой безопасности ОС (W^X / SELinux) и отсутствием встроенного GCC/Clang в APK. '
            'Используйте режим пошагового разбора и проверки вычисленных ответов; реальная компиляция через g++/clang++ доступна на Linux и Windows.',
      );
    }

    final compiler = await detectCompiler();
    if (compiler == null) {
      return const CppRunResult(
        compilerAvailable: false,
        compiled: false,
        executed: false,
        stdoutText: '',
        stderrText: 'Компилятор g++ или clang++ не найден в PATH.',
        platformNote:
            'Для запуска Arduino C++ установите g++ (Arch: sudo pacman -S gcc; Windows: MSYS2/MinGW-w64) и добавьте его в PATH. Фиктивная компиляция никогда не выполняется.',
      );
    }

    final header = await _loadMockHeader();
    final tempDir = await Directory.systemTemp.createTemp('roboolymp_cpp_');
    try {
      final headerFile = File(p.join(tempDir.path, 'arduino_mock.hpp'));
      await headerFile.writeAsString(header);

      final hasMain = RegExp(r'\bint\s+main\s*\(').hasMatch(userCode);
      final hasSetup = RegExp(r'\bvoid\s+setup\s*\(').hasMatch(userCode);
      final hasLoop = RegExp(r'\bvoid\s+loop\s*\(').hasMatch(userCode);

      final sb = StringBuffer()
        ..writeln('#include "arduino_mock.hpp"')
        ..writeln(userCode);

      if (!hasMain) {
        sb.writeln('\nint main() {');
        if (hasSetup) sb.writeln('  setup();');
        if (hasLoop) sb.writeln('  loop();');
        sb.writeln('  robo_sim::printSummary();');
        sb.writeln('  return 0;');
        sb.writeln('}');
      }

      final srcPath = p.join(tempDir.path, 'sketch.cpp');
      final exeName = Platform.isWindows ? 'sketch.exe' : 'sketch';
      final exePath = p.join(tempDir.path, exeName);
      await File(srcPath).writeAsString(sb.toString());

      final compileProc = await Process.run(
        compiler,
        ['-std=c++17', '-O2', '-I', tempDir.path, srcPath, '-o', exePath],
        workingDirectory: tempDir.path,
      ).timeout(const Duration(seconds: 15));

      if (compileProc.exitCode != 0) {
        return CppRunResult(
          compilerAvailable: true,
          compiled: false,
          executed: false,
          stdoutText: compileProc.stdout.toString(),
          stderrText: compileProc.stderr.toString(),
        );
      }

      try {
        final runProc = await Process.run(
          exePath,
          const [],
          workingDirectory: tempDir.path,
        ).timeout(const Duration(seconds: 2));

        final rawOut = runProc.stdout.toString();
        const marker = '---VIRTUAL_STATE---';
        String cleanOut = rawOut.trim();
        String? stateOut;
        if (rawOut.contains(marker)) {
          final idx = rawOut.indexOf(marker);
          cleanOut = rawOut.substring(0, idx).trim();
          stateOut = rawOut.substring(idx + marker.length).trim();
        }

        return CppRunResult(
          compilerAvailable: true,
          compiled: true,
          executed: runProc.exitCode == 0,
          stdoutText: cleanOut,
          stderrText: runProc.stderr.toString().trim(),
          virtualStateSummary: stateOut,
        );
      } on TimeoutException {
        return const CppRunResult(
          compilerAvailable: true,
          compiled: true,
          executed: false,
          stdoutText: '',
          stderrText: 'Превышен лимит времени выполнения (2 с) — проверьте бесконечный цикл.',
        );
      }
    } finally {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  }
}
