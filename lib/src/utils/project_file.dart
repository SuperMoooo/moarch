import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Reads one project file as text: [readProjectFile], which throws on a file
/// that is not text, or [UnreadableFiles.read], which keeps a list of them.
typedef ReadProjectFile = String Function(File file);

/// A project file whose bytes are not UTF-8 text.
///
/// A [FileSystemException] with no `osError`, which is how `MoarchRunner` and
/// the commands already recognise a file that opened but did not decode.
class UnreadableFileException extends FileSystemException {
  /// Creates the exception for the file at [path].
  const UnreadableFileException(String path, {required this.isBinaryPlist})
    : super('it is not UTF-8 text', path);

  /// Whether the file is a property list in Apple's binary format, which is
  /// converted to XML rather than saved again as UTF-8.
  final bool isBinaryPlist;
}

/// The text of [file].
///
/// Throws an [UnreadableFileException] when its bytes are not UTF-8 or hold a
/// NUL: UTF-16 without a byte-order mark decodes as valid UTF-8 with a NUL
/// after every letter, and nothing would match in it.
String readProjectFile(File file) {
  final bytes = file.readAsBytesSync();
  return _textOf(bytes) ??
      (throw UnreadableFileException(
        file.path,
        isBinaryPlist: _startsWith(bytes, _binaryPlistMark),
      ));
}

/// One file a run needed and could not read.
class UnreadableFile {
  /// Creates the record of what [error] says about the file at [path].
  UnreadableFile(this.path, FileSystemException error)
    : isBinaryPlist = error is UnreadableFileException && error.isBinaryPlist,
      problem = error is UnreadableFileException
          ? 'is not UTF-8 text'
          : 'cannot be opened: ${error.osError?.message ?? error.message}',
      _didOpen = error is UnreadableFileException;

  /// Absolute, normalized path.
  final String path;

  /// What is wrong, to be read after the file's name.
  final String problem;

  /// Whether the file is a property list in Apple's binary format.
  final bool isBinaryPlist;

  final bool _didOpen;

  /// What the developer does about it, as a sentence.
  String get advice {
    if (!_didOpen) {
      return 'Close the program using it, or check its permissions.';
    }
    if (isBinaryPlist && p.basename(path) == 'project.pbxproj') {
      return 'Change any setting in Xcode, which saves it as text.';
    }
    return isBinaryPlist
        ? 'Convert it to XML with `plutil -convert xml1 <file>`.'
        : 'Save it as UTF-8 text.';
  }

  /// The path relative to [projectRoot], with forward slashes.
  String pathIn(String projectRoot) =>
      p.posix.joinAll(p.split(p.relative(path, from: p.absolute(projectRoot))));

  /// The file, what is wrong with it and what to do, in one line.
  String describeIn(String projectRoot) =>
      '${pathIn(projectRoot)} $problem. $advice';
}

/// Reads project files and remembers the ones it could not, so a run names
/// all of them instead of stopping at the first.
///
/// [read] answers an unreadable file with an empty string, which is no
/// answer: whoever reads through this checks [isEmpty] before using anything
/// worked out from what it returned.
class UnreadableFiles {
  final Map<String, UnreadableFile> _byPath = {};

  /// Every file that could not be read, in the order they were met.
  Iterable<UnreadableFile> get all => _byPath.values;

  /// Whether every file read so far was readable.
  bool get isEmpty => _byPath.isEmpty;

  /// Whether a file could not be read.
  bool get isNotEmpty => _byPath.isNotEmpty;

  /// Whether the file at [path] is one of them.
  bool contains(String path) => _byPath.containsKey(_key(path));

  /// The text of [file], or an empty string when it cannot be read.
  String read(File file) {
    try {
      return readProjectFile(file);
    } on FileSystemException catch (error) {
      add(file.path, error);
      return '';
    }
  }

  /// Records that the file at [path] failed with [error].
  void add(String path, FileSystemException error) {
    _byPath.putIfAbsent(_key(path), () => UnreadableFile(_key(path), error));
  }

  /// Adds the files of [other], or only those [where] accepts.
  void addAll(
    UnreadableFiles other, {
    bool Function(UnreadableFile file)? where,
  }) {
    for (final file in where == null ? other.all : other.all.where(where)) {
      _byPath.putIfAbsent(file.path, () => file);
    }
  }

  static String _key(String path) => p.normalize(p.absolute(path));
}

/// Thrown by a step that needs [files] and has changed nothing yet, so its
/// caller can leave that step out and carry on.
class UnreadableFilesException implements Exception {
  /// Creates the exception.
  const UnreadableFilesException(this.files);

  /// The files the step could not read.
  final UnreadableFiles files;

  @override
  String toString() =>
      files.all.map((file) => '${file.path} ${file.problem}').join('; ');
}

const _binaryPlistMark = 'bplist';

String? _textOf(List<int> bytes) {
  if (bytes.contains(0)) return null;
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

bool _startsWith(List<int> bytes, String mark) =>
    bytes.length >= mark.length &&
    ascii.decode(bytes.sublist(0, mark.length), allowInvalid: true) == mark;
