import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';

// Install a plugin straight from a GitHub address.
///
/// The flow is the same shape as 从文件导入 (`LocalPluginArchive`), just with the
/// tarball fetched instead of picked:
///
/// 1. [parseGitHubPluginRef] reads `https://github.com/OWNER/REPO`,
///    `…/tree/REF/SUB/DIR`, `…/releases/tag/REF` or the bare `OWNER/REPO`;
/// 2. [downloadGitHubPlugin] fetches `codeload.github.com`'s tarball of that ref
///    (the branch comes from the REST API when the address did not name one);
/// 3. [packGitHubPlugin] finds the one directory in that repository whose
///    `package.json` carries a `dsh.bundle` block — the plugin — and rebuilds a
///    `package/`-prefixed npm tarball around it, which is exactly what
///    `LocalPluginArchive.stage` and the host's installer already understand;
/// 4. the caller stages it and hands a [PluginInstallRequest] to the queue.
///
/// Nothing here touches the profile: a repository without a bundle is rejected
/// before anything is written, and the fetched tarball is a temp file the caller
/// deletes.

/// Why a GitHub install could not be prepared. Each maps to one localized line;
/// the raw reason is never shown (it may carry a URL with credentials).
enum GitHubPluginProblem {
  /// Not a GitHub address at all.
  invalidUrl,

  /// 404/403: private, deleted, or a typo in OWNER/REPO.
  notFound,

  /// DNS, TLS, timeout, or a truncated download.
  network,

  /// Downloaded fine, but no directory in it is a DSH plugin.
  noPlugin,

  /// Over the size caps (a repository that is not a plugin, usually).
  tooLarge,

  /// The archive could not be unpacked (not a tarball, corrupt).
  readFailed,
}

class GitHubPluginException implements Exception {
  const GitHubPluginException(this.problem, [this.detail]);

  final GitHubPluginProblem problem;
  final String? detail;

  @override
  String toString() => 'GitHubPluginException(${problem.name}${detail == null ? '' : ': $detail'})';
}

/// One repository (and optionally one ref and one directory inside it).
class GitHubPluginRef {
  const GitHubPluginRef(this.owner, this.repo, {this.ref, this.subPath});

  final String owner;
  final String repo;

  /// Branch or tag. Null asks the repository for its default branch.
  final String? ref;

  /// `plugins/foo` when the address pointed at a subdirectory.
  final String? subPath;

  @override
  String toString() => '$owner/$repo${ref == null ? '' : '@$ref'}${subPath == null ? '' : '/$subPath'}';
}

final _segments = RegExp(r'^[A-Za-z0-9._-]+$');
final _shorthand = RegExp(r'^([A-Za-z0-9._-]+)/([A-Za-z0-9._-]+)$');

/// Reads what a person pasted. Null when it cannot be read as a GitHub
/// address at all; the caller shows 地址不正确.
GitHubPluginRef? parseGitHubPluginRef(String input) {
  var text = input.trim();
  if (text.isEmpty || text.length > 512) return null;
  if (text.endsWith('.git')) text = text.substring(0, text.length - 4);
  if (text.startsWith('git@github.com:')) text = 'https://github.com/${text.substring('git@github.com:'.length)}';
  if (text.contains(' ')) return null;

  // OWNER/REPO
  if (!text.contains('/') || !text.contains('://')) {
    final match = _shorthand.firstMatch(text);
    if (match == null) return null;
    return _makeRef(match.group(1)!, match.group(2)!, null, null);
  }

  final uri = Uri.tryParse(text);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return null;
  if (uri.host != 'github.com' && uri.host != 'www.github.com') return null;
  final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (parts.length < 2) return null;

  // /OWNER/REPO/tree|blob|releases/tag|commit/REF/...  → keep REF and the rest.
  if (parts.length >= 4 && (parts[2] == 'tree' || parts[2] == 'blob')) {
    return _makeRef(
      parts[0],
      parts[1],
      parts[3],
      parts.length > 4 ? Uri.decodeComponent(parts.skip(4).join('/')) : null,
    );
  }
  if (parts.length >= 4 && parts[2] == 'releases' && parts[3] == 'tag' && parts.length >= 5) {
    return _makeRef(parts[0], parts[1], parts[4], null);
  }
  if (parts.length >= 4 && parts[2] == 'commit') {
    return _makeRef(parts[0], parts[1], parts[3], null);
  }
  return _makeRef(parts[0], parts[1], null, null);
}

