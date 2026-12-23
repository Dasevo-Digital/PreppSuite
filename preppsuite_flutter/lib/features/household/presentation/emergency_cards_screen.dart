import 'package:flutter/material.dart';

import '../../../core/calendar_day.dart';
import '../../../core/feel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/adaptive_columns.dart';
import '../../../core/content_swap.dart';
import '../../../local_db/database.dart';
import '../../sharing/presentation/folder_encryption_section.dart';
import '../../inventory/application/inventory_providers.dart';
import '../../inventory/application/medication_range.dart';
import '../../../model/categories.dart';
import '../application/card_people.dart';
import '../application/card_species.dart';
import '../application/household_member_controller.dart';
import '../application/review_items.dart';
import 'emergency_card_form_screen.dart';
import 'lock_screen_card_dialog.dart';
import 'review_screen.dart';
import 'wallet_cards_screen.dart';
import '../../../core/error_text.dart';
import '../../../core/phone_call.dart';

/// The household's people, and what an ambulance would want to know.
class EmergencyCardsScreen extends ConsumerWidget {
  const EmergencyCardsScreen({super.key, required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final membersAsync = ref.watch(householdMembersProvider(householdId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.emergencyCardsTitle)),
      body: ContentSwap(
        child: membersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text(describeError(l10n, error))),
          // A card per person, side by side on a wide window (#47): the
          // household at a glance rather than one tall column with the
          // rest of the screen empty beside it.
          data: (members) => AdaptiveColumns(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            columnWidth: 480,
            spacing: 12,
            blocks: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.emergencyCardsIntro,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  const _HealthDataNotice(),
                  // Not for a household of animals: they carry no wallet.
                  if (members.any((member) => !member.isAnimal)) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              WalletCardsScreen(householdId: householdId),
                        ),
                      ),
                      icon: const Icon(Icons.content_cut),
                      label: Text(l10n.walletCardsTitle),
                    ),
                  ],
                ],
              ),
              if (members.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.emergencyCardsEmpty,
                    style: theme.textTheme.bodyLarge,
                  ),
                )
              else
                for (final member in members)
                  _MemberCard(
                    member: member,
                    householdId: householdId,
                    l10n: l10n,
                  ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmergencyCardFormScreen(
              householdId: householdId,
              sortOrder: membersAsync.value?.length ?? 0,
            ),
          ),
        ),
        icon: const Icon(Icons.person_add_outlined),
        label: Text(l10n.emergencyCardAdd),
      ),
    );
  }
}

/// Says what this data is and where it goes, before anyone types it in.
///
/// Not a footnote: everything on this screen is health data, and it
/// travels through the shared folder only once that folder is sealed
/// (#428). Until then it stays on the device it was typed on, which is
/// what somebody expecting it on the other telephone needs to read here,
/// before typing a diagnosis twice.
class _HealthDataNotice extends ConsumerWidget {
  const _HealthDataNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final encrypted = ref.watch(folderEncryptedProvider).value;

    // No shared folder at all: nothing leaves the device, so there is
    // nothing to warn about.
    if (encrypted == null) return const SizedBox.shrink();

    final (background, foreground, icon) = encrypted
        ? (
            theme.colorScheme.secondaryContainer,
            theme.colorScheme.onSecondaryContainer,
            Icons.lock_outline,
          )
        : (
            theme.colorScheme.errorContainer,
            theme.colorScheme.onErrorContainer,
            Icons.lock_open_outlined,
          );

