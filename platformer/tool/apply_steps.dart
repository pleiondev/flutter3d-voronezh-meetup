/// Plays the README's edits the way a person at the keyboard would, and
/// checks that they lead to the step's branch.
///
///     dart tool/apply_steps.dart            # every step after the first
///     dart tool/apply_steps.dart 03 05      # only these
///     dart tool/apply_steps.dart --keep 04  # and leave the tree in /tmp
///
/// The milestones are the branches platformer/step-NN-name; each has all three
/// games, and only this project's folder changes along them. For step N the
/// folder on branch step-(N-1) is unpacked into a temporary directory, and
/// the README's section for step N is read top to bottom;
/// every code block it acts on is announced by the line before it:
///
///   В «PATH» найдите …:        a diff block: lines with a space are found in
///                             the file as they stand, "-" lines go, "+"
///                             lines come; then "Новый вариант:" with the
///                             same place as it reads after the edit
///   Создайте файл «PATH» и вставьте в него [готовый код]:  a new file; the
///                             code may be folded in `<details>`
///   Сотрите всё в «PATH» и вставьте:                 a file typed anew
///   Допишите в конец «PATH», после части K (…):      part K+1 of it
///   Выполните в корне проекта:  a shell block: flutter, dart, cp, mv, rm,
///                             mkdir and `git checkout <milestone> -- <assets>`
///                             only (models, levels, tapes, pictures, sounds,
///                             fonts; never source), run in the tree; git works on an index
///                             of its own, never the repository's
///
/// With APPLY_ANALYZE=1 the tree is analyzed after every subsection (### …):
/// a speaker who stops anywhere has a project that builds.
///
/// The lines of a diff without "+" have to be in the file exactly once, as
/// whole lines: that is what a person searches for. Then the tree, as git
/// would commit it, is compared with the branch's tree; any difference is a
/// failure, and the diff is printed. Only dart:io, so it runs with no pub get.
// ignore_for_file: avoid_print
library;

import 'dart:io';

final String _fence = String.fromCharCodes(const <int>[96, 96, 96]);
final RegExp _create = RegExp(r'^Создайте файл \x60([^\x60]+)\x60 и вставьте в него(?: готовый код)?:$');
final RegExp _wipe = RegExp(r'^Сотрите всё в \x60([^\x60]+)\x60 и вставьте(?: готовый код)?:$');
final RegExp _append = RegExp(r'^Допишите в конец \x60([^\x60]+)\x60, после части (\d+) \(.*\):$');
final RegExp _edit = RegExp(r'^В \x60([^\x60]+)\x60 найдите .*:$');
const Set<String> _commands = <String>{'flutter', 'dart', 'git', 'cp', 'mv', 'rm', 'mkdir'};

/// What git checkout may take from a milestone's branch: assets only —
/// models, levels and tapes, pictures, sounds, fonts — never source.
final RegExp _asset = RegExp(
  r'^assets/|\.(glb|gltf|json|png|jpg|jpeg|webp|wav|ogg|mp3|ttf|otf)$',
);

/// The repository, for the README's git checkout of a milestone's files.
String _root = '';

/// The branch prefix of this game's milestones.
const String _game = 'platformer';

/// This project's folder in the repository, as git names it.
String _dir = '';

/// Whether every subsection is followed by flutter analyze: APPLY_ANALYZE=1.
final bool _analyze = Platform.environment['APPLY_ANALYZE'] == '1';

