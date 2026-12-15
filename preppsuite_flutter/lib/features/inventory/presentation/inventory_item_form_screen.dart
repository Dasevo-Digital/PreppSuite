import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'item_expiry_lead_days_dialog.dart';
import 'unit_info_dialog.dart';

import '../../../core/feel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../model/categories.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/error_text.dart';
import '../../../core/number_input.dart';
import '../../../local_db/database.dart';
import '../application/inventory_category_l10n.dart';
import '../application/expiry_reminder_provider.dart';
import '../application/supply_group_l10n.dart';
import '../application/supply_groups.dart';
import '../application/inventory_controller.dart';
import '../../household/application/card_species.dart';
import '../../household/application/household_member_controller.dart';
import '../application/inventory_photo_service.dart';
import '../application/open_food_facts_service.dart';
import '../application/item_package.dart';
import '../application/package_nutrition.dart';
import 'barcode_scanner_screen.dart';
import 'photo_editor_screen.dart';
import '../application/food_amount.dart';
import '../application/charge_reminder_provider.dart';
import '../application/device_charge.dart';
import '../application/stock_today.dart';
import 'stored_photo_image.dart';

/// A form filled in from somewhere other than an existing row — the
/// stockpiling table hands one over when a food is added from it.
class InventoryItemDraft {
  const InventoryItemDraft({
    required this.name,
    required this.quantity,
    required this.unit,
    this.category = InventoryItemCategory.food,
    this.nutrition = const PackageNutrition(),
    this.notes,
  });

  final String name;
  final double quantity;
  final String unit;
  final InventoryItemCategory category;
  final PackageNutrition nutrition;
  final String? notes;
}

class InventoryItemFormScreen extends ConsumerStatefulWidget {
  const InventoryItemFormScreen({
    super.key,
    required this.householdId,
    this.existing,
    this.draft,
  });

  final String householdId;
  final InventoryItem? existing;

  /// Ignored when [existing] is set — editing a row always wins over a
  /// suggestion.
  final InventoryItemDraft? draft;

  @override
  ConsumerState<InventoryItemFormScreen> createState() =>
      _InventoryItemFormScreenState();
}

