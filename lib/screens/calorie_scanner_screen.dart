import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../data/food_safety_database.dart';
import '../models/food_item.dart';
import '../models/food_safety.dart';
import '../services/food_scanner_service.dart';
import '../services/nutrition_storage.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/pregnancy_timeline.dart';
import 'food_safety_lookup_screen.dart';

/// Nutrition & Calorie Scanner tool screen.
/// Adapted from cal_scanner for MatCare maternal health care.
class CalorieScannerScreen extends StatefulWidget {
  const CalorieScannerScreen({super.key, this.scannerService});

  final FoodScannerService? scannerService;

  @override
  State<CalorieScannerScreen> createState() => _CalorieScannerScreenState();
}

class _CalorieScannerScreenState extends State<CalorieScannerScreen> {
  late DateTime _selectedDate;
  late final FoodScannerService _scannerService;
  final ImagePicker _picker = ImagePicker();

  List<FoodItem> _meals = [];
  int _calorieGoal = NutritionStorage.defaultCaloriesGoal;
  int _proteinGoal = NutritionStorage.defaultProteinGoal;
  int _carbsGoal = NutritionStorage.defaultCarbsGoal;
  int _fatGoal = NutritionStorage.defaultFatGoal;
  int _pregnancyWeek = 20;

  bool _loading = true;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _scannerService = widget.scannerService ?? FoodScannerService();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final meals = await NutritionStorage.getMealsForDate(_selectedDate);