GitHubPluginRef? _makeRef(String owner, String repo, String? ref, String? subPath) {
  if (!_segments.hasMatch(owner) || !_segments.hasMatch(repo)) return null;
  final safeSub = subPath?.split('/').where((s) => s.isNotEmpty).toList();
  if (safeSub != null && safeSub.any((s) => s == '.' || s == '..' || !_segments.hasMatch(s))) return null;
  return GitHubPluginRef(owner, repo, ref: ref, subPath: safeSub?.join('/'));
}

/// Fetches the repository as a `.tar.gz` into the system temp directory. The
/// caller owns (and deletes) the file.
Future<File> downloadGitHubPlugin(
  GitHubPluginRef ref, {
  HttpClient? http,
  void Function(String phase)? onPhase,
}) async {
  final client = http ?? HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final branch = ref.ref ?? await _defaultBranch(client, ref);
    onPhase?.call('archive');
    final candidates = [
      'https://codeload.github.com/${ref.owner}/${ref.repo}/tar.gz/refs/heads/$branch',
      'https://codeload.github.com/${ref.owner}/${ref.repo}/tar.gz/refs/tags/$branch',
      'https://codeload.github.com/${ref.owner}/${ref.repo}/tar.gz/$branch',
    ];
    Object? lastError;
    for (final candidate in candidates) {
      try {
        final bytes = await _get(client, Uri.parse(candidate), limit: _archiveLimit);
        final file = await Directory.systemTemp.createTemp('dsh-github-plugin-');
        final target = File('${file.path}/source.tgz');
        await target.writeAsBytes(bytes, flush: true);
        return target;
      } on GitHubPluginException catch (error) {
        lastError = error;
        if (error.problem == GitHubPluginProblem.tooLarge) rethrow;
      }
    }
    throw lastError is GitHubPluginException
        ? lastError
        : const GitHubPluginException(GitHubPluginProblem.network);
  } finally {
    if (http == null) client.close(force: true);
  }
}

Future<String> _defaultBranch(HttpClient client, GitHubPluginRef ref) async {
  try {
    final body = await _get(
      client,
      Uri.parse('https://api.github.com/repos/${ref.owner}/${ref.repo}'),
      limit: 512 * 1024,
      headers: const {'accept': 'application/vnd.github+json'},
    );
    final json = jsonDecode(utf8.decode(body));
    final branch = json is Map ? json['default_branch'] : null;
    if (branch is String && branch.isNotEmpty && !branch.contains('/')) return branch;
  } on GitHubPluginException catch (error) {
    if (error.problem == GitHubPluginProblem.notFound) rethrow;
    // No API (rate limit, offline DNS for api.github.com): the archive tries
    // main, then master.
  }
  return 'main';
}

Future<Uint8List> _get(
  HttpClient client,
  Uri url, {
  required int limit,
  Map<String, String> headers = const {},
}) async {
  final HttpClientResponse response;
  final HttpClientRequest request;
  try {
    request = await client.getUrl(url);
    for (final entry in headers.entries) {
      request.headers.set(entry.key, entry.value);
    }
    request.headers.set(HttpHeaders.userAgentHeader, 'dsh-pro');
    response = await request.close();
  } on Object catch (error) {
    throw GitHubPluginException(GitHubPluginProblem.network, '$error');
  }
  if (response.statusCode == 404 || response.statusCode == 403 || response.statusCode == 451) {
    await response.drain<void>();
    throw const GitHubPluginException(GitHubPluginProblem.notFound);
  }
  if (response.statusCode != 200) {
    await response.drain<void>();
    throw GitHubPluginException(GitHubPluginProblem.network, 'HTTP ${response.statusCode}');
  }
  final builder = BytesBuilder(copy: false);
  await for (final chunk in response) {
    builder.add(chunk);
    if (builder.length > limit) throw const GitHubPluginException(GitHubPluginProblem.tooLarge);
  }
  return builder.takeBytes();
}

