import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:printing/printing.dart';

import '../../../core/adaptive_columns.dart';
import '../../../core/calendar_day.dart';
import '../../../core/content_swap.dart';
import '../../../core/error_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../local_db/database.dart';
import '../application/card_species.dart';
import '../application/emergency_plan_report.dart';
import '../application/household_member_controller.dart';
import '../application/household_plan_controller.dart';
import '../application/wallet_cards.dart';
import 'emergency_card_form_screen.dart';

/// Asks what goes onto the cards for a wallet and a child's jacket, and
/// prints them (#487).
///
/// The address and the dates of birth are asked for here and end here.
/// They live in the text fields of this screen, go into the PDF in memory
/// and are gone when the screen is: no draft, no setting, no log. The app
/// keeps the year of birth on purpose, and a print is no reason to start
/// keeping the day.
class WalletCardsScreen extends ConsumerStatefulWidget {
  const WalletCardsScreen({
    super.key,
    required this.householdId,
    this.printSheet = _systemPrint,
  });

  final String householdId;

  /// Hands the finished sheet to the system's print dialogue; replaced in
  /// tests.
  final Future<void> Function(Uint8List pdf, String title) printSheet;

  /// [title] is the name of the print job, which queues and printers show:
  /// no name of a person in it.
  static Future<void> _systemPrint(Uint8List pdf, String title) =>
      Printing.layoutPdf(
        onLayout: (_) async => pdf,
        name: title,
        format: PdfPageFormat.a4,
      );

  @override
  ConsumerState<WalletCardsScreen> createState() => _WalletCardsScreenState();
}

/// What is chosen for one person.
class _Choice {
  _Choice(this.kind);

  bool printed = true;
  WalletCardKind kind;
  final birthDate = TextEditingController();
}

class _WalletCardsScreenState extends ConsumerState<WalletCardsScreen> {
  final _address = TextEditingController();
  final _choices = <String, _Choice>{};
  var _withHealth = false;
  var _working = false;

  /// What did not fit, until something changes: shown above the button,
  /// and a second tap prints anyway.
  List<({String name, List<String> labels})>? _leftOff;

  @override
  void dispose() {
    _address.dispose();
    for (final choice in _choices.values) {
      choice.birthDate.dispose();
    }
    super.dispose();
  }

  _Choice _choiceOf(HouseholdMember member) => _choices.putIfAbsent(
    member.clientId,
    () => _Choice(defaultWalletCardKind(member, ref.read(calendarDayProvider))),
  );

  void _change(VoidCallback change) => setState(() {
    change();
    _leftOff = null;
  });

  WalletCardStrings _strings(AppLocalizations l10n) => WalletCardStrings(
    title: l10n.walletCardsTitle,
    notes: [l10n.walletSheetHow, l10n.walletCardsWearInside],
    scaleNote: l10n.walletSheetScale,
    notAll: l10n.walletSheetNotAll,
    name: l10n.emergencyCardName,
    call: l10n.lockScreenCardCall,
    outsideContact: l10n.householdPlanContactName,
    meetingNear: l10n.householdPlanMeetingNear,
    meetingFar: l10n.householdPlanMeetingFar,
    birthDate: l10n.walletCardsBirthDate,
    address: l10n.walletCardsAddress,
    emergencyCall: l10n.emergencyCall112,
    fields: EmergencyCardFieldStrings(
      birthYear: l10n.emergencyCardBirthYear,
      bloodType: l10n.emergencyCardBloodType,
      allergies: l10n.emergencyCardAllergies,
      medication: l10n.emergencyCardMedication,
      conditions: l10n.emergencyCardConditions,
      insurance: l10n.emergencyCardInsurance,
      doctor: l10n.emergencyCardDoctor,
      doctors: l10n.emergencyCardDoctors,
      contact: l10n.emergencyCardContact,
      contacts: l10n.emergencyCardContacts,
      careNeeds: l10n.emergencyCardCareTitle,
      kind: l10n.cardSpeciesLabel,
      speciesName: (species) => localizeCardSpecies(l10n, species),
      chipNumber: l10n.cardChipNumber,
      vet: l10n.cardVet,
      vets: l10n.cardVets,
      shelters: l10n.cardShelters,
      notes: l10n.emergencyCardNotes,
    ),
  );