    int week = 20;
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      final timeline = pregnancyTimelineFor(profile);
      if (timeline != null) {
        week = timeline.week;
      } else if (profile.pregnancyWeekNumber != null) {
        week = profile.pregnancyWeekNumber!;
      }
    } catch (_) {}

    final dynamicTrimesterCal =
        NutritionStorage.calculateTrimesterCalorieTarget(week);
    final calGoal = await NutritionStorage.getCalorieGoal();
    // Default to dynamic trimester calculation if goal hasn't been manually overridden
    final effectiveCalGoal = calGoal == NutritionStorage.defaultCaloriesGoal
        ? dynamicTrimesterCal
        : calGoal;

    final pGoal = await NutritionStorage.getProteinGoal();
    final cGoal = await NutritionStorage.getCarbsGoal();
    final fGoal = await NutritionStorage.getFatGoal();

    if (!mounted) return;
    setState(() {
      _meals = meals;
      _pregnancyWeek = week;
      _calorieGoal = effectiveCalGoal;
      _proteinGoal = pGoal;
      _carbsGoal = cGoal;
      _fatGoal = fGoal;
      _loading = false;
    });
  }

  double get _totalCalories =>
      _meals.fold(0.0, (acc, item) => acc + item.calories);
  double get _totalProtein =>
      _meals.fold(0.0, (acc, item) => acc + item.protein);
  double get _totalCarbs => _meals.fold(0.0, (acc, item) => acc + item.carbs);
  double get _totalFat => _meals.fold(0.0, (acc, item) => acc + item.fat);
  double get _totalFolate =>
      _meals.fold(0.0, (acc, item) => acc + item.folateMcg);
  double get _totalIron => _meals.fold(0.0, (acc, item) => acc + item.ironMg);
  double get _totalCalcium =>
      _meals.fold(0.0, (acc, item) => acc + item.calciumMg);
  double get _totalCholine =>
      _meals.fold(0.0, (acc, item) => acc + item.cholineMg);
  double get _totalDha => _meals.fold(0.0, (acc, item) => acc + item.dhaMg);

  void _openFoodSafetyGuide([String? query]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FoodSafetyLookupScreen(initialQuery: query),
      ),
    );
  }

  void _onDateSelected(DateTime date) {
    if (DateUtils.isSameDay(_selectedDate, date)) return;
    setState(() => _selectedDate = date);
    _loadData();
  }

  Future<void> _pickAndScanFood(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final file = File(picked.path);
      setState(() => _scanning = true);

      // Show processing dialog
      _showScanningDialog();

      final detectedFood = await _scannerService.scanFoodImage(file);

      if (!mounted) return;
      Navigator.of(
        context,
        rootNavigator: true,
      ).pop(); // dismiss scanning dialog
      setState(() => _scanning = false);

      // Present review and customization modal sheet
      await _showFoodResultSheet(detectedFood, file);
    } catch (e) {
      if (!mounted) return;
      if (_scanning) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() => _scanning = false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not complete meal scan: ${e.toString()}'),
          backgroundColor: MatCareTheme.emergency,
        ),
      );
    }
  }

  void _showScanningDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: MatCareTheme.surfaceColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: MatCareTheme.primaryPink,
                  strokeWidth: 3.5,
                ),
                const SizedBox(height: 20),
                Text(
                  'Analyzing your meal...',
                  style: MatCareTheme.tileLabel.copyWith(
                    color: MatCareTheme.textColor(context),
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Identifying ingredients, estimating calories, and checking maternal nutrition benefits.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showFoodResultSheet(FoodItem detected, File imageFile) async {
    FoodItem currentItem = detected.copyWith(
      timestamp: _selectedDate,
      imageUrl: imageFile.path,
    );
    final nameCtrl = TextEditingController(text: currentItem.name);
    double quantity = currentItem.quantity;
    String selectedMealType = currentItem.mealType ?? _guessMealType();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final double calories = currentItem.calories;
            final double protein = currentItem.protein;
            final double carbs = currentItem.carbs;
            final double fat = currentItem.fat;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: MatCareTheme.borderColor(context),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.file(
                              imageFile,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextField(
                                  controller: nameCtrl,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: MatCareTheme.textColor(context),
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    hintText: 'Dish Name',
                                    hintStyle: TextStyle(
                                      color: MatCareTheme.mutedColor(context),
                                    ),
                                  ),
                                  onChanged: (val) {
                                    final trimmed = val.trim();
                                    final dbMatch =
                                        FoodSafetyDatabase.matchByName(trimmed);
                                    setModalState(() {
                                      currentItem = currentItem.copyWith(
                                        name: trimmed,
                                        safetyStatus:
                                            dbMatch?.status ??
                                            currentItem.safetyStatus,
                                        safetyReason:
                                            dbMatch?.summary ??
                                            currentItem.safetyReason,
                                        safetyRecommendation:
                                            dbMatch
                                                ?.safeAlternativeOrPreparation ??
                                            currentItem.safetyRecommendation,
                                      );
                                    });
                                  },
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MatCareTheme.primaryPink.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${calories.toInt()} kcal',
                                    style: TextStyle(
                                      color: MatCareTheme.accentTextColor(
                                        context,
                                      ),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Pregnancy Safety Assessment Banner
                      _buildSafetyBanner(
                        context: context,
                        status: currentItem.safetyStatus,
                        reason: currentItem.safetyReason,
                        recommendation: currentItem.safetyRecommendation,
                        onOpenGuide: () =>
                            _openFoodSafetyGuide(currentItem.name),
                      ),
                      const SizedBox(height: 16),
                      // Portion size adjustment
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Portion size',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: MatCareTheme.textColor(context),
                            ),
                          ),
                          Row(
                            children: [
                              IconButton.filledTonal(
                                icon: const Icon(Icons.remove, size: 16),
                                visualDensity: VisualDensity.compact,
                                onPressed: quantity > 25
                                    ? () {
                                        setModalState(() {
                                          quantity -= 25;
                                          currentItem = currentItem
                                              .scaledToQuantity(quantity);
                                        });
                                      }
                                    : null,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  '${quantity.toInt()} ${currentItem.unit}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: MatCareTheme.textColor(context),
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                icon: const Icon(Icons.add, size: 16),
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  setModalState(() {
                                    quantity += 25;
                                    currentItem = currentItem.scaledToQuantity(
                                      quantity,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Macro Cards
                      Row(
                        children: [
                          _buildMacroCard(
                            label: 'Protein',
                            value: '${protein.toStringAsFixed(1)}g',
                            color: const Color(0xFF2E7D32),
                          ),
                          const SizedBox(width: 10),
                          _buildMacroCard(
                            label: 'Carbs',
                            value: '${carbs.toStringAsFixed(1)}g',
                            color: const Color(0xFFF57C00),
                          ),
                          const SizedBox(width: 10),
                          _buildMacroCard(
                            label: 'Fat',
                            value: '${fat.toStringAsFixed(1)}g',
                            color: const Color(0xFFD81B60),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Meal type selector
                      Text(
                        'Meal type',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: MatCareTheme.textColor(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['Breakfast', 'Lunch', 'Dinner', 'Snack'].map(
                          (type) {
                            final isSelected = selectedMealType == type;
                            return ChoiceChip(
                              label: Text(type),
                              selected: isSelected,
                              onSelected: (val) {
                                if (val) {
                                  setModalState(() => selectedMealType = type);
                                }
                              },
                              selectedColor: MatCareTheme.primaryPink
                                  .withValues(alpha: 0.2),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? MatCareTheme.primaryPink
                                    : MatCareTheme.textColor(context),
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            );
                          },
                        ).toList(),
                      ),
                      if (currentItem.pregnancyTip != null &&
                          currentItem.pregnancyTip!.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: MatCareTheme.secondarySurfaceColor(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: MatCareTheme.borderColor(context),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.eco_rounded,
                                size: 20,
                                color: MatCareTheme.primaryPink,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  currentItem.pregnancyTip!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    color: MatCareTheme.textColor(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: MatCareTheme.primaryPink,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text(
                            'Save to Daily Log',
                            style: TextStyle(fontSize: 16),
                          ),
                          onPressed: () async {
                            final finalItem = currentItem.copyWith(
                              name: nameCtrl.text.trim().isNotEmpty
                                  ? nameCtrl.text.trim()
                                  : 'Meal',
                              mealType: selectedMealType,
                              quantity: quantity,
                            );
                            await NutritionStorage.saveMeal(finalItem);
                            if (modalCtx.mounted) {
                              Navigator.of(modalCtx).pop(true);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meal saved to food log'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showManualAddDialog() {
    final nameCtrl = TextEditingController();
    final calCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatCtrl = TextEditingController();
    String mealType = _guessMealType();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: MatCareTheme.surfaceColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Log Meal Manually',
            style: TextStyle(color: MatCareTheme.textColor(context)),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Meal / Dish Name',
                    hintText: 'e.g. Oatmeal & Greek Yogurt',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: calCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Calories (kcal)',
                    hintText: 'e.g. 350',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: proteinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Protein (g)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: carbsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Carbs (g)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Fat (g)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: mealType,
                  decoration: const InputDecoration(labelText: 'Meal Type'),
                  items: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => mealType = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: MatCareTheme.primaryPink,
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final cals = double.tryParse(calCtrl.text.trim()) ?? 0.0;
                if (name.isEmpty || cals <= 0) return;

                final dbMatch = FoodSafetyDatabase.matchByName(name);
                final item = FoodItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  calories: cals,
                  protein: double.tryParse(proteinCtrl.text.trim()) ?? 0.0,
                  carbs: double.tryParse(carbsCtrl.text.trim()) ?? 0.0,
                  fat: double.tryParse(fatCtrl.text.trim()) ?? 0.0,
                  mealType: mealType,
                  safetyStatus: dbMatch?.status ?? FoodSafetyStatus.safe,
                  safetyReason: dbMatch?.summary ?? 'Safe when freshly prepared, thoroughly cooked, and handled hygienically.',
                  safetyRecommendation: dbMatch?.safeAlternativeOrPreparation,
                  timestamp: _selectedDate,
                );
                await NutritionStorage.saveMeal(item);
                if (ctx.mounted) Navigator.of(ctx).pop();
                _loadData();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showGoalsDialog() {
    final calCtrl = TextEditingController(text: _calorieGoal.toString());
    final proteinCtrl = TextEditingController(text: _proteinGoal.toString());
    final carbsCtrl = TextEditingController(text: _carbsGoal.toString());
    final fatCtrl = TextEditingController(text: _fatGoal.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MatCareTheme.surfaceColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Daily Nutrition Targets',
          style: TextStyle(color: MatCareTheme.textColor(context)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: calCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily Calorie Goal (kcal)',
                helperText: 'Standard pregnancy guideline: ~2,000–2,400 kcal',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: proteinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Protein (g)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: carbsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Carbs (g)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: fatCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Fat (g)'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MatCareTheme.primaryPink,
            ),
            onPressed: () async {
              final c = int.tryParse(calCtrl.text.trim()) ?? _calorieGoal;
              final p = int.tryParse(proteinCtrl.text.trim()) ?? _proteinGoal;
              final cb = int.tryParse(carbsCtrl.text.trim()) ?? _carbsGoal;
              final f = int.tryParse(fatCtrl.text.trim()) ?? _fatGoal;

              await NutritionStorage.setMacroGoals(
                calories: c,
                protein: p,
                carbs: cb,
                fat: f,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              _loadData();
            },
            child: const Text('Save Targets'),
          ),
        ],
      ),
    );
  }

  void _showMealDetails(FoodItem meal) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MatCareTheme.surfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MatCareTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (meal.imageUrl != null &&
                      File(meal.imageUrl!).existsSync()) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(meal.imageUrl!),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.name,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${meal.mealType ?? 'Meal'} • ${meal.quantity.toInt()} ${meal.unit}',
                          style: TextStyle(
                            color: MatCareTheme.mutedColor(context),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${meal.calories.toInt()} kcal',
                      style: TextStyle(
                        color: MatCareTheme.accentTextColor(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _buildMacroCard(
                    label: 'Protein',
                    value: '${meal.protein}g',
                    color: const Color(0xFF2E7D32),
                  ),
                  const SizedBox(width: 8),
                  _buildMacroCard(
                    label: 'Carbs',
                    value: '${meal.carbs}g',
                    color: const Color(0xFFF57C00),
                  ),
                  const SizedBox(width: 8),
                  _buildMacroCard(
                    label: 'Fat',
                    value: '${meal.fat}g',
                    color: const Color(0xFFD81B60),
                  ),
                ],
              ),
              if (meal.folateMcg > 0 ||
                  meal.ironMg > 0 ||
                  meal.calciumMg > 0 ||
                  meal.cholineMg > 0 ||
                  meal.dhaMg > 0) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (meal.folateMcg > 0)
                      _buildMicroChip(
                        'Folate: ${meal.folateMcg.toStringAsFixed(0)} mcg',
                        Colors.teal,
                      ),
                    if (meal.ironMg > 0)
                      _buildMicroChip(
                        'Iron: ${meal.ironMg.toStringAsFixed(1)} mg',
                        const Color(0xFFC62828),
                      ),
                    if (meal.calciumMg > 0)
                      _buildMicroChip(
                        'Calcium: ${meal.calciumMg.toStringAsFixed(0)} mg',
                        const Color(0xFF1565C0),
                      ),
                    if (meal.cholineMg > 0)
                      _buildMicroChip(
                        'Choline: ${meal.cholineMg.toStringAsFixed(0)} mg',
                        const Color(0xFF6A1B9A),
                      ),
                    if (meal.dhaMg > 0)
                      _buildMicroChip(
                        'DHA: ${meal.dhaMg.toStringAsFixed(0)} mg',
                        const Color(0xFFE65100),
                      ),
                  ],
                ),
              ],
              if (meal.safetyStatus != null ||
                  FoodSafetyDatabase.matchByName(meal.name) != null) ...[
                const SizedBox(height: 16),
                Builder(
                  builder: (bCtx) {
                    final dbMatch = FoodSafetyDatabase.matchByName(meal.name);
                    final effectiveStatus =
                        meal.safetyStatus ?? dbMatch?.status;
                    final effectiveReason =
                        meal.safetyReason ?? dbMatch?.summary;
                    final effectiveRec =
                        meal.safetyRecommendation ??
                        dbMatch?.safeAlternativeOrPreparation;
                    return _buildSafetyBanner(
                      context: context,
                      status: effectiveStatus,
                      reason: effectiveReason,
                      recommendation: effectiveRec,
                      onOpenGuide: () {
                        Navigator.of(ctx).pop();
                        _openFoodSafetyGuide(meal.name);
                      },
                    );
                  },
                ),
              ],
              if (meal.pregnancyTip != null &&
                  meal.pregnancyTip!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MatCareTheme.secondarySurfaceColor(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 18,
                        color: MatCareTheme.primaryPink,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          meal.pregnancyTip!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MatCareTheme.emergency,
                        side: BorderSide(
                          color: MatCareTheme.emergency.withValues(alpha: 0.5),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete Meal'),
                      onPressed: () async {
                        await NutritionStorage.deleteMeal(
                          meal.id,
                          meal.timestamp,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        _loadData();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MatCareTheme.primaryPink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _guessMealType() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'Breakfast';
    if (hour >= 11 && hour < 16) return 'Lunch';
    if (hour >= 16 && hour < 22) return 'Dinner';
    return 'Snack';
  }

  Widget _buildMacroCard({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: MatCareTheme.mutedColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicroChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        title: const Text('Nutrition & Calorie Scanner'),
        backgroundColor: MatCareTheme.pageColor(context),
        actions: [
          IconButton(
            tooltip: 'Is It Safe? Food Safety Guide',
            icon: const Icon(Icons.verified_user_rounded),
            onPressed: () => _openFoodSafetyGuide(),
          ),
          IconButton(
            tooltip: 'Nutrition Goals',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _showGoalsDialog,
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: MatCareTheme.primaryPink,
              child: ResponsiveContent(
                maxWidth: 820,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.pagePadding(context),
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Pregnancy Food Safety Quick Guide Banner
                      _buildFoodSafetyQuickBanner(),
                      const SizedBox(height: 14),
                      // Calendar Week Strip
                      _buildWeekCalendarStrip(),
                      const SizedBox(height: 18),
                      // Daily Calorie & Macro Tracker Card
                      _buildDailyTrackerCard(),
                      const SizedBox(height: 14),
                      // Maternal Micronutrients Card (Folate, Iron, Calcium, Choline, DHA)
                      _buildMaternalMicronutrientsCard(),
                      const SizedBox(height: 18),
                      // Section Title: Meals
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Meals for ${DateFormat('EEE, MMM d').format(_selectedDate)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: MatCareTheme.textColor(context),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _showManualAddDialog,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Manually'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Meals List
                      if (_meals.isEmpty)
                        _buildEmptyState()
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _meals.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, idx) {
                            final meal = _meals[idx];
                            return _buildMealTile(meal);
                          },
                        ),
                      const SizedBox(
                        height: 90,
                      ), // Spacing for floating buttons
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MatCareTheme.primaryPink,
        foregroundColor: MatCareTheme.onAccentColor(context),
        icon: const Icon(Icons.camera_alt_rounded),
        label: const Text(
          'Scan Food',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: MatCareTheme.surfaceColor(context),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.camera_alt_outlined),
                    title: const Text('Take photo with camera'),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _pickAndScanFood(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Choose from photo gallery'),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _pickAndScanFood(ImageSource.gallery);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWeekCalendarStrip() {
    final now = DateTime.now();
    // Monday of the week for _selectedDate
    final firstDayOfWeek = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
    final days = List.generate(7, (i) => firstDayOfWeek.add(Duration(days: i)));

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _onDateSelected(
                    _selectedDate.subtract(const Duration(days: 7)),
                  );
                },
              ),
              Text(
                DateFormat('MMMM yyyy').format(_selectedDate),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: MatCareTheme.textColor(context),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _onDateSelected(_selectedDate.add(const Duration(days: 7)));
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: days.map((day) {
              final isSelected = DateUtils.isSameDay(_selectedDate, day);
              final isToday = DateUtils.isSameDay(now, day);

              return GestureDetector(
                onTap: () => _onDateSelected(day),
                child: Container(
                  width: 42,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MatCareTheme.primaryPink
                        : (isToday
                              ? MatCareTheme.primaryPink.withValues(alpha: 0.12)
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat('E').format(day).substring(0, 1),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : MatCareTheme.mutedColor(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        day.day.toString(),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : (isToday
                                    ? MatCareTheme.primaryPink
                                    : MatCareTheme.textColor(context)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTrackerCard() {
    final calFraction = (_totalCalories / _calorieGoal).clamp(0.0, 1.0);
    final proteinFraction = (_totalProtein / _proteinGoal).clamp(0.0, 1.0);
    final carbsFraction = (_totalCarbs / _carbsGoal).clamp(0.0, 1.0);
    final fatFraction = (_totalFat / _fatGoal).clamp(0.0, 1.0);
    final nourishmentLabel = NutritionStorage.getTrimesterNourishmentLabel(
      _pregnancyWeek,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MatCareTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trimester Nourishment Header Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: MatCareTheme.primaryPink.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: 14,
                  color: MatCareTheme.primaryPink,
                ),
                const SizedBox(width: 6),
                Text(
                  nourishmentLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: MatCareTheme.accentTextColor(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Circular progress
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: calFraction,
                      strokeWidth: 9,
                      backgroundColor: MatCareTheme.secondarySurfaceColor(
                        context,
                      ),
                      color: MatCareTheme.primaryPink,
                      strokeCap: StrokeCap.round,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _totalCalories.toInt().toString(),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        Text(
                          'of $_calorieGoal kcal',
                          style: TextStyle(
                            fontSize: 11,
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                        Text(
                          'fueled',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: MatCareTheme.accentTextColor(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              // Macro bars breakdown
              Expanded(
                child: Column(
                  children: [
                    _buildMacroProgressBar(
                      title: 'Protein',
                      current: _totalProtein,
                      goal: _proteinGoal,
                      fraction: proteinFraction,
                      color: const Color(0xFF2E7D32),
                    ),
                    const SizedBox(height: 10),
                    _buildMacroProgressBar(
                      title: 'Carbs',
                      current: _totalCarbs,
                      goal: _carbsGoal,
                      fraction: carbsFraction,
                      color: const Color(0xFFF57C00),
                    ),
                    const SizedBox(height: 10),
                    _buildMacroProgressBar(
                      title: 'Fats',
                      current: _totalFat,
                      goal: _fatGoal,
                      fraction: fatFraction,
                      color: const Color(0xFFD81B60),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: MatCareTheme.secondarySurfaceColor(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.favorite_outline_rounded,
                  size: 16,
                  color: MatCareTheme.primaryPink,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pregnancy calorie goals celebrate nourishment and fetal growth, never restriction. Honor your hunger.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaternalMicronutrientsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MatCareTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  color: Colors.teal,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Critical Maternal Micronutrients',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: MatCareTheme.textColor(context),
                      ),
                    ),
                    Text(
                      'Essential daily intake for baby\'s neural, blood, & bone growth',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildMicronutrientRow(
            label: 'Folate / Folic Acid',
            purpose: 'Neural tube & spinal development',
            current: _totalFolate,
            target: NutritionStorage.targetFolateMcg,
            unit: 'mcg',
            color: Colors.teal,
            icon: Icons.spa_outlined,
          ),
          const SizedBox(height: 12),
          _buildMicronutrientRow(
            label: 'Iron',
            purpose: 'Blood volume expansion & oxygen delivery',
            current: _totalIron,
            target: NutritionStorage.targetIronMg,
            unit: 'mg',
            color: const Color(0xFFC62828),
            icon: Icons.bloodtype_outlined,
          ),
          const SizedBox(height: 12),
          _buildMicronutrientRow(
            label: 'Calcium',
            purpose: 'Fetal skeletal & tooth buds formation',
            current: _totalCalcium,
            target: NutritionStorage.targetCalciumMg,
            unit: 'mg',
            color: const Color(0xFF1565C0),
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 12),
          _buildMicronutrientRow(
            label: 'Choline',
            purpose: 'Brain development & placental function',
            current: _totalCholine,
            target: NutritionStorage.targetCholineMg,
            unit: 'mg',
            color: const Color(0xFF6A1B9A),
            icon: Icons.psychology_outlined,
          ),
          const SizedBox(height: 12),
          _buildMicronutrientRow(
            label: 'DHA / Omega-3',
            purpose: 'Fetal brain & visual cortex growth',
            current: _totalDha,
            target: NutritionStorage.targetDhaMg,
            unit: 'mg',
            color: const Color(0xFFE65100),
            icon: Icons.water_drop_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildMicronutrientRow({
    required String label,
    required String purpose,
    required double current,
    required double target,
    required String unit,
    required Color color,
    required IconData icon,
  }) {
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final pct = (fraction * 100).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: MatCareTheme.textColor(context),
                ),
              ),
            ),
            Text(
              '${current.toStringAsFixed(current >= 10 ? 0 : 1)} / ${target.toInt()} $unit ($pct%)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Text(
            purpose,
            style: TextStyle(
              fontSize: 10.5,
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 5,
            backgroundColor: MatCareTheme.secondarySurfaceColor(context),
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroProgressBar({
    required String title,
    required double current,
    required int goal,
    required double fraction,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: MatCareTheme.textColor(context),
              ),
            ),
            Text(
              '${current.toInt()} / ${goal}g',
              style: TextStyle(
                fontSize: 11,
                color: MatCareTheme.mutedColor(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: MatCareTheme.secondarySurfaceColor(context),
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.restaurant_rounded,
            size: 46,
            color: MatCareTheme.mutedColor(context).withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            'No meals logged for this day',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: MatCareTheme.textColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap "Scan Food" below to photograph your meal or "Add Manually" to enter details.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealTile(FoodItem meal) {
    final effectiveSafety =
        meal.safetyStatus ?? FoodSafetyDatabase.matchByName(meal.name)?.status;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showMealDetails(meal),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: effectiveSafety == FoodSafetyStatus.avoid
                  ? MatCareTheme.emergency.withValues(alpha: 0.35)
                  : MatCareTheme.borderColor(context),
            ),
          ),
          child: Row(
            children: [
              if (meal.imageUrl != null &&
                  File(meal.imageUrl!).existsSync()) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(meal.imageUrl!),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
              ] else ...[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.lunch_dining_rounded,
                    color: MatCareTheme.primaryPink,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            meal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: MatCareTheme.textColor(context),
                            ),
                          ),
                        ),
                        if (effectiveSafety != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: effectiveSafety.badgeBackgroundColor(
                                context,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  effectiveSafety.icon,
                                  size: 10,
                                  color: effectiveSafety.color(context),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  effectiveSafety.shortLabel,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: effectiveSafety.color(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${meal.mealType ?? 'Meal'} • P: ${meal.protein.toInt()}g  C: ${meal.carbs.toInt()}g  F: ${meal.fat.toInt()}g',
                      style: TextStyle(
                        fontSize: 12,
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: MatCareTheme.secondarySurfaceColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${meal.calories.toInt()} kcal',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: MatCareTheme.accentTextColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFoodSafetyQuickBanner() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openFoodSafetyGuide(),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF381A2D), const Color(0xFF261822)]
                  : [const Color(0xFFFFF0F5), const Color(0xFFFBE4ED)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: MatCareTheme.primaryPink.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MatCareTheme.primaryPink.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_user_rounded,
                  color: MatCareTheme.primaryPink,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Is It Safe? Food Safety Guide',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text('🟢 🟡 🔴', style: TextStyle(fontSize: 10)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Instant check for cheeses, seafood, caffeine, deli & more.',
                      style: TextStyle(
                        fontSize: 12,
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: MatCareTheme.primaryPink,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSafetyBanner({
    required BuildContext context,
    required FoodSafetyStatus? status,
    required String? reason,
    required String? recommendation,
    VoidCallback? onOpenGuide,
  }) {
    final effectiveStatus = status ?? FoodSafetyStatus.safe;
    final statusColor = effectiveStatus.color(context);
    final badgeBg = effectiveStatus.badgeBackgroundColor(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(effectiveStatus.icon, size: 18, color: statusColor),
              const SizedBox(width: 8),
              Text(
                effectiveStatus.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              const Spacer(),
              if (onOpenGuide != null)
                GestureDetector(
                  onTap: onOpenGuide,
                  child: Text(
                    'Safety Guide',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: MatCareTheme.accentTextColor(context),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reason,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: MatCareTheme.textColor(context),
              ),
            ),
          ],
          if (recommendation != null && recommendation.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡 ', style: TextStyle(fontSize: 11)),
                Expanded(
                  child: Text(
                    recommendation,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: MatCareTheme.textColor(context)
                          .withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
