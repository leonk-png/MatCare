import 'package:flutter/material.dart';

import '../data/food_safety_database.dart';
import '../models/food_safety.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import 'ai_care_screen.dart';

/// Dedicated pregnancy food safety guide and ingredient lookup tool.
/// Provides immediate, traffic-light clinical advice on what is safe,
/// what to eat in moderation, and what to avoid during pregnancy.
class FoodSafetyLookupScreen extends StatefulWidget {
  const FoodSafetyLookupScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<FoodSafetyLookupScreen> createState() => _FoodSafetyLookupScreenState();
}

class _FoodSafetyLookupScreenState extends State<FoodSafetyLookupScreen> {
  late final TextEditingController _searchController;
  String _selectedCategory = 'All';
  FoodSafetyStatus? _selectedStatusFilter;
  final Set<String> _expandedItemIds = <String>{};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FoodSafetyItem> get _filteredItems {
    return FoodSafetyDatabase.search(
      _searchController.text,
      category: _selectedCategory,
      statusFilter: _selectedStatusFilter,
    );
  }

  void _openAiCareWithQuery(String foodName) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiCareScreen(
          initialPrompt:
              'Is "$foodName" safe to eat during pregnancy? What are the key health risks, safe cooking temperatures, and clinical recommendations?',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = MatCareTheme.textColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final surfaceColor = MatCareTheme.surfaceColor(context);
    final borderColor = MatCareTheme.borderColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final results = _filteredItems;

    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        backgroundColor: MatCareTheme.pageColor(context),
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Is It Safe? Food Lookup',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Ask AI Care Assistant',
            icon: Icon(Icons.auto_awesome, color: MatCareTheme.primaryPink),
            onPressed: () {
              final query = _searchController.text.trim();
              _openAiCareWithQuery(query.isNotEmpty ? query : 'pregnancy foods');
            },
          ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: 820,
        child: Column(
          children: [
          // Search & Filters Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Input
                TextField(
                  controller: _searchController,
                  style: TextStyle(color: textColor, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search food or ingredient (e.g., brie, sushi, coffee, feta)...',
                    hintStyle: TextStyle(color: mutedColor, fontSize: 13.5),
                    prefixIcon: Icon(Icons.search_rounded, color: MatCareTheme.primaryPink),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: mutedColor, size: 20),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF261822)
                        : const Color(0xFFF9F3F6),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: MatCareTheme.primaryPink, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Traffic Light Status Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildStatusFilterChip(
                        label: 'All Items',
                        status: null,
                        isSelected: _selectedStatusFilter == null,
                      ),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(
                        label: '🟢 Safe',
                        status: FoodSafetyStatus.safe,
                        isSelected: _selectedStatusFilter == FoodSafetyStatus.safe,
                        color: MatCareTheme.successText,
                      ),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(
                        label: '🟡 In Moderation',
                        status: FoodSafetyStatus.moderate,
                        isSelected: _selectedStatusFilter == FoodSafetyStatus.moderate,
                        color: MatCareTheme.warning,
                      ),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip(
                        label: '🔴 Avoid',
                        status: FoodSafetyStatus.avoid,
                        isSelected: _selectedStatusFilter == FoodSafetyStatus.avoid,
                        color: MatCareTheme.emergency,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Category Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: FoodSafetyDatabase.categories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                              color: isSelected
                                  ? MatCareTheme.onAccentColor(context)
                                  : textColor,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: MatCareTheme.primaryPink,
                          backgroundColor: isDark
                              ? const Color(0xFF2E1B28)
                              : const Color(0xFFF3E7ED),
                          side: BorderSide(
                            color: isSelected ? MatCareTheme.primaryPink : borderColor,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => _selectedCategory = cat);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Clinical Guidance Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: MatCareTheme.primaryPink.withValues(alpha: 0.08),
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined, size: 16, color: MatCareTheme.primaryPink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Guidance based on ACOG & NHS maternal health standards.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: textColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Items List or Empty State
          Expanded(
            child: results.isEmpty
                ? _buildEmptyState(context)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    physics: const BouncingScrollPhysics(),
                    itemCount: results.length,
                    itemBuilder: (ctx, index) {
                      final item = results[index];
                      final isExpanded = _expandedItemIds.contains(item.id);
                      return _buildFoodItemCard(context, item, isExpanded);
                    },
                  ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildStatusFilterChip({
    required String label,
    required FoodSafetyStatus? status,
    required bool isSelected,
    Color? color,
  }) {
    final activeColor = color ?? MatCareTheme.primaryPink;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected
            ? MatCareTheme.onAccentColor(context)
            : MatCareTheme.textColor(context),
      ),
      selectedColor: activeColor,
      backgroundColor: MatCareTheme.surfaceColor(context),
      side: BorderSide(
        color: isSelected ? activeColor : MatCareTheme.borderColor(context),
      ),
      onSelected: (val) {
        setState(() {
          _selectedStatusFilter = isSelected ? null : status;
        });
      },
    );
  }

  Widget _buildFoodItemCard(
    BuildContext context,
    FoodSafetyItem item,
    bool isExpanded,
  ) {
    final statusColor = item.status.color(context);
    final badgeBg = item.status.badgeBackgroundColor(context);
    final textColor = MatCareTheme.textColor(context);
    final mutedColor = MatCareTheme.mutedColor(context);
    final borderColor = MatCareTheme.borderColor(context);
    final surfaceColor = MatCareTheme.surfaceColor(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: item.status == FoodSafetyStatus.avoid
              ? MatCareTheme.emergency.withValues(alpha: 0.35)
              : borderColor,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            if (isExpanded) {
              _expandedItemIds.remove(item.id);
            } else {
              _expandedItemIds.add(item.id);
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Category + Status Badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.category.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: MatCareTheme.accentTextColor(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.name,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(item.status.icon, size: 14, color: statusColor),
                        const SizedBox(width: 5),
                        Text(
                          item.status.shortLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Summary
              Text(
                item.summary,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: textColor.withValues(alpha: 0.9),
                ),
              ),

              // Expanded Details: Risks, Preparation & Key Nutrients
              if (isExpanded) ...[
                const SizedBox(height: 14),
                Divider(color: borderColor, height: 1),
                const SizedBox(height: 12),

                // Clinical Risk Description
                if (item.riskDescription != null && item.riskDescription!.isNotEmpty) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, size: 16, color: MatCareTheme.emergency),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(fontSize: 12.5, height: 1.4, color: textColor),
                            children: [
                              TextSpan(
                                text: 'Potential Risk: ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: MatCareTheme.emergency,
                                ),
                              ),
                              TextSpan(text: item.riskDescription!),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                // How to make it safe / clinical preparation
                if (item.safeAlternativeOrPreparation != null &&
                    item.safeAlternativeOrPreparation!.isNotEmpty) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.restaurant_menu_rounded, size: 16, color: MatCareTheme.successText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(fontSize: 12.5, height: 1.4, color: textColor),
                            children: [
                              TextSpan(
                                text: 'Safe Preparation / Alternative: ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: MatCareTheme.successText,
                                ),
                              ),
                              TextSpan(text: item.safeAlternativeOrPreparation!),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                // Beneficial Nutrients
                if (item.keyNutrients.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: item.keyNutrients.map((nutrient) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: MatCareTheme.secondarySurfaceColor(context),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '✨ $nutrient',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: MatCareTheme.accentTextColor(context),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // Action Bar: Ask AI
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: MatCareTheme.primaryPink,
                    ),
                    icon: const Icon(Icons.auto_awesome, size: 14),
                    label: const Text('Ask AI about this food', style: TextStyle(fontSize: 12)),
                    onPressed: () => _openAiCareWithQuery(item.name),
                  ),
                ),
              ],

              // Tap to expand / collapse prompt
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    isExpanded ? 'Less info' : 'View safety details',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: mutedColor,
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    size: 16,
                    color: mutedColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final query = _searchController.text.trim();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: MatCareTheme.primaryPink.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 42,
                color: MatCareTheme.primaryPink,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              query.isEmpty ? 'No foods found' : 'No exact match for "$query"',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: MatCareTheme.textColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try searching with generic terms like "cheese", "tuna", "tea", or ask our AI Care assistant directly.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: MatCareTheme.mutedColor(context),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: MatCareTheme.primaryPink,
                foregroundColor: MatCareTheme.onAccentColor(context),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: Text(
                query.isNotEmpty ? 'Ask AI about "$query"' : 'Ask AI Care Assistant',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () => _openAiCareWithQuery(query.isNotEmpty ? query : 'pregnancy foods'),
            ),
          ],
        ),
      ),
    );
  }
}