  Future<void> _print(
    AppLocalizations l10n,
    List<HouseholdMember> people,
    HouseholdPlan? plan,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = _leftOff != null;
    setState(() => _working = true);
    try {
      final sheet = await buildWalletCards(
        plan: plan,
        strings: _strings(l10n),
        cards: [
          for (final member in people)
            if (_choiceOf(member) case final choice when choice.printed)
              WalletCard(
                member: member,
                kind: choice.kind,
                birthDate: choice.birthDate.text,
                address: _address.text,
                withHealth: _withHealth,
              ),
        ],
      );
      if (sheet.leftOff.isNotEmpty && !confirmed) {
        if (mounted) setState(() => _leftOff = sheet.leftOff);
        return;
      }
      await widget.printSheet(sheet.pdf, l10n.walletCardsTitle);
    } on Object {
      // Without the error itself: nothing typed here may end up in a
      // message or in the error log.
      messenger.showSnackBar(SnackBar(content: Text(l10n.walletCardsFailed)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final members = ref.watch(householdMembersProvider(widget.householdId));
    final plan = ref.watch(householdPlanProvider(widget.householdId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.walletCardsTitle)),
      body: ContentSwap(
        // Both, because a card printed while the plan is still loading
        // would lack the meeting points without saying so.
        child: switch ((members, plan)) {
          (AsyncError(:final error), _) ||
          (_, AsyncError(:final error)) => Center(
            child: Text(describeError(l10n, error)),
          ),
          (AsyncData(value: final members), AsyncData(value: final plan)) =>
            _form(l10n, [
              // An animal carries no wallet; its card is on the A4 plan.
              for (final member in members)
                if (!member.isAnimal) member,
            ], plan),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _form(
    AppLocalizations l10n,
    List<HouseholdMember> people,
    HouseholdPlan? plan,
  ) {
    final theme = Theme.of(context);
    if (people.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          // Also opened from the search, where nobody has been told yet
          // what these cards are made from.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.walletCardsEmpty,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EmergencyCardFormScreen(
                      householdId: widget.householdId,
                      sortOrder: 0,
                    ),
                  ),
                ),
                icon: const Icon(Icons.person_add_outlined),
                label: Text(l10n.emergencyCardAdd),
              ),
            ],
          ),
        ),
      );
    }
    final any = people.any((member) => _choiceOf(member).printed);

    return AdaptiveColumns(
      padding: const EdgeInsets.all(16),
      columnWidth: 480,
      spacing: 12,
      blocks: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.walletCardsIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            _Note(
              icon: Icons.visibility_off_outlined,
              text: l10n.walletCardsWearInside,
            ),
            const SizedBox(height: 16),
            _PrivateField(
              controller: _address,
              label: l10n.walletCardsAddress,
              maxLines: 2,
              onChanged: () => _change(() {}),
            ),
            const SizedBox(height: 8),
            _Note(icon: Icons.lock_outline, text: l10n.walletCardsNotSaved),
          ],
        ),
        for (final member in people) _person(l10n, member),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _withHealth,
              title: Text(l10n.walletCardsHealth),
              subtitle: Text(l10n.walletCardsHealthNote),
              onChanged: (value) => _change(() => _withHealth = value),
            ),
            for (final left in _leftOff ?? const [])
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.walletCardsLeftOff(left.name, left.labels.join(', ')),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _working || !any
                  ? null
                  : () => _print(l10n, people, plan),
              icon: const Icon(Icons.print_outlined),
              label: Text(
                _leftOff == null
                    ? l10n.walletCardsPrint
                    : l10n.walletCardsPrintAnyway,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _person(AppLocalizations l10n, HouseholdMember member) {
    final theme = Theme.of(context);
    final choice = _choiceOf(member);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            value: choice.printed,
            title: Text(member.name),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (value) =>
                _change(() => choice.printed = value ?? false),
          ),
          if (choice.printed)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<WalletCardKind>(
                    segments: [
                      ButtonSegment(
                        value: WalletCardKind.child,
                        label: Text(l10n.walletCardsChild),
                      ),
                      ButtonSegment(
                        value: WalletCardKind.adult,
                        label: Text(l10n.walletCardsAdult),
                      ),
                    ],
                    selected: {choice.kind},
                    onSelectionChanged: (kinds) =>
                        _change(() => choice.kind = kinds.single),
                  ),
                  const SizedBox(height: 12),
                  _PrivateField(
                    controller: choice.birthDate,
                    label: l10n.walletCardsBirthDate,
                    keyboardType: TextInputType.datetime,
                    onChanged: () => _change(() {}),
                  ),
                  if (!walletCardHasNumber(member)) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.walletCardsNoNumber,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EmergencyCardFormScreen(
                            householdId: widget.householdId,
                            existing: member,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.emergencyCardEdit),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A field for what is printed and not kept. The keyboard is told not to
/// learn from it either.
class _PrivateField extends StatelessWidget {
  const _PrivateField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 1,
    maxLines: maxLines,
    keyboardType: keyboardType,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    autofillHints: null,
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => onChanged(),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(child: Text(text)),
    ],
  );
}
