/// This fork: keeps the rows of a multiple choice picker where they first
/// showed while it is open, so that a tap never moves a row and the next tap
/// lands where the finger expects it. A search or filter may still hide rows
/// and bring in new ones, which follow those already shown.
final class StableRowOrder<K> {
  final _rank = <K, int>{};

  /// [rows], those shown before in their first order, new ones after them in
  /// the order given.
  List<T> apply<T>(List<T> rows, K Function(T row) keyOf) {
    for (final row in rows) {
      _rank.putIfAbsent(keyOf(row), () => _rank.length);
    }
    return [...rows]
      ..sort((a, b) => _rank[keyOf(a)]!.compareTo(_rank[keyOf(b)]!));
  }

  /// A row now known by [to], such as a label created here once the server
  /// gave it its id, keeps the place it had as [from].
  void rename(K from, K to) {
    final rank = _rank.remove(from);
    if (rank != null) _rank[to] = rank;
  }
}
