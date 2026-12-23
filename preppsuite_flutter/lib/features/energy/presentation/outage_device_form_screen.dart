import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../application/outage_devices.dart';

/// One of the household's own battery devices, new or changed (#488).
///
/// Nothing is filled in and nothing suggested, the runtime least of all:
/// it is in the manual, and a figure of the app's would be a statement
/// about a device it has never seen.
class OutageDeviceFormScreen extends StatefulWidget {
  const OutageDeviceFormScreen({super.key, this.existing});

  final OutageDevice? existing;

  @override
  State<OutageDeviceFormScreen> createState() => _OutageDeviceFormScreenState();
}

class _OutageDeviceFormScreenState extends State<OutageDeviceFormScreen> {
  static const _store = OutageDeviceStore();

  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.existing?.label);
  late final _hours = TextEditingController(
    text: _figure(widget.existing?.runtime.inHours),
  );
  late final _minutes = TextEditingController(
    text: _figure(
      widget.existing == null ? null : widget.existing!.runtime.inMinutes % 60,
    ),
  );
  late final _spares = TextEditingController(
    text: _figure(widget.existing?.spares),
  );
  late final _then = TextEditingController(text: widget.existing?.nextStep);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late var _lead = widget.existing?.lead ?? OutageDevice.defaultLead;

  static String _figure(int? number) =>
      number == null || number == 0 ? '' : '$number';

  static int _number(TextEditingController field) =>
      int.tryParse(field.text.trim()) ?? 0;

  @override
  void dispose() {
    for (final field in [_label, _hours, _minutes, _spares, _then, _phone]) {
      field.dispose();
    }
    super.dispose();
  }

  Duration get _runtime =>
      Duration(hours: _number(_hours), minutes: _number(_minutes));

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await _store.put(
      OutageDevice(
        id:
            widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toRadixString(36),
        label: _label.text.trim(),
        runtime: _runtime,
        spares: _number(_spares).clamp(0, OutageDevice.mostSpares),
        nextStep: _then.text.trim(),
        phone: _phone.text.trim(),
        lead: _lead,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete(OutageDevice device) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await _store.remove(device.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.outageDeviceRemoved),
          action: SnackBarAction(
            label: l10n.undoAction,
            onPressed: () => _store.put(device),
          ),
        ),
      );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final digits = [FilteringTextInputFormatter.digitsOnly];

    Widget number(TextEditingController field, String label, int longest) =>
        TextFormField(
          controller: field,
          keyboardType: TextInputType.number,
          inputFormatters: [
            ...digits,
            LengthLimitingTextInputFormatter(longest),
          ],
          decoration: InputDecoration(labelText: label),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? l10n.outageDeviceAdd
              : l10n.outageDeviceEdit,
        ),
        actions: [
          if (widget.existing case final device?)
            IconButton(
              tooltip: l10n.deleteButton,
              onPressed: () => _delete(device),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.outageDevicesLimits),
            const SizedBox(height: 16),
            TextFormField(
              controller: _label,
              autofocus: widget.existing == null,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: l10n.outageDeviceName,
                hintText: l10n.outageDeviceNameHint,
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l10n.outageDeviceNameRequired
                  : null,
            ),
            const SizedBox(height: 8),
            Text(l10n.outageDeviceRuntime, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            FormField<void>(
              validator: (_) =>
                  _runtime < const Duration(minutes: 1) ||
                      _runtime > OutageDevice.longestRuntime
                  ? l10n.outageDeviceRuntimeInvalid
                  : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: number(_hours, l10n.outageDeviceHours, 3),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: number(_minutes, l10n.outageDeviceMinutes, 4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    field.errorText ?? l10n.outageDeviceRuntimeHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: field.hasError ? theme.colorScheme.error : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            number(_spares, l10n.outageDeviceSpares, 2),
            const SizedBox(height: 16),
            TextFormField(
              controller: _then,
              maxLength: 200,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.outageDeviceNextStep,
                hintText: l10n.outageDeviceNextStepHint,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 40,
              decoration: InputDecoration(labelText: l10n.outageDevicePhone),
            ),
            const SizedBox(height: 8),
            Text(l10n.outageDeviceLead, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final lead in OutageDevice.leads)
                  ChoiceChip(
                    label: Text(
                      lead == Duration.zero
                          ? l10n.outageDeviceLeadNone
                          : l10n.outageDeviceLeadBefore(lead.inMinutes),
                    ),
                    selected: _lead == lead,
                    onSelected: (_) => setState(() => _lead = lead),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.outageDeviceLeadHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Text(l10n.outageDevicesHere, style: theme.textTheme.bodySmall),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(l10n.saveButton)),
          ],
        ),
      ),
    );
  }
}
