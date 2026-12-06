import 'dart:convert';
import 'dart:io';

/// Publishes recordings to the Cloudflare R2 bucket the app reads.
///
/// ```shell
/// dart run tool/publish_song.dart [--no-upload] <file.mp3 | folder>...
/// ```
///
/// A recording is named `<tempo> <title>.mp3`, the tempo being the one it was
/// recorded at, in bars per minute (`48 All You Can Eat.mp3`). Each one is
/// added to `backend/catalog.json`, then the recordings and the catalog are
/// uploaded with wrangler (`npx wrangler login` once beforehand).
///
/// `--no-upload` only updates `backend/catalog.json`.
const _bucket = 'boogieplayer';
const _catalogPath = 'backend/catalog.json';

/// Tempos below this one are slow songs, the others are fast ones.
const _fastFromTempo = 40;

final _fileName = RegExp(r'^(\d+)\s+(.+)\.mp3$', caseSensitive: false);

Future<void> main(List<String> arguments) async {
  final upload = !arguments.contains('--no-upload');
  final files = _collect(arguments.where((a) => !a.startsWith('--')));
  if (files.isEmpty) {
    stderr.writeln('No recording given.');
    exitCode = 64;
    return;
  }

  final catalogFile = File(_catalogPath);
  final songs = <String, Map<String, Object?>>{};
  if (catalogFile.existsSync()) {
    final catalog =
        jsonDecode(catalogFile.readAsStringSync()) as Map<String, Object?>;
    for (final song in (catalog['songs']! as List<Object?>)) {
      final entry = song! as Map<String, Object?>;
      songs[entry['id']! as String] = entry;
    }
  }

  final added = <File, Map<String, Object?>>{};
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    final match = _fileName.firstMatch(Uri.decodeComponent(name));
    if (match == null) {
      stderr.writeln('Skipped "$name": not named "<tempo> <title>.mp3".');
      continue;
    }
    final tempo = int.parse(match.group(1)!);
    final title = match.group(2)!.trim();
    final id = _slug('$tempo $title');
    final probe = await _probe(file);
    final entry = <String, Object?>{
      'id': id,
      'title': title,
      'artist': probe.artist,
      'speed': tempo < _fastFromTempo ? 'slow' : 'fast',
      'tempo': tempo,
      'duration_ms': probe.durationMs,
      'file': 'songs/$id.mp3',
    };
    songs[id] = entry;
    added[file] = entry;
    stdout.writeln('Catalogued $id (${entry['speed']}, $tempo bars/min).');
  }

  final sorted = songs.values.toList()
    ..sort(
      (a, b) => (a['title']! as String).toLowerCase().compareTo(
        (b['title']! as String).toLowerCase(),
      ),
    );
  catalogFile.parent.createSync(recursive: true);
  catalogFile.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({'songs': sorted})}\n',
  );
  stdout.writeln('$_catalogPath now holds ${sorted.length} songs.');

  if (!upload) {
    return;
  }
  for (final MapEntry(key: file, value: entry) in added.entries) {
    await _put(entry['file']! as String, file.path, 'audio/mpeg');
  }
  // The catalog goes last, so it never lists a recording that is not there.
  await _put('catalog.json', _catalogPath, 'application/json');
  stdout.writeln('Published ${added.length} recordings to "$_bucket".');
}

List<File> _collect(Iterable<String> paths) {
  final files = <File>[];
  for (final path in paths) {
    if (FileSystemEntity.isDirectorySync(path)) {
      files.addAll(
        Directory(path)
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.toLowerCase().endsWith('.mp3')),
      );
    } else if (File(path).existsSync()) {
      files.add(File(path));
    } else {
      stderr.writeln('Skipped "$path": no such file or folder.');
    }
  }
  return files..sort((a, b) => a.path.compareTo(b.path));
}

String _slug(String text) => text
    .toLowerCase()
    .replaceAll(RegExp("['’]"), '')
    .replaceAll(RegExp('[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

Future<({String artist, int durationMs})> _probe(File file) async {
  final result = await Process.run('ffprobe', [
    '-v',
    'error',
    '-show_entries',
    'format=duration:format_tags=artist',
    '-of',
    'json',
    file.path,
  ]);
  if (result.exitCode != 0) {
    throw ProcessException('ffprobe', [file.path], '${result.stderr}');
  }
  final format =
      (jsonDecode(result.stdout as String) as Map<String, Object?>)['format']!
          as Map<String, Object?>;
  final tags = format['tags'] as Map<String, Object?>? ?? const {};
  final seconds = double.parse(format['duration']! as String);
  return (
    artist: (tags['artist'] ?? tags['ARTIST'] ?? '') as String,
    durationMs: (seconds * 1000).round(),
  );
}

Future<void> _put(String key, String path, String contentType) async {
  final process = await Process.start('npx', [
    '--yes',
    'wrangler',
    'r2',
    'object',
    'put',
    '$_bucket/$key',
    '--file',
    path,
    '--content-type',
    contentType,
    '--remote',
  ], mode: ProcessStartMode.inheritStdio);
  final code = await process.exitCode;
  if (code != 0) {
    throw ProcessException('npx', ['wrangler', 'r2', 'object', 'put', key]);
  }
}
