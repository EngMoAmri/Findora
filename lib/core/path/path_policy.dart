import 'package:path/path.dart' as p;

/// Applies the current host operating system's path rules.
///
/// All paths exposed by this policy are normalized absolute paths. Containment
/// is calculated from a relative path, rather than a raw string prefix, so a
/// sibling such as `/data/archive` is never considered within `/data/a`.
final class PathPolicy {
  PathPolicy({p.Context? context}) : _context = context ?? p.context;

  final p.Context _context;

  /// Converts [path] to an absolute, normalized path using host path rules.
  String normalizeRoot(String path) {
    if (path.trim().isEmpty) {
      throw ArgumentError.value(path, 'path', 'must not be empty');
    }
    return _context.normalize(_context.absolute(path));
  }

  /// Returns whether [candidate] is [root] itself or a path contained by it.
  bool isWithin(String candidate, String root) {
    final normalizedCandidate = normalizeRoot(candidate);
    final normalizedRoot = normalizeRoot(root);
    final relative = _context.relative(
      normalizedCandidate,
      from: normalizedRoot,
    );

    if (_context.isAbsolute(relative)) {
      return false;
    }

    final segments = _context.split(relative);
    return segments.isEmpty || segments.first != '..';
  }

  /// Returns whether [candidate] is contained by, but not equal to, [root].
  bool isDescendant(String candidate, String root) {
    final normalizedCandidate = normalizeRoot(candidate);
    final normalizedRoot = normalizeRoot(root);
    return normalizedCandidate != normalizedRoot &&
        isWithin(normalizedCandidate, normalizedRoot);
  }
}
