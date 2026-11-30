import 'food_safety.dart';

/// Food item model for the Nutrition & Calorie Scanner tool.
/// Inspired by cal_scanner food entity and tailored for maternal nutrition tracking.
class FoodItem {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double quantity; // in grams or standard portion
  final String unit; // 'g', 'serving', 'plate', etc.
  final double folateMcg; // Maternal RDA: ~600 mcg
  final double ironMg; // Maternal RDA: ~27 mg
  final double calciumMg; // Maternal RDA: ~1,000 mg
  final double cholineMg; // Maternal RDA: ~450 mg
  final double dhaMg; // Maternal RDA: ~200-300 mg
  final String? imageUrl;
  final String? mealType; // 'Breakfast', 'Lunch', 'Dinner', 'Snack'
  final String? pregnancyTip; // maternal guidance or precautions
  final FoodSafetyStatus? safetyStatus; // 🟢 safe, 🟡 moderate, 🔴 avoid
  final String? safetyReason; // why it's safe or risky (e.g. listeria, mercury)
  final String? safetyRecommendation; // preparation or limit advice
  final DateTime timestamp;

  const FoodItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity = 100.0,
    this.unit = 'g',
    this.folateMcg = 0.0,
    this.ironMg = 0.0,
    this.calciumMg = 0.0,
    this.cholineMg = 0.0,
    this.dhaMg = 0.0,
    this.imageUrl,
    this.mealType,
    this.pregnancyTip,
    this.safetyStatus,
    this.safetyReason,
    this.safetyRecommendation,
    required this.timestamp,
  });

  /// Scale nutrition metrics according to a new portion size.
  FoodItem scaledToQuantity(double newQuantity) {
    if (quantity <= 0 || newQuantity <= 0) {
      return copyWith(quantity: newQuantity);
    }
    final ratio = newQuantity / quantity;
    return copyWith(
      quantity: newQuantity,
      calories: (calories * ratio).roundToDouble(),
      protein: double.parse((protein * ratio).toStringAsFixed(1)),
      carbs: double.parse((carbs * ratio).toStringAsFixed(1)),
      fat: double.parse((fat * ratio).toStringAsFixed(1)),
      folateMcg: double.parse((folateMcg * ratio).toStringAsFixed(1)),
      ironMg: double.parse((ironMg * ratio).toStringAsFixed(1)),
      calciumMg: double.parse((calciumMg * ratio).toStringAsFixed(1)),
      cholineMg: double.parse((cholineMg * ratio).toStringAsFixed(1)),
      dhaMg: double.parse((dhaMg * ratio).toStringAsFixed(1)),
    );
  }

  FoodItem copyWith({
    String? id,
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? quantity,
    String? unit,
    double? folateMcg,
    double? ironMg,
    double? calciumMg,
    double? cholineMg,
    double? dhaMg,
    String? imageUrl,
    String? mealType,
    String? pregnancyTip,
    FoodSafetyStatus? safetyStatus,
    String? safetyReason,
    String? safetyRecommendation,
    DateTime? timestamp,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      folateMcg: folateMcg ?? this.folateMcg,
      ironMg: ironMg ?? this.ironMg,
      calciumMg: calciumMg ?? this.calciumMg,
      cholineMg: cholineMg ?? this.cholineMg,
      dhaMg: dhaMg ?? this.dhaMg,
      imageUrl: imageUrl ?? this.imageUrl,
      mealType: mealType ?? this.mealType,
      pregnancyTip: pregnancyTip ?? this.pregnancyTip,
      safetyStatus: safetyStatus ?? this.safetyStatus,
      safetyReason: safetyReason ?? this.safetyReason,
      safetyRecommendation:
          safetyRecommendation ?? this.safetyRecommendation,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'quantity': quantity,
    'unit': unit,
    'folateMcg': folateMcg,
    'ironMg': ironMg,
    'calciumMg': calciumMg,
    'cholineMg': cholineMg,
    'dhaMg': dhaMg,
    'imageUrl': imageUrl,
    'mealType': mealType,
    'pregnancyTip': pregnancyTip,
    'safetyStatus': safetyStatus?.name,
    'safetyReason': safetyReason,
    'safetyRecommendation': safetyRecommendation,
    'timestamp': timestamp.toIso8601String(),
  };

  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
    id:
        json['id'] as String? ??
        DateTime.now().millisecondsSinceEpoch.toString(),
    name: json['name'] as String? ?? 'Unnamed Meal',
    calories: (json['calories'] as num?)?.toDouble() ?? 0.0,
    protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
    carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
    fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
    quantity: (json['quantity'] as num?)?.toDouble() ?? 100.0,
    unit: json['unit'] as String? ?? 'g',
    folateMcg: (json['folateMcg'] as num?)?.toDouble() ?? 0.0,
    ironMg: (json['ironMg'] as num?)?.toDouble() ?? 0.0,
    calciumMg: (json['calciumMg'] as num?)?.toDouble() ?? 0.0,
    cholineMg: (json['cholineMg'] as num?)?.toDouble() ?? 0.0,
    dhaMg: (json['dhaMg'] as num?)?.toDouble() ?? 0.0,
    imageUrl: json['imageUrl'] as String?,
    mealType: json['mealType'] as String?,
    pregnancyTip: json['pregnancyTip'] as String?,
    safetyStatus: json['safetyStatus'] != null
        ? FoodSafetyStatus.fromString(json['safetyStatus'] as String?)
        : null,
    safetyReason: json['safetyReason'] as String?,
    safetyRecommendation: json['safetyRecommendation'] as String?,
    timestamp: json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
        : DateTime.now(),
  );
}