const _archiveLimit = 40 * 1024 * 1024;
const _tarLimit = 160 * 1024 * 1024;
const _entryLimit = 24 * 1024 * 1024;
const _manifestLimit = 256 * 1024;

/// Turns the fetched repository tarball into an npm-style `package/…` tarball
/// at [outPath], and answers the plugin's name and version.
///
/// Runs in an isolate: a repository is tens of megabytes and two passes over it
/// must not land on the UI thread.
Future<({String name, String version})> packGitHubPlugin(
  String tarGzPath,
  String outPath, {
  String? subPath,
  void Function(String phase)? onPhase,
}) => Isolate.run(() => _pack(tarGzPath, outPath, subPath));

({String name, String version}) _pack(String tarGzPath, String outPath, String? subPath) {
  final tar = File('$tarGzPath.tar');
  try {
    _gunzip(tarGzPath, tar.path);
    final root = _findPluginRoot(tar.path, subPath);
    if (root == null) throw const GitHubPluginException(GitHubPluginProblem.noPlugin);
    final manifest = _readManifest(tar.path, root);
    _repack(tar.path, root, outPath);
    return manifest;
  } on ArchiveLimitException {
    throw const GitHubPluginException(GitHubPluginProblem.tooLarge);
  } on ArchiveException {
    throw const GitHubPluginException(GitHubPluginProblem.readFailed);
  } on FormatException {
    throw const GitHubPluginException(GitHubPluginProblem.readFailed);
  } finally {
    if (tar.existsSync()) {
      try {
        tar.deleteSync();
      } on FileSystemException {
        // The temp directory is cleared by the OS.
      }
    }
  }
}

void _gunzip(String source, String target) {
  final compressed = InputFileStream(source);
  try {
    final output = OutputFileStream(target);
    try {
      if (!const GZipDecoder().decodeStream(compressed, output, verify: true, maxOutputSize: _tarLimit)) {
        throw const GitHubPluginException(GitHubPluginProblem.readFailed);
      }
    } finally {
      output.closeSync();
    }
  } finally {
    compressed.closeSync();
  }
}

