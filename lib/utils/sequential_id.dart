/// Formats a sequential counter as a zero-padded document ID
/// (`001`, `002`, …). Values past 999 simply grow (`1000`, …).
String sequentialDocId(int value) => value.toString().padLeft(3, '0');

/// Numeric value of an ID that is entirely digits, or null for legacy
/// random/composite IDs (which are ignored by sequential allocation).
int? sequentialValueOf(String id) {
  if (id.isEmpty || !RegExp(r'^\d+$').hasMatch(id)) return null;
  return int.tryParse(id);
}

/// Highest sequential value among [ids], or 0 when there are none.
int maxSequentialValue(Iterable<String> ids) {
  var max = 0;
  for (final id in ids) {
    final value = sequentialValueOf(id);
    if (value != null && value > max) max = value;
  }
  return max;
}
