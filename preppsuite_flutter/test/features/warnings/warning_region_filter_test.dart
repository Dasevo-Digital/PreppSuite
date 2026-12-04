import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_region_filter.dart';

/// The filter is the key of the warning poll (#452): equal where the same
/// feeds are asked for the same places, different wherever they are not.
void main() {
  const wolfsburg = WarningRegion(
    kind: WarningRegionKind.kreis,
    value: '03103',
    label: 'Oma',
  );
  const peine = WarningRegion(kind: WarningRegionKind.kreis, value: '03157');
  const niedersachsen = WarningRegion(
    kind: WarningRegionKind.bundesland,
    value: 'NI',
  );

  WarningRegionFilter filter({
    String countryCode = 'DE',
    String? ownRegionKey = '031010000000',
    List<WarningRegion> extraRegions = const [wolfsburg, peine],
  }) => WarningRegionFilter(
    countryCode: countryCode,
    ownRegionKey: ownRegionKey,
    extraRegions: extraRegions,
  );

  void expectEqual(Object a, Object b) {
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  }

  group('WarningRegion', () {
    test('the same kind and value are the same place', () {
      expectEqual(
        wolfsburg,
        // Not the same object: a new one, as read back from storage.
        WarningRegion.decode(wolfsburg.encode())!,
      );
    });

    test('its name is not part of it', () {
      expectEqual(wolfsburg, wolfsburg.copyWith(label: 'Arbeit'));
      expectEqual(wolfsburg, wolfsburg.copyWith(clearLabel: true));
    });

    test('another value or kind is another place', () {
      expect(wolfsburg, isNot(peine));
      expect(
        const WarningRegion(kind: WarningRegionKind.kreis, value: 'NI'),
        isNot(niedersachsen),
      );
    });
  });

  group('WarningRegionFilter', () {
    test('the same country, own key and places are equal', () {
      expectEqual(
        filter(),
        filter(
          extraRegions: [
            for (final region in [wolfsburg, peine])
              WarningRegion.decode(region.encode())!,
          ],
        ),
      );
      expectEqual(
        filter(ownRegionKey: null, extraRegions: const []),
        filter(ownRegionKey: null, extraRegions: []),
      );
    });

    test('a renamed place is the same filter', () {
      expectEqual(
        filter(),
        filter(
          extraRegions: [
            wolfsburg.copyWith(label: 'Arbeit'),
            peine,
          ],
        ),
      );
    });

    test('another country, own key or place is another filter', () {
      for (final other in [
        filter(countryCode: 'AT'),
        filter(ownRegionKey: '091620000000'),
        filter(ownRegionKey: null),
        filter(extraRegions: const [wolfsburg]),
        filter(extraRegions: const [wolfsburg, peine, niedersachsen]),
        filter(extraRegions: const [wolfsburg, niedersachsen]),
        filter(extraRegions: const []),
      ]) {
        expect(other, isNot(filter()));
      }
    });

    test('the places count in their order', () {
      expect(filter(extraRegions: const [peine, wolfsburg]), isNot(filter()));
    });

    test('works as a key', () {
      final keys = {filter(), filter(), filter(countryCode: 'AT')};
      expect(keys, hasLength(2));
      expect(keys.contains(filter()), isTrue);
    });
  });
}
