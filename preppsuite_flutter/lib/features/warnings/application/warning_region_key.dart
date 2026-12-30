/// The places in a stored warning's `regionKey`.
///
/// Usually one: a five-digit district or a Bundesland's two letters. A
/// warning can be for several, and then they stand side by side, joined by
/// commas: the counties of a Swedish message (#531), the two districts of
/// "Kreis und Stadt München" (#548), the Länder of a storm along a border
/// (#549). It is for a household as soon as one of them is, so nobody may
/// compare the key as a whole.
///
/// None is not nowhere: a warning without a place concerns everyone.
List<String> regionKeysOf(String? regionKey) =>
    regionKey == null || regionKey.isEmpty ? const [] : regionKey.split(',');

/// [keys] as a `regionKey`, or null where there is none. Sorted, so that
/// the same places are the same key whatever order a feed names them in.
String? joinRegionKeys(Iterable<String> keys) =>
    keys.isEmpty ? null : (keys.toSet().toList()..sort()).join(',');
