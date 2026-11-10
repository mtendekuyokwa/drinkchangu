/// The backend's `Budget` enum: roughly what someone puts in per round.
enum Budget {
  low('LOW', 'Up to 10k', 'A few beers'),
  mid('MID', '10k – 25k', 'A share of a bottle'),
  high('HIGH', '25k+', 'Top shelf');

  const Budget(this.wire, this.label, this.hint);

  final String wire;
  final String label;
  final String hint;

  static Budget? fromWire(Object? value) {
    for (final b in values) {
      if (b.wire == value) return b;
    }
    return null;
  }
}
