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
/// A recording whose path holds "Rising" goes to the Rising Star repertoire.
/// Any other one is a slow song below 40 bars per minute, else a fast one.
///
/// `--no-upload` only updates `backend/catalog.json`.
const _bucket = 'boogieplayer';
const _catalogPath = 'backend/catalog.json';

/// Tempos below this one are slow songs, the others are fast ones.
const _fastFromTempo = 40;

/// Recordings sent at the same time. More of them only helps on a fast
/// connection: on a slow one they share the bandwidth and time out.
const _parallelUpload = 2;

/// Holds `R2_PUBLIC_URL`, used to skip the recordings already in the bucket.
const _apiKeysPath = 'api_keys.json';

final _fileName = RegExp(r'^(\d+)\s+(.+)\.mp3$', caseSensitive: false);

Future<void> main(List<String> arguments) async {
  try {
    await _publish(arguments);
  } finally {
    _http.close(force: true);
  }
}

Future<void> _publish(List<String> arguments) async {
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
    final name = file.path.split(Platform.pathSeparator).last;
    final match = _fileName.firstMatch(name);
    if (match == null) {
      stderr.writeln('Skipped "$name": not named "<tempo> <title>.mp3".');
      continue;
    }
    final tempo = int.parse(match.group(1)!);
    final title = match.group(2)!.trim();
    // Two recordings can differ only by punctuation ("Roll' Em Pete" and
    // "Roll Em Pete"), which the slug drops.
    final slug = _slug('$tempo $title');
    var id = slug;
    for (var copy = 2; added.values.any((other) => other['id'] == id); copy++) {
      id = '$slug-$copy';
    }
    final probe = await _probe(file);
    final entry = <String, Object?>{
      'id': id,
      'title': title,
      'artist': probe.artist,
      'repertoire': file.path.toLowerCase().contains('rising')
          ? 'rising'
          : tempo < _fastFromTempo
          ? 'slow'
          : 'fast',
      'tempo': tempo,
      'duration_ms': probe.durationMs,
      'file': 'songs/$id.mp3',
    };
    songs[id] = entry;
    added[file] = entry;
    stdout.writeln('Catalogued $id (${entry['repertoire']}, $tempo bars/min).');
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
  final pending = added.entries.toList();
  final failed = <String>[];
  var sent = 0;
  Future<void> worker() async {
    while (pending.isNotEmpty) {
      final MapEntry(key: file, value: entry) = pending.removeLast();
      final key = entry['file']! as String;
      if (await _isPublished(key, file)) {
        sent++;
        stdout.writeln('Already there $sent/${added.length}: $key');
        continue;
      }
      // One more try: a long run always meets a network hiccup.
      if (await _put(key, file.path, 'audio/mpeg') ||
          await _put(key, file.path, 'audio/mpeg')) {
        sent++;
        stdout.writeln('Sent $sent/${added.length}: $key');
      } else {
        failed.add(file.path);
        stderr.writeln('Failed to send "${file.path}".');
      }
    }
  }

  await Future.wait([for (var i = 0; i < _parallelUpload; i++) worker()]);
  if (failed.isNotEmpty) {
    stderr.writeln(
      '${failed.length} recordings were not sent, so the catalog was not '
      'published. Run again with these files:\n${failed.join('\n')}',
    );
    exitCode = 1;
    return;
  }
  // The catalog goes last, so it never lists a recording that is not there.
  if (!await _put('catalog.json', _catalogPath, 'application/json')) {
    stderr.writeln('The recordings were sent, but not the catalog.');
    exitCode = 1;
    return;
  }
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

Future<bool> _put(String key, String path, String contentType) async {
  final result = await Process.run('npx', [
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
  ]);
  if (result.exitCode != 0) {
    stderr.writeln(
      'wrangler failed on $key:\n${result.stdout}${result.stderr}',
    );
  }
  return result.exitCode == 0;
}

final _http = HttpClient();

final String? _publicUrl = () {
  final file = File(_apiKeysPath);
  if (!file.existsSync()) {
    return null;
  }
  final keys = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  return keys['R2_PUBLIC_URL'] as String?;
}();

/// Whether the bucket already serves this exact recording, so that a run
/// which was stopped can be started again without sending everything twice.
Future<bool> _isPublished(String key, File file) async {
  final publicUrl = _publicUrl;
  if (publicUrl == null || publicUrl.isEmpty) {
    return false;
  }
  try {
    final request = await _http.headUrl(Uri.parse('$publicUrl/$key'));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode == HttpStatus.ok &&
        response.contentLength == file.lengthSync();
  } on Exception catch (error) {
    stderr.writeln('Could not check $key, sending it: $error');
    return false;
  }
}