Future<void> main(List<String> args) async {
  final keep = args.contains('--keep');
  final only = args.where((String a) => !a.startsWith('--')).toList();
  final root = (await _git(<String>['rev-parse', '--show-toplevel'], '.')).trim();
  _root = root;
  _dir = (await _git(<String>['rev-parse', '--show-prefix'], '.')).trim().replaceAll(RegExp(r'/$'), '');
  final branches = (await _git(
    <String>['for-each-ref', '--format=%(refname:short)', 'refs/heads/$_game/step-*'],
    root,
  )).trim().split('\n')..sort();
  final readme = File('$root/$_dir/README.md').readAsLinesSync();
  var failed = 0;
  for (var i = 1; i < branches.length; i++) {
    final branch = branches[i];
    final number = RegExp(r'step-(\d\d)-').firstMatch(branch)!.group(1)!;
    if (only.isNotEmpty && !only.contains(number) && !only.contains(branch)) continue;
    stdout.writeln('== $branch: README шага $number поверх ${branches[i - 1]}');
    try {
      final ops = parseStep(sectionOf(readme, number));
      final tree = await _unpack(root, branches[i - 1]);
      for (final op in ops) {
        await op.apply(tree);
      }
      if (File('$tree.checkout-index').existsSync()) File('$tree.checkout-index').deleteSync();
      final got = await _treeOf(root, tree);
      final want = (await _git(<String>['rev-parse', '$branch:$_dir'], root)).trim();
      // pubspec.lock is pub's answer on the day: a version published since the
      // branch was made lands in it, and nothing a person typed differs.
      final differ = got == want
          ? <String>[]
          : (await _git(<String>['diff', '--name-only', want, got], root)).trim().split('\n');
      if (differ.length == 1 && differ.single == 'pubspec.lock') {
        final newer = RegExp(r'^\+    version: ', multiLine: true)
            .allMatches(await _git(<String>['diff', want, got, '--', 'pubspec.lock'], root))
            .length;
        stdout.writeln('   pubspec.lock: на pub.dev с тех пор вышли новые версии ($newer пакетов), ветка закреплена на своих');
      }
      if (differ.isEmpty || (differ.length == 1 && differ.single == 'pubspec.lock')) {
        stdout.writeln('   ${ops.whereType<Analyze>().length} подшагов, ${ops.length - ops.whereType<Analyze>().length} шагов, дерево совпадает с веткой');
      } else {
        failed++;
        stdout
          ..writeln('   РАСХОДИТСЯ с веткой:')
          ..write(await _git(<String>['diff', '--stat', want, got], root));
        final lines = (await _git(<String>['diff', want, got], root)).split('\n');
        stdout.writeln(lines.take(200).join('\n'));
        if (lines.length > 200) stdout.writeln('   … ещё ${lines.length - 200} строк');
      }
      if (keep) {
        stdout.writeln('   дерево: $tree');
      } else {
        Directory(tree).parent.deleteSync(recursive: true);
      }
    } on StepFailure catch (e) {
      failed++;
      stdout.writeln('   НЕ ПРИМЕНИЛОСЬ: ${e.message}');
    }
  }
  if (failed > 0) {
    stdout.writeln('шагов с расхождением: $failed');
    exit(1);
  }
  stdout.writeln('README приводит каждый шаг к его ветке');
}

/// Why a step's edits did not go in.
final class StepFailure implements Exception {
  /// A failure saying [message].
  const StepFailure(this.message);

  /// What went wrong, for a person.
  final String message;
}

/// The README's lines for step [number]: from its anchor to the next one.
List<String> sectionOf(List<String> readme, String number) {
  final start = readme.indexOf('<a id="step-$number"></a>');
  if (start < 0) throw StepFailure('в README нет шага $number');
  var end = readme.indexWhere((String l) => l.startsWith('<a id="step-'), start + 1);
  if (end < 0) end = readme.length;
  return readme.sublist(start, end);
}

/// One thing a person does to the tree.
sealed class Op {
  /// The operation announced at [where].
  const Op(this.where);

  /// The heading it is under, for messages.
  final String where;

  /// Does it in [tree].
  Future<void> apply(String tree);
}

/// A diff: [old] found once as whole lines, replaced by [next].
final class Edit extends Op {
  /// The edit of [path].
  const Edit(super.where, this.path, this.old, this.next);

  /// The file, relative to the project.
  final String path;

  /// The lines as they are, and as they become.
  final List<String> old;
  final List<String> next;

  @override
  Future<void> apply(String tree) async {
    final file = File('$tree/$path');
    if (!file.existsSync()) throw StepFailure('$where: нет файла $path');
    final text = file.readAsStringSync();
    final newline = text.endsWith('\n');
    final lines = (newline ? text.substring(0, text.length - 1) : text).split('\n');
    final hits = <int>[
      for (var i = 0; i + old.length <= lines.length; i++)
        if (_at(lines, i)) i,
    ];
    if (hits.length != 1) {
      final shown = old.map((String l) => '      | $l').join('\n');
      throw StepFailure('$where: в $path это место найдено ${hits.length} раз, а нужно один:\n$shown');
    }
    lines.replaceRange(hits.single, hits.single + old.length, next);
    file.writeAsStringSync(lines.join('\n') + (newline ? '\n' : ''));
  }

  bool _at(List<String> lines, int at) {
    for (var j = 0; j < old.length; j++) {
      if (lines[at + j] != old[j]) return false;
    }
    return true;
  }
}

/// Part [index] of a file typed from nothing: the first part writes the
/// file, each next one is added at its end after one blank line.
final class Part extends Op {
  /// A part of [path]; [fresh] when the file is new rather than wiped.
  const Part(super.where, this.path, this.index, this.fresh, this.text);

  final String path;
  final int index;
  final bool fresh;
  final String text;