    return Card(
      color: background,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                encrypted
                    ? l10n.emergencyCardsHealthEncrypted
                    : l10n.emergencyCardsHealthWarning,
                style: theme.textTheme.bodySmall?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCard extends ConsumerWidget {
  const _MemberCard({
    required this.member,
    required this.householdId,
    required this.l10n,
  });

  final HouseholdMember member;
  final String householdId;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: member.isAnimal
                  ? const Icon(Icons.pets_outlined)
                  : Text(_initial(member.name)),
            ),
            title: Text(member.name),
            subtitle: switch ([
              if (member.cardSpecies case final species?)
                localizeCardSpecies(l10n, species),
              if (member.birthYear case final year?) '$year',
            ]) {
              final parts when parts.isNotEmpty => Text(parts.join(' · ')),
              _ => null,
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.emergencyCardEdit,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EmergencyCardFormScreen(
                        householdId: householdId,
                        existing: member,
                      ),
                    ),
                  ),
                ),
                // A lock screen says who the phone's owner is; an animal
                // is nobody's phone.
                if (!member.isAnimal)
                  IconButton(
                    icon: const Icon(Icons.wallpaper_outlined),
                    tooltip: l10n.lockScreenCardAction,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => LockScreenCardDialog(card: member),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  // Names the person: in a household of five, five
                  // buttons called "remove" are five chances to pick the
                  // wrong one.
                  tooltip: l10n.emergencyCardRemoveConfirm(member.name),
                  onPressed: () => _remove(context, ref),
                ),
              ],
            ),
          ),
          EmergencyCardDetails(
            member: member,
            householdId: householdId,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: ReviewDates(
              householdId: householdId,
              kinds: const {ReviewKind.member},
              memberId: member.clientId,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  static String _initial(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.emergencyCardRemoveConfirm(member.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Feel.removed();

    await ref
        .read(householdMemberControllerProvider(householdId))
        .remove(member);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.emergencyCardRemoved)));
  }
}

/// Everything a card holds, one row each, with what the stores have for
/// this person. On the card itself and in the review (#486).
class EmergencyCardDetails extends ConsumerWidget {
  const EmergencyCardDetails({
    super.key,
    required this.member,
    required this.householdId,
    required this.padding,
  });

  final HouseholdMember member;
  final String householdId;