/// A plugin's directory is the one holding a `package.json` with `dsh.bundle`.
/// GitHub's tarball puts everything under `<repo>-<ref>/`, hence the extra
/// segment. A `subPath` (from `/tree/ref/sub/dir`) narrows the search and wins.
String? _findPluginRoot(String tarPath, String subPath) {
  final wanted = subPath == null ? null : subPath.replaceAll(RegExp(r'/+$'), '');
  final candidates = <String, int>{}; // root → depth
  final input = InputFileStream(tarPath);
  try {
    TarDecoder().decodeStream(
      input,
      verify: true,
      keepEntries: false,
      callback: (entry) {
        if (!entry.isFile || entry.isSymbolicLink) return;
        final parts = entry.name.split('/').where((s) => s.isNotEmpty).toList();
        if (parts.isEmpty || parts.any((part) => part == '.' || part == '..') || entry.name.contains(r'\')) {
          throw const GitHubPluginException(GitHubPluginProblem.readFailed);
        }
        if (parts.last != 'package.json' || entry.size < 1 || entry.size > _manifestLimit) return;
        // <repo>-<ref>/…/package.json → drop the archive prefix
        if (parts.length < 2) return;
        final root = parts.sublist(1, parts.length - 1).join('/');
        if (wanted != null && root.isNotEmpty && root != wanted && !root.endsWith('/$wanted')) return;
        final value = jsonDecode(utf8.decode(entry.content));
        if (value is! Map || value['dsh'] is! Map || (value['dsh'] as Map)['bundle'] is! Map) return;
        candidates[root] = parts.length;
      },
    );
  } finally {
    input.closeSync();
  }
  if (candidates.isEmpty) return null;
  if (wanted != null) {
    for (final root in candidates.keys) {
      if (root == wanted || root.endsWith('/$wanted')) return root;
    }
  }
  // Shallowest wins: a repository that ships several examples keeps its top one.
  final sorted = candidates.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  return sorted.first.key;
}

({String name, String version}) _readManifest(String tarPath, String root) {
  ({String name, String version})? found;
  final wantedName = root.isEmpty ? 'package.json' : '$root/package.json';
  final input = InputFileStream(tarPath);
  try {
    TarDecoder().decodeStream(
      input,
      verify: true,
      keepEntries: false,
      callback: (entry) {
        if (found != null || !entry.isFile || entry.name != wantedName) return;
        final value = jsonDecode(utf8.decode(entry.content));
        if (value is! Map) return;
        final name = value['name'];
        final version = value['version'];
        if (name is! String || version is! String || name.isEmpty || version.isEmpty) return;
        found = (name: name, version: version);
      },
    );
  } finally {
    input.closeSync();
  }
  return found ?? (throw const GitHubPluginException(GitHubPluginProblem.readFailed));
}

void _repack(String tarPath, String root, String outPath) {
  final files = <String, Uint8List>{};
  var total = 0;
  final input = InputFileStream(tarPath);
  try {
    TarDecoder().decodeStream(
      input,
      verify: true,
      keepEntries: false,
      callback: (entry) {
        if (!entry.isFile || entry.isSymbolicLink) return;
        final prefix = root.isEmpty ? '' : '$root/';
        if (prefix.isNotEmpty && !entry.name.startsWith(prefix)) return;
        final relative = entry.name.substring(prefix.length);
        if (relative.isEmpty || relative.contains('..')) return;
        final bytes = Uint8List.fromList(entry.content);
        total += bytes.length;
        if (total > _entryLimit) throw const GitHubPluginException(GitHubPluginProblem.tooLarge);
        files['package/$relative'] = bytes;
      },
    );
  } finally {
    input.closeSync();
  }
  if (files.isEmpty) throw const GitHubPluginException(GitHubPluginProblem.noPlugin);
  final tar = _tar(files);
  final gz = gzip.encode(tar);
  File(outPath).writeAsBytesSync(gz, flush: true);
}

Uint8List _tar(Map<String, Uint8List> files) {
  final builder = BytesBuilder(copy: false);
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  for (final entry in files.entries) {
    builder.add(_header(entry.key, entry.value.length, now));
    builder.add(entry.value);
    final pad = (512 - entry.value.length % 512) % 512;
    if (pad > 0) builder.add(Uint8List(pad));
  }
  builder.add(Uint8List(1024)); // two empty blocks end a tar
  return builder.takeBytes();
}

Uint8List _header(String name, int size, int mtime) {
  final header = Uint8List(512);
  void put(int offset, String value) {
    final bytes = ascii.encode(value);
    header.setRange(offset, offset + bytes.length, bytes);
  }

  void octal(int offset, int length, int value) {
    final text = value.toRadixString(8).padLeft(length - 1, '0');
    put(offset, text.substring(text.length - (length - 1)));
    header[offset + length - 1] = 0;
  }

  put(0, name.length > 100 ? name.substring(name.length - 100) : name);
  octal(100, 8, 0x1A4); // 0644
  octal(108, 8, 0);
  octal(116, 8, 0);
  octal(124, 12, size);
  octal(136, 12, mtime);
  put(148, '        '); // checksum placeholder
  header[156] = 0x30; // '0' = regular file
  put(257, 'ustar\u0000');
  put(263, '00');
  var sum = 0;
  for (final byte in header) {
    sum += byte;
  }
  put(148, sum.toRadixString(8).padLeft(6, '0'));
  header[154] = 0;
  header[155] = 0x20;
  return header;
}