  static final Map<String, int> _typed = <String, int>{};

  @override
  Future<void> apply(String tree) async {
    final file = File('$tree/$path');
    if (index == 1) {
      if (fresh && file.existsSync()) {
        throw StepFailure('$where: $path уже есть, а правка велит его создать');
      }
      if (!fresh && !file.existsSync()) throw StepFailure('$where: стирать нечего, $path нет');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('$text\n');
    } else {
      if (_typed[file.path] != index - 1) {
        throw StepFailure('$where: часть $index дописывается не после части ${index - 1}');
      }
      file.writeAsStringSync('\n$text\n', mode: FileMode.append);
    }
    _typed[file.path] = index;
  }
}

/// A shell block, run in the tree with flutter and dart pinned by mise.
final class Run extends Op {
  /// The block [script].
  const Run(super.where, this.script);

  final String script;

  @override
  Future<void> apply(String tree) async {
    // Commands, with a trailing backslash joining a line to the next.
    final commands = script.replaceAll('\\\n', ' ').split('\n');
    for (final line in commands) {
      final word = line.trim().split(RegExp(r'\s+')).first;
      if (word.isEmpty || word.startsWith('#')) continue;
      if (!_commands.contains(word)) throw StepFailure('$where: команда $word не из списка');
      if (word != 'git') continue;
      final m = RegExp('^git checkout $_game/step-\\d\\d-[\\w-]+ -- (.+)\$').firstMatch(line.trim());
      if (m == null) throw StepFailure('$where: из git — только git checkout <ветка вехи> -- <ассеты>');
      for (final path in m.group(1)!.trim().split(RegExp(r'\s+'))) {
        if (!_asset.hasMatch(path)) {
          throw StepFailure('$where: git checkout берёт только ассеты, а $path — не ассет');
        }
      }
    }
    final shims = Directory.systemTemp.createTempSync('apply-shims');
    for (final tool in <String>['flutter', 'dart']) {
      File('${shims.path}/$tool').writeAsStringSync(
        '#!/bin/sh\nexec mise exec flutter@3.50.2 -- $tool "\$@"\n',
      );
      await Process.run('chmod', <String>['+x', '${shims.path}/$tool']);
    }
    final result = await Process.run(
      'bash',
      <String>['-euo', 'pipefail', '-c', script],
      workingDirectory: tree,
      environment: <String, String>{
        'PATH': '${shims.path}:${Platform.environment['PATH']}',
        // git checkout writes into the tree with an index of its own: the
        // repository's index and working tree are not touched. Only for a
        // block with git in it: flutter asks git about its own checkout.
        if (RegExp(r'^\s*git ', multiLine: true).hasMatch(script)) ...<String, String>{
          'GIT_DIR': '$_root/.git',
          'GIT_WORK_TREE': Directory(tree).parent.path,
          'GIT_INDEX_FILE': '$tree.checkout-index',
        },
      },
    );
    shims.deleteSync(recursive: true);
    if (result.exitCode != 0) {
      throw StepFailure(
        '$where: команды упали (${result.exitCode}):\n${result.stdout}${result.stderr}',
      );
    }
  }
}

/// The end of a subsection: with APPLY_ANALYZE=1 the tree has to analyze
/// clean of errors here, as it would on the speaker's machine.
final class Analyze extends Op {
  /// The check after the subsection [where].
  const Analyze(super.where);

  @override
  Future<void> apply(String tree) async {
    if (!_analyze) return;
    final shims = <String>['mise', 'exec', 'flutter@3.50.2', '--', 'flutter'];
    Future<ProcessResult> flutter(List<String> args) =>
        Process.run(shims.first, <String>[...shims.skip(1), ...args], workingDirectory: tree);
    if (!File('$tree/.dart_tool/package_config.json').existsSync()) {
      final got = await flutter(<String>['pub', 'get', '--offline']);
      if (got.exitCode != 0) throw StepFailure('$where: pub get: ${got.stdout}${got.stderr}');
    }
    final r = await flutter(<String>['analyze', '--no-pub', '--no-fatal-infos', '--no-fatal-warnings']);
    if (r.exitCode != 0) {
      throw StepFailure('$where: после подшага проект не анализируется:\n${r.stdout}${r.stderr}');
    }
    stdout.writeln('   анализ после «$where»: чисто');
  }
}