class _InventoryItemFormScreenState
    extends ConsumerState<InventoryItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _packageNameController;
  late final TextEditingController _packageSizeController;
  late final TextEditingController _storageLocationController;
  late final TextEditingController _minQuantityController;
  late final TextEditingController _dailyDoseController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbohydrateController;
  late final TextEditingController _fatController;
  late final TextEditingController _fiberController;
  late final TextEditingController _notesController;
  late InventoryItemCategory _category;
  DateTime? _expirationDate;

  /// Null means this item follows the household setting; see
  /// `InventoryItems.expiryLeadDays`.
  String? _expiryLeadDays;

  /// Which BLE supply group this row counts towards, or null.
  SupplyGroup? _foodGroup;

  /// Whose medicine this is, as a household member's `clientId` (#150).
  String? _memberId;

  /// Days before the end to remind of a new prescription, or null for a
  /// reserve that nobody takes from (#150).
  int? _refillLeadDays;

  /// Every how many days this device's battery is checked, or null for
  /// none; and when it last was (#179).
  int? _chargeEveryDays;
  DateTime? _chargeCheckedAt;
  String? _barcode;
  String? _offProductId;

  /// Up to [maxItemPhotos], the first being the one the list shows (#211).
  List<String> _photoPaths = const [];
  bool _isSubmitting = false;
  bool _isScanning = false;
  bool _allowPop = false;
  bool _discardDialogOpen = false;
  late String _initialSignature;
  final _sessionPhotos = <String>{};
  List<TextEditingController> get _controllers => [
    _nameController,
    _quantityController,
    _unitController,
    _packageNameController,
    _packageSizeController,
    _storageLocationController,
    _minQuantityController,
    _dailyDoseController,
    _caloriesController,
    _proteinController,
    _carbohydrateController,
    _fatController,
    _fiberController,
    _notesController,
  ];
  String get _signature => jsonEncode([
    for (final controller in _controllers) controller.text,
    _category.name,
    _expirationDate?.toIso8601String(),
    _expiryLeadDays,
    _foodGroup?.name,
    _memberId,
    _refillLeadDays,
    _chargeEveryDays,
    _chargeCheckedAt?.toIso8601String(),
    _barcode,
    _offProductId,
    _photoPaths,
  ]);
  bool get _hasChanges => _signature != _initialSignature;

  bool get _petFood => _category == InventoryItemCategory.petFood;

  /// What is taken from every day, and so has a daily amount and someone
  /// it is for: a medicine, and an animal's food (#151).
  bool get _takenDaily =>
      _petFood || _category == InventoryItemCategory.medical;

  /// What may have a battery to look after: anything that is not eaten
  /// or drunk (#179).
  bool get _mayHaveBattery => !const {
    InventoryItemCategory.food,
    InventoryItemCategory.water,
    InventoryItemCategory.petFood,
  }.contains(_category);
  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _requestLeave() async {
    if (_isSubmitting || _discardDialogOpen) return;
    final l10n = AppLocalizations.of(context)!;
    _discardDialogOpen = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.unsavedChangesTitle),
        content: Text(l10n.unsavedChangesMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discardChanges),
          ),
        ],
      ),
    );
    _discardDialogOpen = false;
    if (discard == true && mounted) await _finish();
  }

  /// Camera capture needs a platform delegate `image_picker` doesn't wire
  /// up on desktop (see `InventoryPhotoService.pickFromCamera`) — offer it
  /// only where it actually works out of the box.
  bool get _cameraAvailable =>
      !kIsWeb && !Platform.isMacOS && !Platform.isWindows && !Platform.isLinux;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final draft = existing == null ? widget.draft : null;
    final nutrition = existing != null
        ? PackageNutrition.ofItem(existing)
        : draft?.nutrition ?? const PackageNutrition();

    _nameController = TextEditingController(
      text: existing?.name ?? draft?.name ?? '',
    );
    _quantityController = TextEditingController(
      text: switch ((existing, draft)) {
        // What is there today. For a pack in daily use that is less than
        // its last count, and saving it is a count as of today (#268).
        (final InventoryItem item, _) => _formatNumber(stockToday(item)),
        (_, final InventoryItemDraft d) => _formatNumber(d.quantity),
        _ => '',
      },
    );
    _unitController = TextEditingController(
      text: existing?.unit ?? draft?.unit ?? '',
    );
    _storageLocationController = TextEditingController(
      text: existing?.storageLocation ?? '',
    );
    _packageNameController = TextEditingController(
      text: existing?.packageName ?? '',
    );
    _packageSizeController = TextEditingController(
      text: existing?.packageSize != null
          ? _formatNumber(existing!.packageSize!)
          : '',
    );
    _minQuantityController = TextEditingController(
      text: existing?.minQuantity != null
          ? _formatNumber(existing!.minQuantity!)
          : '',
    );
    _dailyDoseController = TextEditingController(
      text: existing?.dailyDose != null
          ? _formatNumber(existing!.dailyDose!)
          : '',
    );
    _caloriesController = TextEditingController(
      text: nutrition.kcal != null ? _formatNumber(nutrition.kcal!) : '',
    );
    _proteinController = _gramsController(nutrition.proteinGrams);
    _carbohydrateController = _gramsController(nutrition.carbohydrateGrams);
    _fatController = _gramsController(nutrition.fatGrams);
    _fiberController = _gramsController(nutrition.fiberGrams);
    _notesController = TextEditingController(
      text: existing?.notes ?? draft?.notes ?? '',
    );
    _category = existing != null
        ? InventoryItemCategoryX.fromName(existing.category)
        : draft?.category ?? InventoryItemCategory.food;
    _expirationDate = existing?.expirationDate;
    _expiryLeadDays = existing?.expiryLeadDays;
    _foodGroup = supplyGroupFromName(existing?.foodGroup);
    _memberId = existing?.memberId;
    _refillLeadDays = existing?.refillLeadDays;
    _chargeEveryDays = existing?.chargeEveryDays;
    _chargeCheckedAt = existing?.chargeCheckedAt?.toLocal();
    _barcode = existing?.barcode;
    _offProductId = existing?.offProductId;
    _photoPaths = [...?existing?.photoPaths];
  }

  /// The language the numbers are written in; see [didChangeDependencies].
  String _localeName = 'en';
  var _localised = false;

  /// The figures with the decimal comma where the language writes one
  /// (#279). Here rather than in [initState], which may not ask for the
  /// language, and before the form listens, so that writing them is not
  /// an edit to warn about.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_localised) return;
    _localised = true;
    _localeName = AppLocalizations.of(context)!.localeName;
    for (final field in [
      _quantityController,
      _packageSizeController,
      _minQuantityController,
      _dailyDoseController,
      _caloriesController,
      _proteinController,
      _carbohydrateController,
      _fatController,
      _fiberController,
    ]) {
      field.text = localiseDecimal(field.text, _localeName);
    }
    _initialSignature = _signature;
    for (final controller in _controllers) {
      controller.addListener(_onFieldChanged);
    }
  }

  /// Grams are shown to one decimal: Open Food Facts reports them to two
  /// or three, and "12,7 g" is as precise as a shelf ever needs.
  TextEditingController _gramsController(double? grams) =>
      TextEditingController(
        text: grams == null ? '' : _formatNumber(_roundGrams(grams)),
      );

  static double _roundGrams(double grams) => (grams * 10).round() / 10;

  @override
  void dispose() {
    for (final path in _sessionPhotos) {
      unawaited(const InventoryPhotoService().delete(path));
    }
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _packageNameController.dispose();
    _packageSizeController.dispose();
    _storageLocationController.dispose();
    _minQuantityController.dispose();
    _dailyDoseController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbohydrateController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();

  Future<void> _pickExpirationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expirationDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expirationDate = picked);
  }

  Future<void> _pickChargeCheckedAt() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _chargeCheckedAt ?? today,
      firstDate: DateTime(2000),
      // A check is something that happened. Tomorrow's would put the next
      // one off by a day nobody has earned.
      lastDate: today,
    );
    if (picked != null) setState(() => _chargeCheckedAt = picked);
  }

  Future<void> _scanBarcode() async {
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (barcode == null || !mounted) return;

    setState(() {
      _barcode = barcode;
      _isScanning = true;
    });

    final product = await const OpenFoodFactsService().lookup(barcode);
    if (!mounted) return;

    setState(() {
      _isScanning = false;
      if (product != null) {
        _nameController.text = product.name;
        _offProductId = product.barcode;
        _fillNutrition(product.nutrition);
      }
    });

    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (product == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.productNotFound)));
    } else if (product.nutritionLeftOut) {
      // A figure 100 g cannot hold was not filled in (#402). Said, so
      // that the empty field is read off the packet rather than taken
      // for a label that did not say.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.productNutritionLeftOut)));
    }
  }

  /// The photos the item had when the form opened. They stay on disk
  /// until a save leaves them out.
  List<String> get _savedPhotos => widget.existing?.photoPaths ?? const [];

  /// Puts [newPath] at [index], or after the last photo when [index] is
  /// the number of photos there are.
  Future<void> _putPhoto(int index, String? newPath) async {
    if (newPath == null) return;
    if (!mounted) {
      await const InventoryPhotoService().delete(newPath);
      return;
    }
    final oldPath = index < _photoPaths.length ? _photoPaths[index] : null;
    if (!_savedPhotos.contains(newPath)) _sessionPhotos.add(newPath);
    setState(() {
      _photoPaths = [
        for (final (place, path) in _photoPaths.indexed)
          place == index ? newPath : path,
        if (index == _photoPaths.length) newPath,
      ];
    });
    // Persisted photos remain available if the user discards this form.
    if (oldPath != null &&
        oldPath != newPath &&
        _sessionPhotos.remove(oldPath)) {
      await const InventoryPhotoService().delete(oldPath);
    }
  }

  /// Picks a photo and offers to trim it before it is kept: in place of
  /// the one at [replacing], or after the others.
  ///
  /// The editor runs on the copy that was just saved, and backing out of
  /// it keeps that copy — the picture is already the one the user chose,
  /// and throwing it away because they decided not to crop would be a
  /// surprise.
  Future<void> _addPhoto(
    Future<String?> Function() pick, {
    int? replacing,
  }) async {
    final picked = await pick();
    if (picked == null) return;
    final index = replacing ?? _photoPaths.length;
    if (index >= maxItemPhotos) {
      await const InventoryPhotoService().delete(picked);
      return;
    }
    await _putPhoto(index, picked);
    if (mounted) await _editPhoto(index);
  }

  Future<void> _editPhoto(int index) async {
    if (index >= _photoPaths.length) return;
    final path = _photoPaths[index];

    final edited = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => PhotoEditorScreen(
          file: File(InventoryPhotoService.resolvePhotoPath(path)),
        ),
      ),
    );
    if (edited == null || !mounted) return;

    final saved = await const InventoryPhotoService().saveBytes(edited);
    // Found again by its path: a photo that is no longer in the form
    // while the editor was open is not one to put the result in place of.
    final now = _photoPaths.indexOf(path);
    if (now < 0) {
      await const InventoryPhotoService().delete(saved);
      return;
    }
    await _putPhoto(now, saved);
  }

  Future<void> _removePhoto(int index) async {
    if (index >= _photoPaths.length) return;
    final oldPath = _photoPaths[index];
    setState(() => _photoPaths = [..._photoPaths]..removeAt(index));
    if (_sessionPhotos.remove(oldPath)) {
      await const InventoryPhotoService().delete(oldPath);
    }
  }

  /// Moves the photo at [index] to the front, where the list shows it.
  void _showFirst(int index) {
    if (index <= 0 || index >= _photoPaths.length) return;
    setState(() {
      final moved = _photoPaths[index];
      _photoPaths = [moved, ..._photoPaths.where((path) => path != moved)];
    });
  }

  /// The choices for one photo, or for a new one when [index] is null.
  Future<void> _showPhotoOptions({int? index}) async {
    final l10n = AppLocalizations.of(context)!;
    const service = InventoryPhotoService();

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_cameraAvailable)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.takePhotoButton),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _addPhoto(service.pickFromCamera, replacing: index);
                },
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.chooseFromGalleryButton),
              onTap: () async {
                Navigator.of(context).pop();
                await _addPhoto(service.pickFromGallery, replacing: index);
              },
            ),
            if (index != null) ...[
              ListTile(
                leading: const Icon(Icons.crop),
                title: Text(l10n.editPhotoButton),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _editPhoto(index);
                },
              ),
              if (index > 0)
                ListTile(
                  leading: const Icon(Icons.first_page),
                  title: Text(l10n.photoMakeFirstButton),
                  onTap: () {
                    Navigator.of(context).pop();
                    _showFirst(index);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.removePhotoButton),
                onTap: () {
                  Navigator.of(context).pop();
                  // Says itself when it fails.
                  unawaited(_removePhoto(index));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Writes what the label says into the nutrition fields.
  ///
  /// Only ever fills an empty one: a value already typed in is the user's
  /// own correction and outranks the label.
  void _fillNutrition(PackageNutrition nutrition) {
    void fill(TextEditingController controller, String? value) {
      if (value != null && controller.text.trim().isEmpty) {
        controller.text = value;
      }
    }

    // Nothing is converted here any more. The column holds what the
    // label says — per 100 g, or per 100 ml on a drink — and the scan
    // hands over exactly that. The screen used to redo the conversion
    // because the basis depended on the unit the household counted in;
    // it does not any more, and both bugs that came out of that
    // conversion went with it.
    fill(_caloriesController, _grams(nutrition.kcal));
    fill(_proteinController, _grams(nutrition.proteinGrams));
    fill(_carbohydrateController, _grams(nutrition.carbohydrateGrams));
    fill(_fatController, _grams(nutrition.fatGrams));
    fill(_fiberController, _grams(nutrition.fiberGrams));
  }

  /// Whether this row's unit has to name a measure.
  ///
  /// Food, because nutrition is printed per 100 g and a tin has no weight
  /// until somebody reads it. Water, because the reach calculation has
  /// always needed litres and quietly skipped anything else — this only
  /// says so at the moment it can still be fixed.
  /// Says why the field is fussy, and fills it in if the answer was a
  /// tap on one of the units rather than a read of the sentence.
  /// The lead times for this one item.
  ///
  /// Only reachable where the item has an expiration date, because a lead
  /// time without one counts down from nothing.
  Future<void> _pickLeadDays() async {
    final choice = await showItemLeadDays(
      context,
      current: _expiryLeadDays,
      householdLeadDays: ref.read(expiryLeadDaysProvider),
    );
    if (choice == null || !mounted) return;
    setState(() => _expiryLeadDays = choice.value);
  }

  Future<void> _explainUnit() async {
    final chosen = await showUnitInfo(context);
    if (chosen == null || !mounted) return;
    setState(() {
      _unitController.text = chosen;
    });
    // The field was refused a moment ago; saying so again about the
    // answer it was just handed would be absurd.
    _formKey.currentState?.validate();
  }

  bool get _needsMeasure =>
      _category == InventoryItemCategory.food ||
      _category == InventoryItemCategory.water;

  /// The basis the nutrition fields are read against, following the
  /// unit the household typed: per 100 ml for a volume, per 100 g
  /// otherwise.
  FoodBase get _per100Base =>
      oneOf(_unitController.text)?.base ?? FoodBase.mass;

  /// The basis the nutrition fields are labelled with: "100 g" or
  /// "100 ml".
  String get _per100Unit => switch (_per100Base) {
    FoodBase.volume => '100 ml',
    FoodBase.mass => '100 g',
  };

  /// The four nutrient fields as they stand; one that is empty or not a
  /// number counts for nothing.
  List<double?> _nutrientGrams() => [
    for (final controller in [
      _proteinController,
      _carbohydrateController,
      _fatController,
      _fiberController,
    ])
      _decimal(controller.text),
  ];

  /// The stock reduced to grams or millilitres, or null where it cannot
  /// be.
  FoodAmount? _stock() {
    final quantity = _decimal(_quantityController.text);
    if (quantity == null || quantity <= 0) return null;
    return measure(quantity, _unitController.text);
  }

  /// What the stock comes to in kilocalories, or null while anything is
  /// missing.
  int? _caloriesTotal() {
    final per100 = _decimal(_caloriesController.text);
    final stock = _stock();
    if (per100 == null || stock == null) return null;
    return stock.per100(per100).round();
  }

  /// A number as this form's other fields read one: comma or point, both
  /// meaning the same thing.
  ///
  /// The calorie field used to read its own with `int.tryParse` and no
  /// comma handling, which is two refusals in one. A household counting
  /// in grams has to write 2.13, and neither "2,13" nor "2.13" was
  /// accepted — so the field asked for a figure it would not take.
  ///
  /// Every figure the form reads goes through here, the saved ones as
  /// well as the validated ones: "1.500" in German is refused, not read
  /// as 1.5 (#323), and the nutrition read with `double.parse` beside it
  /// would have saved a figure the validator had not checked.
  double? _decimal(String text) =>
      readNonNegativeNumber(text, localeName: _localeName);

  /// What is wrong with [text] as a number, or null; the thousands
  /// point gets a hint of its own, since the figure is a number, just not
  /// an unambiguous one (#323).
  String? _numberProblem(String text, AppLocalizations l10n) {
    if (hasThousandsPoint(text, _localeName)) return l10n.numberThousandsPoint;
    return _decimal(text) == null ? l10n.invalidNumber : null;
  }

  /// A package is a name and a size, or nothing. Either half alone is
  /// refused: a jar of unknown size cannot convert anything, and a size
  /// with no name cannot be shown.
  String? _packageError(AppLocalizations l10n) {
    final hasName = _packageNameController.text.trim().isNotEmpty;
    final hasSize = _packageSizeController.text.trim().isNotEmpty;
    return hasName != hasSize ? l10n.packageIncomplete : null;
  }

  String? _packageSizeError(AppLocalizations l10n) {
    final text = _packageSizeController.text.trim();
    if (text.isEmpty) return null;
    if (hasThousandsPoint(text, _localeName)) return l10n.numberThousandsPoint;
    final size = _decimal(text);
    return size == null || !size.isFinite || size <= 0
        ? l10n.packageSizeInvalid
        : null;
  }

  String? _grams(double? value) => value == null
      ? null
      : localiseDecimal(_formatNumber(_roundGrams(value)), _localeName);

  /// Reads the nutrition fields back. An empty field means "not known"
  /// and is stored as null rather than zero — the supply calculator adds
  /// these up, and a guessed zero would be indistinguishable from a real
  /// one.
  PackageNutrition _readNutrition() {
    double? asDouble(TextEditingController c) {
      final text = c.text.trim();
      return text.isEmpty ? null : _decimal(text);
    }

    return PackageNutrition(
      kcal: asDouble(_caloriesController),
      proteinGrams: asDouble(_proteinController),
      carbohydrateGrams: asDouble(_carbohydrateController),
      fatGrams: asDouble(_fatController),
      fiberGrams: asDouble(_fiberController),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final controller = ref.read(
        inventoryControllerProvider(widget.householdId),
      );
      final quantity = _decimal(_quantityController.text)!;
      final minQuantityText = _minQuantityController.text.trim();
      final minQuantity = minQuantityText.isEmpty
          ? null
          : _decimal(minQuantityText)!;
      final nutrition = _readNutrition();
      // Only for a medicine or an animal's food (#151). A dose left behind
      // on an item whose category was changed afterwards would put a tin
      // of beans into the medication reach with a straight face.
      final medical = _category == InventoryItemCategory.medical;
      final takenDaily = _takenDaily;
      final doseText = _dailyDoseController.text.trim();
      final dailyDose = takenDaily && doseText.isNotEmpty
          ? _decimal(doseText)!
          : null;
      // Whose it is goes with the same two. The reminder is a medicine's
      // alone, and only one with a dose: without one there is no end to
      // count towards.
      final memberId = takenDaily ? _memberId : null;
      final refillLeadDays = medical && dailyDose != null
          ? _refillLeadDays
          : null;
      // Only where there can be a battery. A check left behind on a row
      // whose category became food would remind somebody to charge rice.
      final chargeEveryDays = _mayHaveBattery ? _chargeEveryDays : null;
      final chargeCheckedAt = chargeEveryDays == null ? null : _chargeCheckedAt;
      final notes = _notesController.text.trim();
      final package = ItemPackage.from(
        _packageNameController.text,
        _decimal(_packageSizeController.text),
      );

      if (_isEditing) {
        await controller.updateItem(
          widget.existing!,
          name: _nameController.text.trim(),
          category: _category,
          quantity: quantity,
          unit: _unitController.text.trim(),
          storageLocation: _storageLocationController.text.trim(),
          expirationDate: _expirationDate,
          minQuantity: minQuantity,
          dailyDose: dailyDose,
          expiryLeadDays: _expiryLeadDays,
          foodGroup: _needsMeasure ? _foodGroup?.name : null,
          package: package,
          notes: notes.isEmpty ? null : notes,
          barcode: _barcode,
          offProductId: _offProductId,
          photoPaths: _photoPaths,
          nutrition: nutrition,
          memberId: memberId,
          refillLeadDays: refillLeadDays,
          chargeEveryDays: chargeEveryDays,
          chargeCheckedAt: chargeCheckedAt,
        );
      } else {
        await controller.addItem(
          name: _nameController.text.trim(),
          category: _category,
          quantity: quantity,
          unit: _unitController.text.trim(),
          storageLocation: _storageLocationController.text.trim(),
          expirationDate: _expirationDate,
          minQuantity: minQuantity,
          dailyDose: dailyDose,
          expiryLeadDays: _expiryLeadDays,
          foodGroup: _needsMeasure ? _foodGroup?.name : null,
          package: package,
          notes: notes.isEmpty ? null : notes,
          barcode: _barcode,
          offProductId: _offProductId,
          photoPaths: _photoPaths,
          nutrition: nutrition,
          memberId: memberId,
          refillLeadDays: refillLeadDays,
          chargeEveryDays: chargeEveryDays,
          chargeCheckedAt: chargeCheckedAt,
        );
      }

      _sessionPhotos.removeAll(_photoPaths);
      for (final original in _savedPhotos) {
        if (!_photoPaths.contains(original)) {
          await const InventoryPhotoService().delete(original);
        }
      }
      await _finish();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(describeError(AppLocalizations.of(context)!, error)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _delete() async {
    if (_isSubmitting) return;
    final controller = ref.read(
      inventoryControllerProvider(widget.householdId),
    );
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSubmitting = true);
    try {
      await controller.deleteItem(widget.existing!);
      await _finish();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.inventoryItemDeleted),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l10n.undoAction,
            onPressed: () async {
              try {
                await controller.restoreItem(widget.existing!.clientId);
              } catch (error) {
                messenger.showSnackBar(
                  SnackBar(content: Text(describeError(l10n, error))),
                );
              }
            },
          ),
        ),
      );
    } catch (error) {
      Feel.failed();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(describeError(l10n, error))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: _allowPop || (!_hasChanges && !_isSubmitting),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_requestLeave());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: () async {
              if (_isSubmitting) return;
              if (_hasChanges) {
                await _requestLeave();
              } else {
                await _finish();
              }
            },
          ),
          title: Text(_isEditing ? l10n.editItemTitle : l10n.addItemTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: l10n.scanBarcodeButton,
              onPressed: _isSubmitting ? null : _scanBarcode,
            ),
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.deleteButton,
                onPressed: _isSubmitting ? null : _delete,
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PhotoStrip(
                        photoPaths: _photoPaths,
                        onAdd: _isSubmitting ? null : _showPhotoOptions,
                        onOpen: _isSubmitting
                            ? null
                            : (index) => _showPhotoOptions(index: index),
                      ),
                      if (_photoPaths.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.itemPhotosHint,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (_barcode != null) ...[
                        Chip(
                          avatar: _isScanning
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.qr_code, size: 18),
                          label: Text(l10n.scannedBarcodeLabel(_barcode!)),
                          onDeleted: () => setState(() {
                            _barcode = null;
                            _offProductId = null;
                          }),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: l10n.itemNameLabel,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.fieldRequired
                            : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<InventoryItemCategory>(
                        isExpanded: true,
                        initialValue: _category,
                        decoration: InputDecoration(
                          labelText: l10n.categoryLabel,
                        ),
                        items: [
                          for (final category in InventoryItemCategory.values)
                            DropdownMenuItem(
                              value: category,
                              child: Text(localizeCategory(l10n, category)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _category = value);
                        },
                      ),
                      // Nur bei Lebensmitteln und Wasser, und direkt
                      // unter der Kategorie, weil es an ihr haengt: eine
                      // Taschenlampe gehoert in keine Vorratsgruppe und
                      // vermisst auch keine.
                      if (_needsMeasure) ...[
                        const SizedBox(height: 16),
                        DropdownButtonFormField<SupplyGroup?>(
                          isExpanded: true,
                          initialValue: _foodGroup,
                          decoration: InputDecoration(
                            labelText: l10n.supplyGroupLabel,
                            helperText: l10n.supplyGroupHelper,
                            helperMaxLines: 2,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(l10n.supplyGroupNone),
                            ),
                            for (final group in SupplyGroup.values)
                              DropdownMenuItem(
                                value: group,
                                child: Text(localizeSupplyGroup(l10n, group)),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _foodGroup = value),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _quantityController,
                              decoration: InputDecoration(
                                labelText: l10n.quantityLabel,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: _numberValidator(l10n, required: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _unitController,
                              decoration: InputDecoration(
                                labelText: l10n.unitLabel,
                                // No helper text under the field. It
                                // said the same as the dialog behind the
                                // (i), and three lines of it pushed the
                                // row out of line with everything else
                                // on the form. The rule is still
                                // reachable two ways: the icon, and the
                                // validator that refuses a unit which is
                                // not a measure.
                                //
                                // The icon is shown only where the rule
                                // applies. On a medicine there is
                                // nothing to explain, and a question
                                // mark beside a field that takes
                                // anything is a question nobody asked.
                                suffixIcon: _needsMeasure
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.info_outline,
                                          size: 20,
                                        ),
                                        tooltip: l10n.unitInfoAction,
                                        onPressed: _explainUnit,
                                      )
                                    : null,
                              ),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) return l10n.fieldRequired;
                                // Only food and water. A medicine is
                                // counted in tablets and its daily dose
                                // with it; a tool is counted in pieces.
                                // Neither has a label to apply.
                                if (!_needsMeasure) return null;
                                return isMeasurableUnit(trimmed)
                                    ? null
                                    : l10n.unitMeasureRequired;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Optional, and for every category: a jar of jam,
                      // a pack of twenty tablets, a box of matches. The
                      // stock stays in the unit above; this only lets
                      // the consume dialog count in packages (#90).
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _packageNameController,
                              decoration: InputDecoration(
                                labelText: l10n.packageNameLabel,
                                hintText: l10n.packageNameHint,
                              ),
                              validator: (_) => _packageError(l10n),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _packageSizeController,
                              decoration: InputDecoration(
                                labelText: l10n.packageSizeLabel,
                                suffixText: _unitController.text.trim(),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (_) => _packageSizeError(l10n),
                            ),
                          ),
                        ],
                      ),
                      if (_unitController.text.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                          child: Text(
                            l10n.packageHelp(_unitController.text.trim()),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _storageLocationController,
                        decoration: InputDecoration(
                          labelText: l10n.storageLocationLabel,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.fieldRequired
                            : null,
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.expirationDateLabel),
                        subtitle: Text(
                          _expirationDate == null
                              ? '—'
                              : MaterialLocalizations.of(
                                  context,
                                ).formatMediumDate(_expirationDate!),
                        ),
                        trailing: _expirationDate == null
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: l10n.clearDateButton,
                                onPressed: () =>
                                    setState(() => _expirationDate = null),
                              ),
                        onTap: _pickExpirationDate,
                      ),
                      // Only with a date. A lead time counts backwards
                      // from the expiration, so without one there is
                      // nothing for it to count from and the row would be
                      // a control that does nothing.
                      if (_expirationDate != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.notifications_outlined,
                          ),
                          title: Text(l10n.itemExpiryRemindersLabel),
                          subtitle: Text(
                            itemLeadDaysSummary(
                              l10n,
                              _expiryLeadDays,
                              ref.watch(expiryLeadDaysProvider),
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _pickLeadDays,
                        ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _minQuantityController,
                        decoration: InputDecoration(
                          labelText: l10n.minQuantityLabel,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: _numberValidator(l10n, required: false),
                      ),
                      if (_takenDaily) ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _dailyDoseController,
                          decoration: InputDecoration(
                            labelText: _petFood
                                ? l10n.dailyFoodLabel
                                : l10n.dailyDoseLabel,
                            helperText: _petFood
                                ? l10n.dailyFoodHelper
                                : l10n.dailyDoseHelper,
                            helperMaxLines: 3,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: _numberValidator(l10n, required: false),
                        ),
                        if (!_petFood &&
                            _dailyDoseController.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          DropdownButtonFormField<int?>(
                            isExpanded: true,
                            initialValue: _refillLeadDays,
                            decoration: InputDecoration(
                              labelText: l10n.refillLeadLabel,
                              helperText: l10n.refillLeadHelper,
                              helperMaxLines: 4,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(l10n.refillLeadNone),
                              ),
                              for (final days in refillLeadChoices)
                                DropdownMenuItem(
                                  value: days,
                                  child: Text(l10n.refillLeadDays(days)),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _refillLeadDays = value),
                          ),
                        ],
                        _MemberField(
                          householdId: widget.householdId,
                          memberId: _memberId,
                          animalsOnly: _petFood,
                          onChanged: (value) =>
                              setState(() => _memberId = value),
                        ),
                      ],
                      if (_mayHaveBattery) ...[
                        const SizedBox(height: 16),
                        _ChargeSection(
                          everyDays: _chargeEveryDays,
                          checkedAt: _chargeCheckedAt,
                          onEveryDays: (days) => setState(() {
                            _chargeEveryDays = days;
                            // Switched on while holding the device: it
                            // counts from today unless somebody says
                            // otherwise.
                            if (days != null) {
                              _chargeCheckedAt ??= DateTime.now();
                            }
                          }),
                          onPickCheckedAt: _pickChargeCheckedAt,
                        ),
                      ],
                      if (_category == InventoryItemCategory.food) ...[
                        const SizedBox(height: 24),
                        Text(
                          l10n.nutritionSectionTitle,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.nutritionSectionHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _caloriesController,
                          decoration: InputDecoration(
                            // Named after the basis, because the basis is
                            // the whole point: a figure whose basis is
                            // not on the label is how this was misread
                            // twice before.
                            labelText: l10n.caloriesPer100Label(_per100Unit),
                            errorMaxLines: 3,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            if (_numberProblem(trimmed, l10n)
                                case final problem?) {
                              return problem;
                            }
                            final kcal = _decimal(trimmed)!;
                            // Most often the whole package in the
                            // per-100 field (#402), which the supply
                            // calculator would multiply by the stock.
                            return plausibleKcalPer100(kcal)
                                ? null
                                : l10n.caloriesPer100Implausible(
                                    maxKcalPer100.round(),
                                    _per100Unit,
                                  );
                          },
                        ),
                        // The multiplication, spelled out. A number that
                        // means something else than the household thinks
                        // is invisible in a total and obvious here.
                        if (_caloriesTotal() case final total?) ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.caloriesTotalHint(total),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _GramsField(
                                controller: _proteinController,
                                label: l10n.nutritionPer100Label(
                                  l10n.proteinLabel,
                                  _per100Unit,
                                ),
                                validator: _gramsValidator(l10n),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _GramsField(
                                controller: _carbohydrateController,
                                label: l10n.nutritionPer100Label(
                                  l10n.carbohydrateLabel,
                                  _per100Unit,
                                ),
                                validator: _gramsValidator(l10n),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _GramsField(
                                controller: _fatController,
                                label: l10n.nutritionPer100Label(
                                  l10n.fatLabel,
                                  _per100Unit,
                                ),
                                validator: _gramsValidator(l10n),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _GramsField(
                                controller: _fiberController,
                                label: l10n.nutritionPer100Label(
                                  l10n.fiberLabel,
                                  _per100Unit,
                                ),
                                validator: _gramsValidator(l10n),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        decoration: InputDecoration(labelText: l10n.notesLabel),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.saveButton),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? Function(String?) _numberValidator(
    AppLocalizations l10n, {
    required bool required,
  }) {
    return (value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) {
        return required ? l10n.fieldRequired : null;
      }
      return _numberProblem(trimmed, l10n);
    };
  }

  /// Accepts a comma as the decimal mark, because a German keyboard puts
  /// one there and `double.parse` does not take it.
  ///
  /// Refuses what 100 g (or 100 ml) cannot hold, alone or with the other
  /// three (#402): the common Open Food Facts slip of the whole package's
  /// figure in the per-100 field.
  String? Function(String?) _gramsValidator(AppLocalizations l10n) {
    return (value) {
      // Read as typed: with the comma turned into a point first, "1,500"
      // would look like the thousands point it is not (#323).
      final trimmed = (value ?? '').trim();
      if (trimmed.isEmpty) return null;
      if (_numberProblem(trimmed, l10n) case final problem?) return problem;
      final parsed = _decimal(trimmed)!;
      final base = _per100Base;
      final limit = maxGramsPer100(base).round();
      if (!plausibleGramsPer100(parsed, base)) {
        return l10n.nutrientPer100Implausible(limit, _per100Unit);
      }
      if (!plausibleGramsSumPer100(_nutrientGrams(), base)) {
        return l10n.nutrientsSumPer100Implausible(limit, _per100Unit);
      }
      return null;
    };
  }
}

/// One of the four macronutrient fields, all of which are grams for the
/// whole item and all of which may be left blank.
/// The lead times offered for a prescription reminder (#150): the
/// household's choice of how long a new prescription takes it, not a
/// figure about the medicine.
const refillLeadChoices = [7, 14, 21, 28];

/// A device's battery check in the form (#179): on or off, how often, and
/// when it was last done -- with when the next is due spelled out, so the
/// arithmetic is checked by whoever typed the figures.
class _ChargeSection extends StatelessWidget {
  const _ChargeSection({
    required this.everyDays,
    required this.checkedAt,
    required this.onEveryDays,
    required this.onPickCheckedAt,
  });

  final int? everyDays;
  final DateTime? checkedAt;
  final ValueChanged<int?> onEveryDays;
  final VoidCallback onPickCheckedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final every = everyDays;
    final checked = checkedAt;
    final days = every == null
        ? null
        : ChargeCheck(lastChecked: checked, everyDays: every).daysUntilDue();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.battery_charging_full),
          title: Text(l10n.deviceChargeLabel),
          subtitle: Text(l10n.deviceChargeHint),
          value: every != null,
          onChanged: (on) => onEveryDays(on ? defaultDeviceChargeDays : null),
        ),
        if (every != null) ...[
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: every,
            decoration: InputDecoration(labelText: l10n.deviceChargeEvery),
            items: [
              for (final interval in {...deviceChargeIntervals, every})
                DropdownMenuItem(
                  value: interval,
                  child: Text(l10n.chargeReminderInterval(interval)),
                ),
            ],
            onChanged: (value) {
              if (value != null) onEveryDays(value);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.deviceChargeLastChecked),
            subtitle: Text(
              checked == null
                  ? l10n.overviewChargeNeverChecked
                  : MaterialLocalizations.of(context).formatMediumDate(checked),
            ),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: onPickCheckedAt,
          ),
          if (days != null)
            Text(
              switch (days) {
                0 => l10n.overviewChargeDueToday,
                final int left when left < 0 => l10n.overviewChargeOverdue(
                  -left,
                ),
                final int left => l10n.overviewChargeNext(left),
              },
              style: theme.textTheme.bodySmall?.copyWith(
                color: days <= 0 ? theme.colorScheme.error : null,
              ),
            ),
        ],
      ],
    );
  }
}