  /// Around each row.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final items =
        ref.watch(inventoryItemsProvider(householdId)).value ?? const [];
    // Counted from today, so built again when the day changes (#262).
    final today = ref.watch(calendarDayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in _lines(l10n, _stored(l10n, items, today)))
          Padding(
            padding: padding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 140,
                  child: Text(
                    line.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: line.phone == null
                      ? Text(line.value, style: theme.textTheme.bodyMedium)
                      : _CallableValue(
                          value: line.value,
                          phone: line.phone!,
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// The medicines in the stores that are this person's (#150) -- or an
  /// animal's medicines and food (#151) -- each with how long it lasts
  /// where a daily amount says so, and the stock where it does not. Null
  /// when there are none.
  ///
  /// Beside the typed "Dauermedikation", not instead of it: the card says
  /// what is taken, this says whether there is enough of it in the house.
  String? _stored(
    AppLocalizations l10n,
    List<InventoryItem> items,
    DateTime today,
  ) {
    final mine = [
      for (final item in items)
        if (item.memberId == member.clientId &&
            item.deletedAt == null &&
            const {
              InventoryItemCategory.medical,
              InventoryItemCategory.petFood,
            }.contains(InventoryItemCategory.fromName(item.category)))
          item,
    ];
    if (mine.isEmpty) return null;
    final ranges = {
      for (final range in medicationRanges(mine, now: today))
        range.item.clientId: range,
    };
    String days(int count) => switch (count) {
      0 => l10n.medicationZeroDays,
      1 => l10n.medicationOneDay,
      _ => l10n.medicationDays(count),
    };
    return [
      for (final item in mine)
        if (ranges[item.clientId] case final range?)
          l10n.emergencyCardStoredReach(item.name, days(range.wholeDays))
        // Food is counted from today, like a reserve: a sack lasts as many
        // days as the daily amount fits into it.
        else if (item.dailyDose case final perDay? when perDay > 0)
          l10n.emergencyCardStoredReach(
            item.name,
            days((item.quantity / perDay).floor()),
          )
        else
          '${item.name}: ${_amount(l10n, item.quantity)} ${item.unit}'.trim(),
    ].join('\n');
  }

  String _amount(AppLocalizations l10n, double value) =>
      NumberFormat.decimalPattern(
        l10n.localeName,
      ).format(double.parse(value.toStringAsFixed(2)));

  /// Only the fields that were filled in. An empty row would read as
  /// "no allergies" when it means "nobody said".
  List<_CardLine> _lines(AppLocalizations l10n, String? stored) => [
    if (member.chipNumber != null)
      (label: l10n.cardChipNumber, value: member.chipNumber!, phone: null),
    if (member.bloodType != null)
      (
        label: l10n.emergencyCardBloodType,
        value: member.bloodType!,
        phone: null,
      ),
    if (member.allergies != null)
      (
        label: l10n.emergencyCardAllergies,
        value: member.allergies!,
        phone: null,
      ),
    if (member.medication != null)
      (
        label: l10n.emergencyCardMedication,
        value: member.medication!,
        phone: null,
      ),
    if (stored != null)
      (label: l10n.emergencyCardStored, value: stored, phone: null),
    if (member.conditions != null)
      (
        label: l10n.emergencyCardConditions,
        value: member.conditions!,
        phone: null,
      ),
    if (member.insurance != null)
      (
        label: l10n.emergencyCardInsurance,
        value: member.insurance!,
        phone: null,
      ),
    ..._people(
      member.isAnimal ? l10n.cardVet : l10n.emergencyCardDoctor,
      member.doctor,
    ),
    ..._people(
      member.isAnimal ? l10n.cardShelters : l10n.emergencyCardContact,
      member.emergencyContact,
    ),
    if (member.careNeeds != null)
      (
        label: l10n.emergencyCardCareTitle,
        value: member.careNeeds!,
        phone: null,
      ),
    if (member.notes != null)
      (label: l10n.emergencyCardNotes, value: member.notes!, phone: null),
  ];

  /// One row per doctor, and one per person to ring.
  ///
  /// The heading is written once and the rest of the group runs under it
  /// without repeating it — four rows all labelled "Ärztin oder Arzt"
  /// would be a label doing no work. The number is carried separately so
  /// it can be dialled; on this screen, of all screens, reading a phone
  /// number off the glass and typing it again is the wrong ending.
  Iterable<_CardLine> _people(String label, String? stored) sync* {
    final people = parseCardPeople(stored);
    for (var index = 0; index < people.length; index++) {
      final person = people[index];
      yield (
        label: index == 0 ? label : '',
        value: person.line,
        phone: person.phone.trim().isEmpty ? null : person.phone.trim(),
      );
    }
  }
}

/// Whether nothing but the name was ever written on [member]'s card.
bool emergencyCardIsNameOnly(HouseholdMember member) => [
  member.chipNumber,
  member.bloodType,
  member.allergies,
  member.medication,
  member.conditions,
  member.insurance,
  member.doctor,
  member.emergencyContact,
  member.careNeeds,
  member.notes,
].every((field) => field == null);

/// One row of a card: what it is called, what it says, and the number in
/// it if there is one.
typedef _CardLine = ({String label, String value, String? phone});

/// A row whose number can be dialled.
///
/// The whole line stays selectable text rather than becoming a link:
/// "Anna Weber (Partnerin) · 0170 987" is a sentence, and only the last
/// part of it is a telephone number.
class _CallableValue extends StatelessWidget {
  const _CallableValue({required this.value, required this.phone});

  final String value;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        IconButton(
          visualDensity: VisualDensity.compact,
          iconSize: 20,
          icon: const Icon(Icons.call_outlined),
          tooltip: phone,
          // Where there is no dialler the number comes up large, to be
          // dialled on a phone (#135) -- the same as every call button.
          onPressed: () => callNumber(context, phone),
        ),
      ],
    );
  }
}
