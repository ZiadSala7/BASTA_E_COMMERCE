/// The price slider of the products filter (APP-18): it spans the prices of
/// the products on screen, in steps a customer can use, instead of
/// 0-10,000 JOD in 500 JOD steps.
abstract final class PriceFilterRange {
  /// "No upper limit": products loaded later, above the slider, still show.
  static const double noLimit = 10000;

  /// The slider's end: the highest price rounded up to a round number.
  static double ceilingFor(Iterable<double?> prices) {
    var highest = 0.0;
    for (final price in prices) {
      if (price != null && price > highest) highest = price;
    }
    if (highest <= 0) return 100;
    final step = _stepFor(highest);
    return (highest / step).ceil() * step;
  }

  /// One stop per round step (1, 5, 10, 50 or 100 JOD).
  static int divisionsFor(double ceiling) {
    final divisions = (ceiling / _stepFor(ceiling)).round();
    return divisions < 1 ? 1 : divisions;
  }

  static double _stepFor(double value) {
    if (value <= 50) return 1;
    if (value <= 200) return 5;
    if (value <= 1000) return 10;
    if (value <= 5000) return 50;
    return 100;
  }

  /// [value] limited to the slider ([noLimit] shows as the slider's end).
  static double clampToSlider(double value, double ceiling) =>
      value.clamp(0, ceiling).toDouble();

  /// What is kept after "apply": the slider's end means no upper limit.
  static double maxFromSlider(double value, double ceiling) =>
      value >= ceiling ? noLimit : value;
}