/// Whose medicine this is (#150), from the household's emergency cards.
///
/// Absent while the household has no cards: there is nobody to choose,
/// and an empty list with a heading would only ask a question it cannot
/// answer. A card deleted elsewhere leaves an id nobody here has, which
/// reads as the household's own -- what it then is.
class _MemberField extends ConsumerWidget {
  const _MemberField({
    required this.householdId,
    required this.memberId,
    required this.onChanged,
    this.animalsOnly = false,
  });

  final String householdId;
  final String? memberId;
  final ValueChanged<String?> onChanged;

  /// For an animal's food: a person is not a choice (#151).
  final bool animalsOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final members = [
      for (final member
          in ref.watch(householdMemberChoicesProvider(householdId)).value ??
              const <HouseholdMember>[])
        if (!animalsOnly || member.isAnimal) member,
    ];
    if (members.isEmpty) return const SizedBox.shrink();
    final known = members.any((member) => member.clientId == memberId);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DropdownButtonFormField<String?>(
        isExpanded: true,
        initialValue: known ? memberId : null,
        decoration: InputDecoration(
          labelText: animalsOnly
              ? l10n.inventoryAnimalLabel
              : l10n.inventoryMemberLabel,
          helperText: l10n.inventoryMemberHelper,
          helperMaxLines: 2,
        ),
        items: [
          DropdownMenuItem(value: null, child: Text(l10n.inventoryMemberNone)),
          for (final member in members)
            DropdownMenuItem(value: member.clientId, child: Text(member.name)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _GramsField extends StatelessWidget {
  const _GramsField({
    required this.controller,
    required this.label,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'g',
        errorMaxLines: 3,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator,
    );
  }
}

/// The item's photos side by side, and a tile to add one while there is
/// room for another (#211).
///
/// Without a photo it is the one large tile it always was, with a label
/// saying what it is for. With photos the tiles share the row, and the
/// add tile says it with its icon: three labelled tiles do not fit a
/// phone at a large font.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    required this.photoPaths,
    required this.onAdd,
    required this.onOpen,
  });

  final List<String> photoPaths;
  final VoidCallback? onAdd;
  final void Function(int index)? onOpen;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final onOpen = this.onOpen;

    // A square by design — it stands in for a photograph, and a
    // photograph does not get bigger with the system font. But the empty
    // tile holds a label as well, so it has to give a little: at twice
    // the font size the icon and two lines of text were 6 pixels taller
    // than the tile and got clipped. Capped at 1.5, because past that a
    // thumbnail starts taking over the form it belongs to.
    final scaled = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.5).scale(120);

