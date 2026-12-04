import 'package:flutter/foundation.dart';

/// The units an offer's amount comes in, with the amount its price per
/// unit is given for: per kilogram for grams, per litre for millilitres,
/// per 100 sheets for toilet paper.
enum OfferUnit {
  gram('g', 1000, 'kg'),
  kilogram('kg', 1, 'kg'),
  millilitre('ml', 1000, 'l'),
  litre('l', 1, 'l'),
  piece('Stück', 1, 'Stück'),
  washLoad('WL', 1, 'WL'),
  sheet('Blatt', 100, '100 Blatt'),
  roll('Rolle', 1, 'Rolle');

  new(this.label, this.perBase, this.baseLabel);

  /// As the title writes it.
  final String label;

  /// How many of this unit the price per unit is given for.
  final num perBase;

  /// What the price per unit is per, such as "kg".
  final String baseLabel;

  static OfferUnit? parse(String text) => switch (text.toLowerCase()) {
    'g' => gram,
    'kg' => kilogram,
    'ml' => millilitre,
    'l' => litre,
    'stück' || 'st' || 'stk' => piece,
    'wl' => washLoad,
    'blatt' => sheet,
    'rolle' || 'rollen' => roll,
    _ => null,
  };
}

/// One offer for an article: a subtask of it in a shopping list. This
/// fork writes it into the subtask's title in one form and reads the
/// titles typed by hand before ([parseOfferTitle]).
@immutable
final class Offer {
  const new({
    this.price,
    this.amount,
    this.unit,
    this.count,
    this.stores = const [],
    this.date,
    this.note = '',
  });

  /// In euros.
  final double? price;
  final double? amount;
  final OfferUnit? unit;

  /// How many to buy.
  final int? count;

  /// The shops, as label titles without the hash (or star).
  final List<String> stores;

  /// The day the offer was seen or is valid from.
  final DateTime? date;

  /// What else the title said, such as a brand or a variety.
  final String note;

  /// The price per [OfferUnit.baseLabel], or null without price and amount.
  double? get unitPrice {
    final price = this.price;
    final amount = this.amount;
    final unit = this.unit;
    if (price == null || amount == null || unit == null || amount <= 0) {
      return null;
    }
    return price / amount * unit.perBase;
  }

  /// A shop only, as for bread "at Lidl or Netto": no price.
  bool get isStoresOnly => price == null && stores.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is Offer &&
      other.price == price &&
      other.amount == amount &&
      other.unit == unit &&
      other.count == count &&
      _sameList(other.stores, stores) &&
      other.date == date &&
      other.note == note;

  @override
  int get hashCode => Object.hash(
    price,
    amount,
    unit,
    count,
    Object.hashAll(stores),
    date,
    note,
  );

  @override
  String toString() =>
      'Offer($price € / $amount ${unit?.label}, $count×, $stores, $date, '
      '"$note")';
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final _price = RegExp(r'(\d+(?:[.,]\d+)?)\s*€');
final _amount = RegExp(
  r'/?\s*(\d+(?:[.,]\d+)?)\s*(kg|g|ml|l|wl|blatt|stück|stk|st|rollen|rolle)'
  r'(?![\p{L}\d])',
  caseSensitive: false,
  unicode: true,
);
final _unitPriceNote = RegExp(r'\(\s*\d+(?:[.,]\d+)?\s*€\s*/[^)]*\)');
// A price per unit as formatOfferTitle writes it, without brackets, such
// as "8,28 €/kg"; only dropped after the price itself was found.
final _unitPrice = RegExp(
  r'\d+(?:[.,]\d+)?\s*€\s*/\s*(?:kg|l|stück|wl|100\s*blatt|rolle)'
  r'(?![\p{L}\d])',
  caseSensitive: false,
  unicode: true,
);
// A shop: "#Aldi", or "*Aldi" (this fork's label prefix) at the start, after
// a space or after the separator "·".
final _store = RegExp(
  r'(?:#|(?<![^\s·])\*)([\p{L}\d][\p{L}\d_-]*)',
  unicode: true,
);
final _date = RegExp(r'\b(\d{1,2})\.(\d{1,2})\.(\d{2}|\d{4})\b');
final _count = RegExp(r'\b(\d+)\s*[x×](?!\w)', caseSensitive: false);

double _number(String text) => double.parse(text.replaceAll(',', '.'));

/// What a hand-typed offer title says, such as
/// "1.49€/180g (8.28€/kg) #Aldi Wintertraum 30.11.26": the price, the
/// amount and its unit, the shops (each `#tag` or `*tag`), the date, and
/// the rest as a note; a price per unit in brackets, or after the price as
/// [formatOfferTitle] writes it, is dropped, as the offer works it out. The
/// separators "·" of [formatOfferTitle] are dropped too, so that its titles
/// read back as the same offer. A day the month does not have is no date.
/// Parts it cannot find stay null.
Offer parseOfferTitle(String title) {
  var rest = title;
  String take(RegExpMatch match) {
    rest = rest.replaceRange(match.start, match.end, ' ' * match[0]!.length);
    return match[0]!;
  }

  _unitPriceNote.allMatches(title).toList().reversed.forEach(take);
  double? price;
  if (_price.firstMatch(rest) case final match?) {
    price = _number(match[1]!);
    take(match);
    _unitPrice.allMatches(rest).toList().reversed.forEach(take);
  }
  double? amount;
  OfferUnit? unit;
  if (_amount.firstMatch(rest) case final match?) {
    amount = _number(match[1]!);
    unit = OfferUnit.parse(match[2]!);
    take(match);
  }
  int? count;
  if (_count.firstMatch(rest) case final match?) {
    count = int.parse(match[1]!);
    take(match);
  }
  final stores = <String>[];
  for (final match in _store.allMatches(rest).toList()) {
    final name = match[1]!;
    if (!stores.contains(name)) stores.add(name);
  }
  _store.allMatches(rest).toList().reversed.forEach(take);
  DateTime? date;
  if (_date.firstMatch(rest) case final match?) {
    final year = int.parse(match[3]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[1]!);
    final read = DateTime(year < 100 ? 2000 + year : year, month, day);
    // DateTime rolls 31.02. over into March: not a date, then.
    if (read.month == month && read.day == day) {
      date = read;
      take(match);
    }
  }
  final note = [
    for (final part in rest.split('·'))
      if (part.replaceAll(RegExp(r'\s+'), ' ').trim() case final text
          when text.isNotEmpty)
        text,
  ].join(' · ');
  return Offer(
    price: price,
    amount: amount,
    unit: unit,
    count: count,
    stores: stores,
    date: date,
    note: note,
  );
}

/// [offer] as this fork writes it into a title, the same for everyone:
/// "1,49 € · 180 g · 8,28 €/kg · 2× · Wintertraum · #Aldi · 30.11.26".
String formatOfferTitle(Offer offer) {
  String euros(double value) =>
      '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  String amount(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString().replaceAll('.', ',');
  final date = offer.date;
  return [
    if (offer.price case final price?) euros(price),
    if (offer.amount case final value? when offer.unit != null)
      '${amount(value)} ${offer.unit!.label}',
    if (offer.unitPrice case final perUnit?)
      '${euros(perUnit)}/${offer.unit!.baseLabel}',
    if (offer.count case final count?) '$count×',
    if (offer.note.isNotEmpty) offer.note,
    ...[for (final store in offer.stores) '#$store'],
    if (date != null) _shortDate(date),
  ].join(' · ');
}

String _shortDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}.${two(date.month)}.${two(date.year % 100)}';
}