/// The operations in a step's section, in order.
List<Op> parseStep(List<String> lines) {
  final ops = <Op>[];
  var at = 0;

  // The next code block from line [from]: only blank lines and the words
  // "Новый вариант" may stand before it.
  List<String> block(int from, String where) {
    var i = from;
    while (i < lines.length && !lines[i].startsWith(_fence)) {
      final line = lines[i].trim();
      // A ready file's code is folded: <details><summary>…</summary> around it.
      if (line.isNotEmpty &&
          !line.startsWith('Новый вариант') &&
          !line.startsWith('<details>') &&
          !line.startsWith('<summary>')) {
        throw StepFailure('$where: ждали блок кода, а там «$line»');
      }
      i++;
    }
    if (i >= lines.length) throw StepFailure('$where: нет блока кода');
    final body = <String>[];
    for (i++; i < lines.length && lines[i] != _fence; i++) {
      body.add(lines[i]);
    }
    if (i >= lines.length) throw StepFailure('$where: блок кода не закрыт');
    at = i + 1;
    return body;
  }

  var heading = '';
  var section = '';
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.startsWith('### ') || line == 'Запуск:') {
      if (section.isNotEmpty && ops.isNotEmpty && ops.last is! Analyze) ops.add(Analyze(section));
      section = line.startsWith('### ') ? line.substring(4) : '';
    }
    if (line.startsWith('#### ')) heading = line.substring(5);
    if (line.startsWith(_fence)) {
      // A block nobody announced is an illustration: skip to its end.
      for (i++; i < lines.length && lines[i] != _fence; i++) {}
      continue;
    }
    final where = heading.isEmpty ? line : heading;
    if (line == 'Выполните в корне проекта:') {
      ops.add(Run(where, block(i + 1, where).join('\n')));
      i = at - 1;
      continue;
    }
    final created = _create.firstMatch(line);
    final wiped = _wipe.firstMatch(line);
    final appended = _append.firstMatch(line);
    if (created != null || wiped != null || appended != null) {
      final body = block(i + 1, where).join('\n');
      ops.add(switch ((created, wiped, appended)) {
        (final RegExpMatch m, _, _) => Part(where, m.group(1)!, 1, true, body),
        (_, final RegExpMatch m, _) => Part(where, m.group(1)!, 1, false, body),
        (_, _, final RegExpMatch m) =>
          Part(where, m.group(1)!, int.parse(m.group(2)!) + 1, true, body),
        _ => throw StateError('unreachable'),
      });
      i = at - 1;
      continue;
    }
    final m = _edit.firstMatch(line);
    if (m == null) continue;
    final path = m.group(1)!;
    final diff = block(i + 1, where);
    final shown = block(at, where);
    i = at - 1;
    final old = <String>[];
    final next = <String>[];
    for (final d in diff) {
      final rest = d.isEmpty ? '' : d.substring(1);
      switch (d.isEmpty ? ' ' : d[0]) {
        case ' ':
          old.add(rest);
          next.add(rest);
        case '-':
          old.add(rest);
        case '+':
          next.add(rest);
        default:
          throw StepFailure('$where: строка диффа без пометки: «$d»');
      }
    }
    if (shown.join('\n') != next.join('\n')) {
      throw StepFailure('$where: «Новый вариант» расходится с диффом');
    }
    ops.add(Edit(where, path, old, next));
  }
  if (section.isNotEmpty && ops.isNotEmpty && ops.last is! Analyze) ops.add(Analyze(section));
  return ops;
}

Future<String> _git(List<String> args, String dir, {Map<String, String>? env}) async {
  final r = await Process.run('git', args, workingDirectory: dir, environment: env);
  if (r.exitCode != 0) throw StepFailure('git ${args.join(' ')}: ${r.stderr}');
  return r.stdout as String;
}

/// This project's folder on [branch], unpacked under a new temporary
/// directory as the repository has it: git, run in it, sees the same paths.
Future<String> _unpack(String root, String branch) async {
  final dir = '${Directory.systemTemp.createTempSync('apply-$_game-').path}/$_dir';
  Directory(dir).createSync();
  final r = await Process.run('bash', <String>[
    '-c',
    'git -C "\$1" archive "\$2" | tar -x -C "\$3"',
    'unpack',
    root,
    '$branch:$_dir',
    dir,
  ]);
  if (r.exitCode != 0) throw StepFailure('git archive $branch: ${r.stderr}');
  return dir;
}

/// The tree git would commit from [tree], written into [root]'s store.
Future<String> _treeOf(String root, String tree) async {
  final index = '$tree.index';
  final env = <String, String>{'GIT_INDEX_FILE': index};
  await _git(<String>['--work-tree=$tree', 'add', '-A', '.'], root, env: env);
  final id = (await _git(<String>['write-tree'], root, env: env)).trim();
  File(index).deleteSync();
  return id;
}
