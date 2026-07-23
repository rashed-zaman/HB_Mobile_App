/// Pcs → Than for EXPRESS Lungi lines (same rule as web B2B: qty / 4).
double computeExpressThanQty({
  required double quantity,
  String? subGroupName,
}) {
  final sg = subGroupName?.trim().toLowerCase();
  if (sg != 'lungi') {
    return 0;
  }
  if (quantity <= 0) {
    return 0;
  }
  return double.parse((quantity / 4).toStringAsFixed(2));
}