    return LayoutBuilder(
      builder: (context, constraints) {
        final canAdd = photoPaths.length < maxItemPhotos;
        final tiles = photoPaths.length + (canAdd ? 1 : 0);
        final side = math.min(
          scaled,
          (constraints.maxWidth - _gap * (tiles - 1)) / tiles,
        );

        Widget tile({
          required String label,
          required bool image,
          required VoidCallback? onTap,
          required Widget child,
        }) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Semantics(
            label: label,
            image: image,
            button: true,
            child: Container(
              width: side,
              height: side,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: colorScheme.surfaceContainerHighest,
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: child,
            ),
          ),
        );

        final add = Icon(
          Icons.add_a_photo_outlined,
          color: colorScheme.onSurfaceVariant,
        );

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: _gap,
          children: [
            for (final (index, path) in photoPaths.indexed)
              tile(
                label: photoPaths.length == 1
                    ? l10n.itemPhotoLabel
                    : l10n.itemPhotoNumbered(index + 1, photoPaths.length),
                image: true,
                onTap: onOpen == null ? null : () => onOpen(index),
                child: Image(
                  image: ResizeImage.resizeIfNeeded(
                    600,
                    null,
                    StoredPhotoImage(
                      InventoryPhotoService.resolvePhotoPath(path),
                    ),
                  ),
                  fit: BoxFit.cover,
                ),
              ),
            if (canAdd)
              tile(
                label: l10n.addPhotoButton,
                image: false,
                onTap: onAdd,
                child: photoPaths.isEmpty
                    ? ExcludeSemantics(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            add,
                            const SizedBox(height: 4),
                            Text(
                              l10n.addPhotoButton,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      )
                    : Tooltip(
                        message: l10n.addPhotoButton,
                        excludeFromSemantics: true,
                        child: add,
                      ),
              ),
          ],
        );
      },
    );
  }
}
