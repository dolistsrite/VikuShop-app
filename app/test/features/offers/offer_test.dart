import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_mobile/features/offers/application/offer.dart';

/// Offer titles as typed by hand in MS To Do and Vikunja before this fork
/// gave offers fields.
void main() {
  group('parseOfferTitle', () {
    test('price, amount, shop, note and date; the bracketed price per unit '
        'is dropped', () {
      final offer = parseOfferTitle(
        '1.49€/180g (8.28€/kg) #Aldi Wintertraum 30.11.26',
      );
      expect(offer.price, 1.49);
      expect(offer.amount, 180);
      expect(offer.unit, OfferUnit.gram);
      expect(offer.stores, ['Aldi']);
      expect(offer.note, 'Wintertraum');
      expect(offer.date, DateTime(2026, 11, 30));
      expect(offer.unitPrice, closeTo(8.28, 0.005));
    });

    test('millilitres and litres, two shops, a short date', () {
      final ml = parseOfferTitle('1.29€/500ml #Kaufland 2.12.26');
      expect((ml.price, ml.amount, ml.unit), (1.29, 500, OfferUnit.millilitre));
      expect(ml.unitPrice, closeTo(2.58, 0.005));
      expect(ml.date, DateTime(2026, 12, 2));

      final litre = parseOfferTitle('0.99€/1L Softlan #Kaufland #App 19.11.26');
      expect((litre.amount, litre.unit), (1, OfferUnit.litre));
      expect(litre.stores, ['Kaufland', 'App']);
      expect(litre.note, 'Softlan');
    });

    test('a space before the slash, and wash loads', () {
      expect(
        parseOfferTitle('1.99€ /350g (5.69€/kg) #Aldi 09.11.26').amount,
        350,
      );
      final loads = parseOfferTitle(
        '0.88€ 45 WL nax 3 Fl. Softlan #Edeka #App 09.11.26',
      );
      expect((loads.amount, loads.unit), (45, OfferUnit.washLoad));
      expect(loads.unitPrice, closeTo(0.0196, 0.0001));
    });

    test('a price alone, and shops alone', () {
      final price = parseOfferTitle('2.22€ #Edeka 04.03.24');
      expect((price.price, price.amount), (2.22, null));
      expect(price.date, DateTime(2024, 3, 4));

      final shops = parseOfferTitle(
        '#Kaufland #Netto #Lidl #Rewe #Aldi #Edeka',
      );
      expect(shops.isStoresOnly, isTrue);
      expect(shops.stores, hasLength(6));
    });

    test('a shop named twice counts once', () {
      expect(
        parseOfferTitle('#Edeka #Kaufland #Netto #Lidl #Rewe #Aldi #Edeka')
            .stores,
        hasLength(6),
      );
    });
  });

  test('formatOfferTitle writes every offer the same way', () {
    final offer = Offer(
      price: 1.49,
      amount: 180,
      unit: OfferUnit.gram,
      count: 2,
      stores: const ['Aldi'],
      date: DateTime(2026, 11, 30),
      note: 'Wintertraum',
    );
    expect(
      formatOfferTitle(offer),
      '1,49 € · 180 g · 8,28 €/kg · 2× · Wintertraum · #Aldi · 30.11.26',
    );
    expect(
      formatOfferTitle(
        const Offer(price: 2.5, amount: 300, unit: OfferUnit.sheet),
      ),
      '2,50 € · 300 Blatt · 0,83 €/100 Blatt',
    );
  });

  test('a formatted title reads back as the same offer', () {
    final offer = Offer(
      price: 0.99,
      amount: 1,
      unit: OfferUnit.litre,
      count: 3,
      stores: const ['Netto', 'Lidl'],
      date: DateTime(2026, 12, 4),
      note: 'Softlan',
    );
    final back = parseOfferTitle(formatOfferTitle(offer));
    expect(back.price, offer.price);
    expect(back.amount, offer.amount);
    expect(back.unit, offer.unit);
    expect(back.count, offer.count);
    expect(back.stores, offer.stores);
    expect(back.date, offer.date);
    // Neither the separators nor the price per unit stay behind.
    expect(back.note, offer.note);
    expect(back, offer);
  });

  test('a formatted title reads back the same, over and over', () {
    final offer = Offer(
      price: 2.5,
      amount: 300,
      unit: OfferUnit.sheet,
      stores: const ['Aldi'],
      date: DateTime(2026, 11, 30),
      note: 'Zewa · weich',
    );
    final once = formatOfferTitle(offer);
    final back = parseOfferTitle(once);
    expect(back, offer);
    expect(formatOfferTitle(back), once);
  });

  test('a day the month does not have is no date and stays in the note', () {
    final offer = parseOfferTitle('1.49€ #Aldi 31.02.26');
    expect(offer.date, isNull);
    expect(offer.note, '31.02.26');
    expect(parseOfferTitle('1.49€ 29.02.28').date, DateTime(2028, 2, 29));
    expect(parseOfferTitle('1.49€ 29.02.27').date, isNull);
  });

  test('a price per unit alone stays the price', () {
    final offer = parseOfferTitle('2.99€/kg #Aldi');
    expect(offer.price, 2.99);
    expect(offer.stores, ['Aldi']);
  });

  group('shops', () {
    test('read with a star too, the label prefix of this fork', () {
      final offer = parseOfferTitle('1.49€/180g *Aldi #Lidl *Aldi 30.11.26');
      expect(offer.stores, ['Aldi', 'Lidl']);
      expect(offer.note, isEmpty);
    });

    test('a star inside a word or before a sign is no shop', () {
      final offer = parseOfferTitle('2*3 Pack * Sonder');
      expect(offer.stores, isEmpty);
      expect(offer.note, '2*3 Pack * Sonder');
    });

    test('are still written with a hash', () {
      expect(formatOfferTitle(const Offer(stores: ['Aldi'])), '#Aldi');
    });
  });
}
