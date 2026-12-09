/// Writes README.md from its head and the steps in snippets/, or checks it.
///
///     dart tool/readme.dart          # rewrite README.md
///     dart tool/readme.dart --check  # exit 1 if README.md is behind snippets/
///
/// README.md is its head, everything before the first step's anchor, written
/// by hand except the table of contents between <!-- toc --> and
/// <!-- /toc -->, which is made here; then snippets/NN-name.md in order, each
/// a whole step's section as the speaker reads it. tool/apply_steps.dart
/// reads the result, so what is checked against the branches is what is on
/// the screen.
library;

import 'dart:io';

void main(List<String> args) {
  final check = args.contains('--check');
  final readme = File('README.md');
  final was = readme.readAsStringSync();
  final steps = Directory('snippets')
      .listSync()
      .whereType<File>()
      .where((File f) => RegExp(r'/\d\d-[^/]+\.md$').hasMatch(f.path))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));
  final sections = [for (final f in steps) f.readAsStringSync().trimRight()];
  final cut = was.indexOf('<a id="step-');
  var head = (cut < 0 ? was : was.substring(0, cut)).trimRight();
  final toc = <String>[
    for (final s in sections) _tocLine(s),
  ].join('\n');
  final from = head.indexOf('<!-- toc -->');
  final to = head.indexOf('<!-- /toc -->');
  if (from < 0 || to < from) {
    stderr.writeln('README.md: no <!-- toc --> … <!-- /toc --> in the head');
    exit(1);
  }
  head = '${head.substring(0, from)}<!-- toc -->\n$toc\n${head.substring(to)}';
  final text = '${[head, ...sections].join('\n\n')}\n';
  if (text == was) {
    stdout.writeln('README.md: matches snippets/');
    return;
  }
  if (check) {
    stderr.writeln('README.md: differs from snippets/; run dart tool/readme.dart');
    exit(1);
  }
  readme.writeAsStringSync(text);
  stdout.writeln('README.md: rewritten from snippets/');
}

/// The table of contents' line for one step's [section].
String _tocLine(String section) {
  final lines = section.split('\n');
  final title = lines.firstWhere((String l) => l.startsWith('## ')).substring(3);
  final number = title.substring(0, 2);
  final what = lines.firstWhere(
    (String l) => l.startsWith('Что появится: '),
    orElse: () => '',
  );
  final said = what.isEmpty ? '' : ' — ${what.substring(14).replaceAll(RegExp(r'\.$'), '')}';
  return '- [$title](#step-$number)$said';
}
