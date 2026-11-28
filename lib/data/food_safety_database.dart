import '../models/food_safety.dart';

/// Evidence-based pregnancy food safety repository.
/// Sourced from clinical maternal guidelines (ACOG, CDC, NHS).
class FoodSafetyDatabase {
  FoodSafetyDatabase._();

  static const List<String> categories = [
    'All',
    'Dairy & Cheese',
    'Fish & Seafood',
    'Meat & Poultry',
    'Eggs',
    'Drinks & Caffeine',
    'Fruits & Vegetables',
    'Herbs & Supplements',
  ];

  static const List<FoodSafetyItem> allItems = [
    // --- DAIRY & CHEESE ---
    FoodSafetyItem(
      id: 'feta_pasteurized',
      name: 'Feta Cheese (Pasteurized)',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.safe,
      summary: 'Safe if made with pasteurized milk, which is standard for most commercial supermarket brands.',
      safeAlternativeOrPreparation: 'Always verify the package label explicitly says "made with pasteurized milk". Avoid raw or farm-fresh unpasteurized varieties.',
      keyNutrients: ['Calcium', 'Protein', 'Phosphorus'],
      aliases: ['feta', 'greek cheese', 'salad cheese'],
    ),
    FoodSafetyItem(
      id: 'brie_camembert',
      name: 'Brie, Camembert & Mold-Ripened Cheese',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid cold or raw soft mold-ripened cheeses due to high moisture and low acidity favoring Listeria.',
      riskDescription: 'Listeria monocytogenes can cross the placenta and cause miscarriage, stillbirth, or severe neonatal infection.',
      safeAlternativeOrPreparation: 'Safe to eat IF cooked thoroughly until bubbling and steaming hot throughout (such as baked brie at 74°C / 165°F).',
      keyNutrients: ['Calcium'],
      aliases: ['brie', 'camembert', 'soft cheese', 'white rind cheese', 'chevre'],
    ),
    FoodSafetyItem(
      id: 'blue_cheese',
      name: 'Blue Cheese (Gorgonzola, Roquefort, Stilton)',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid uncooked blue-veined cheeses because molds promote bacterial growth.',
      riskDescription: 'High risk of Listeria contamination even if stored in the refrigerator.',
      safeAlternativeOrPreparation: 'Safe only when melted or cooked into a hot sauce/casserole until piping hot throughout.',
      keyNutrients: ['Calcium'],
      aliases: ['blue cheese', 'gorgonzola', 'roquefort', 'stilton', 'danish blue'],
    ),
    FoodSafetyItem(
      id: 'hard_cheeses',
      name: 'Hard Cheeses (Cheddar, Parmesan, Gouda, Swiss)',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.safe,
      summary: 'Completely safe even if unpasteurized because their low water content naturally prevents Listeria from surviving.',
      safeAlternativeOrPreparation: 'Enjoy freely! Excellent dietary source of maternal calcium and bone-building minerals.',
      keyNutrients: ['Calcium', 'Protein', 'Zinc'],
      aliases: ['cheddar', 'parmesan', 'parmigiano', 'gouda', 'swiss cheese', 'manchego', 'provolone'],
    ),
    FoodSafetyItem(
      id: 'mozzarella_ricotta',
      name: 'Mozzarella, Ricotta & Cottage Cheese',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.safe,
      summary: 'Safe as long as they are produced from pasteurized milk (standard in retail grocery stores).',
      safeAlternativeOrPreparation: 'Check labels for pasteurization. Keep refrigerated and consume promptly after opening.',
      keyNutrients: ['Calcium', 'Protein'],
      aliases: ['mozzarella', 'ricotta', 'cottage cheese', 'cream cheese', 'mascarpone'],
    ),
    FoodSafetyItem(
      id: 'raw_unpasteurized_milk',
      name: 'Raw / Unpasteurized Milk & Dairy',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.avoid,
      summary: 'Strictly avoid unpasteurized dairy, raw milk, and unpasteurized yogurts.',
      riskDescription: 'Can carry severe pathogens including Listeria, Salmonella, E. coli, and Campylobacter.',
      safeAlternativeOrPreparation: 'Stick exclusively to pasteurized or UHT milk and yogurts.',
      aliases: ['raw milk', 'unpasteurized milk', 'farm milk'],
    ),
    FoodSafetyItem(
      id: 'soft_serve_ice_cream',
      name: 'Soft Serve Ice Cream',
      category: 'Dairy & Cheese',
      status: FoodSafetyStatus.moderate,
      summary: 'Caution recommended with commercial soft-serve dispensing machines if sanitation is questionable.',
      riskDescription: 'Dispensing nozzles can harbor Listeria if not thoroughly cleaned daily.',
      safeAlternativeOrPreparation: 'Opt for pre-packaged hard ice cream, gelato from clean tubs, or fruit sorbet.',
      keyNutrients: ['Calcium'],
      aliases: ['soft serve', 'mcflurry', 'ice cream machine', 'frozen yogurt'],
    ),

    // --- FISH & SEAFOOD ---
    FoodSafetyItem(
      id: 'salmon_cooked',
      name: 'Cooked Salmon',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.safe,
      summary: 'Top pregnancy superfood! Low in mercury and packed with omega-3 fatty acids for fetal brain and eye development.',
      safeAlternativeOrPreparation: 'Cook to an internal temperature of 63°C (145°F) until flesh is opaque and flakes easily. Consume 2-3 servings per week.',
      keyNutrients: ['DHA / Omega-3', 'Protein', 'Vitamin D', 'Iodine'],
      aliases: ['salmon', 'wild salmon', 'grilled salmon', 'baked salmon'],
    ),
    FoodSafetyItem(
      id: 'sushi_raw_fish',
      name: 'Sushi & Raw Sashimi',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid raw fish sushi and sashimi due to risks of parasites (Anisakis) and bacterial contamination.',
      riskDescription: 'Raw fish may harbor parasites and bacteria that the maternal immune system is less equipped to fight.',
      safeAlternativeOrPreparation: 'Enjoy cooked sushi rolls (e.g., California roll with imitation crab, tempura prawn roll, cooked salmon roll, or avocado roll).',
      keyNutrients: ['Omega-3'],
      aliases: ['sushi', 'sashimi', 'raw fish', 'nigiri', 'poke bowl', 'tuna tartare'],
    ),
    FoodSafetyItem(
      id: 'canned_tuna',
      name: 'Canned Tuna (Light vs White/Albacore)',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.moderate,
      summary: 'Safe in moderation. Canned "Light" or Skipjack tuna has lower mercury than Albacore.',
      safeAlternativeOrPreparation: 'Limit canned light tuna to 2-3 cans (up to 340g) per week, or Albacore/white tuna to at most 1 can (170g) per week.',
      keyNutrients: ['Protein', 'DHA', 'Selenium'],
      aliases: ['canned tuna', 'tuna', 'tuna salad', 'albacore', 'skipjack'],
    ),
    FoodSafetyItem(
      id: 'high_mercury_fish',
      name: 'Swordfish, Shark, King Mackerel & Tilefish',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid large apex predatory fish due to dangerously high concentrations of methylmercury.',
      riskDescription: 'Methylmercury accumulates in the bloodstream and crosses the placenta, damaging the developing fetal nervous system.',
      safeAlternativeOrPreparation: 'Swap for low-mercury fish: salmon, cod, tilapia, haddock, trout, or shrimp.',
      aliases: ['swordfish', 'shark', 'king mackerel', 'tilefish', 'bigeye tuna', 'marlin'],
    ),
    FoodSafetyItem(
      id: 'shrimp_prawns',
      name: 'Shrimp & Prawns (Thoroughly Cooked)',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.safe,
      summary: 'Low in mercury and safe when cooked until flesh is opaque and pearly white.',
      safeAlternativeOrPreparation: 'Ensure thoroughly cooked through. Avoid raw shrimp or ceviche.',
      keyNutrients: ['Protein', 'Iodine', 'Zinc'],
      aliases: ['shrimp', 'prawns', 'cooked prawns', 'grilled shrimp'],
    ),
    FoodSafetyItem(
      id: 'smoked_salmon_lox',
      name: 'Smoked Salmon, Lox & Kipper',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.avoid,
      summary: 'Cold-smoked refrigerated fish carries a notable risk of Listeria.',
      riskDescription: 'Cold smoking cures the fish without heating it enough to destroy bacterial spores.',
      safeAlternativeOrPreparation: 'Safe to eat IF canned/shelf-stable, or baked into a casserole/quiche until steaming hot (74°C / 165°F).',
      aliases: ['smoked salmon', 'lox', 'cold smoked fish', 'gravlax'],
    ),
    FoodSafetyItem(
      id: 'oysters_clams',
      name: 'Oysters & Shellfish (Raw)',
      category: 'Fish & Seafood',
      status: FoodSafetyStatus.avoid,
      summary: 'Raw oysters, clams, and mussels can harbor Vibrio vulnificus and norovirus.',
      safeAlternativeOrPreparation: 'Shellfish is completely safe when cooked until shells open and flesh is firm.',
      keyNutrients: ['Zinc', 'Iron'],
      aliases: ['raw oysters', 'oysters', 'raw clams', 'mussels', 'ceviche'],
    ),

    // --- MEAT & POULTRY ---
    FoodSafetyItem(
      id: 'deli_meats',
      name: 'Deli Meats, Cold Cuts & Hot Dogs',
      category: 'Meat & Poultry',
      status: FoodSafetyStatus.moderate,
      summary: 'High Listeria risk when eaten cold straight from the deli counter or package.',
      riskDescription: 'Listeria can grow at refrigerated temperatures on pre-sliced cooked meats.',
      safeAlternativeOrPreparation: 'Safe to eat IF reheated until steaming hot (74°C / 165°F) throughout before consuming.',
      keyNutrients: ['Protein', 'Iron'],
      aliases: ['deli meat', 'cold cuts', 'turkey slices', 'ham', 'hot dog', 'frankfurter', 'salami', 'prosciutto'],
    ),
    FoodSafetyItem(
      id: 'steak_cooked',
      name: 'Cooked Beef, Pork & Poultry',
      category: 'Meat & Poultry',
      status: FoodSafetyStatus.safe,
      summary: 'Fully cooked meats provide essential heme iron and protein to expand blood volume.',
      safeAlternativeOrPreparation: 'Cook beef/pork to at least medium-well (71°C / 160°F) and chicken/turkey to 74°C (165°F). No pink poultry.',
      keyNutrients: ['Heme Iron', 'Protein', 'Vitamin B12', 'Zinc'],
      aliases: ['steak', 'chicken', 'cooked beef', 'pork chop', 'ground beef'],
    ),
    FoodSafetyItem(
      id: 'raw_rare_meat',
      name: 'Rare Steak, Tartare & Undercooked Meat',
      category: 'Meat & Poultry',
      status: FoodSafetyStatus.avoid,
      summary: 'Undercooked or raw meat carries significant Toxoplasma gondii and Salmonella risks.',
      riskDescription: 'Congenital toxoplasmosis can cause fetal vision impairment, hearing loss, and neurological complications.',
      safeAlternativeOrPreparation: 'Order steaks cooked at least medium to well-done with no red/bloody juices.',
      aliases: ['rare meat', 'rare steak', 'beef tartare', 'carpaccio', 'undercooked chicken'],
    ),
    FoodSafetyItem(
      id: 'pate_liver',
      name: 'Liver, Pâté & Foie Gras',
      category: 'Meat & Poultry',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid liver products and pâtés due to very high vitamin A (retinol) content and Listeria risk in refrigerated pâtés.',
      riskDescription: 'Excess preformed vitamin A (retinol) is teratogenic in high amounts and can cause birth defects.',
      safeAlternativeOrPreparation: 'Choose vegetable spreads, hummus, or pasteurized bean dips instead.',
      aliases: ['liver', 'pate', 'pâté', 'foie gras', 'liver sausage'],
    ),

    // --- EGGS ---
    FoodSafetyItem(
      id: 'eggs_cooked',
      name: 'Cooked Eggs (Firm Yolk & White)',
      category: 'Eggs',
      status: FoodSafetyStatus.safe,
      summary: 'Pregnancy superstar! Rich in Choline for baby’s neural tube and brain development.',
      safeAlternativeOrPreparation: 'Cook until both white and yolk are firm (e.g. hard-boiled, scrambled firm, fully fried).',
      keyNutrients: ['Choline', 'Protein', 'Lutein', 'Vitamin D'],
      aliases: ['cooked eggs', 'hard boiled egg', 'scrambled eggs', 'omelette'],
    ),
    FoodSafetyItem(
      id: 'runny_raw_eggs',
      name: 'Runny Yolks, Poached & Raw Egg Sauces',
      category: 'Eggs',
      status: FoodSafetyStatus.moderate,
      summary: 'Avoid undercooked eggs, runny yolks, and homemade raw-egg condiments (aioli, hollandaise, Caesar dressing) unless eggs are pasteurized.',
      riskDescription: 'Salmonella enterica can cause intense dehydration, vomiting, and maternal fever.',
      safeAlternativeOrPreparation: 'Commercially jarred mayonnaise, dressings, and ice creams use pasteurized eggs and are completely safe.',
      aliases: ['runny eggs', 'poached egg', 'soft boiled egg', 'eggs benedict', 'raw egg', 'homemade mayo', 'hollandaise', 'carbonara', 'caesar dressing'],
    ),

    // --- DRINKS & CAFFEINE ---
    FoodSafetyItem(
      id: 'coffee_caffeine',
      name: 'Coffee & Caffeinated Drinks',
      category: 'Drinks & Caffeine',
      status: FoodSafetyStatus.moderate,
      summary: 'Safe up to 200 mg of caffeine per day (approximately one 12 oz brewed coffee or two single-shot espressos).',
      safeAlternativeOrPreparation: 'Fetal metabolism of caffeine is slow. Swap second cups for decaf, rooibos tea, or fruit-infused water.',
      aliases: ['coffee', 'caffeine', 'espresso', 'cappuccino', 'latte', 'cold brew', 'diet coke', 'black tea'],
    ),
    FoodSafetyItem(
      id: 'green_tea_matcha',
      name: 'Green Tea & Matcha',
      category: 'Drinks & Caffeine',
      status: FoodSafetyStatus.moderate,
      summary: 'Contains antioxidants and modest caffeine, but epigallocatechin gallate (EGCG) can impair folic acid absorption if consumed in large quantities.',
      safeAlternativeOrPreparation: 'Limit to 1 cup per day and avoid drinking it within an hour of taking prenatal vitamins.',
      keyNutrients: ['Antioxidants'],
      aliases: ['green tea', 'matcha', 'matcha latte'],
    ),
    FoodSafetyItem(
      id: 'alcohol',
      name: 'Alcohol (Wine, Beer, Spirits, Hard Seltzer)',
      category: 'Drinks & Caffeine',
      status: FoodSafetyStatus.avoid,
      summary: 'Zero safe amount. Alcohol crosses the placenta freely into fetal circulation.',
      riskDescription: 'Causes Fetal Alcohol Spectrum Disorders (FASD), facial dysmorphology, growth restriction, and cognitive deficits.',
      safeAlternativeOrPreparation: 'Enjoy 0.0% alcohol-free mocktails, sparkling waters, or chilled herbal infusions.',
      aliases: ['alcohol', 'wine', 'beer', 'cocktail', 'spirits', 'vodka', 'whiskey', 'champagne'],
    ),
    FoodSafetyItem(
      id: 'energy_drinks',
      name: 'Energy Drinks',
      category: 'Drinks & Caffeine',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid completely due to high caffeine spikes and unregulated herbs like ginseng, taurine, and guarana.',
      riskDescription: 'Can trigger maternal arrhythmias, high blood pressure spikes, and reduced placental blood flow.',
      safeAlternativeOrPreparation: 'Hydrate with electrolyte water or fresh coconut water for sustained natural energy.',
      aliases: ['energy drink', 'red bull', 'monster', 'celsius', 'c4'],
    ),
    FoodSafetyItem(
      id: 'kombucha',
      name: 'Kombucha',
      category: 'Drinks & Caffeine',
      status: FoodSafetyStatus.avoid,
      summary: 'Traditional kombucha is unpasteurized and contains small amounts of alcohol produced during natural fermentation.',
      safeAlternativeOrPreparation: 'Choose pasteurized kefir or yogurt drinks for probiotic gut support.',
      aliases: ['kombucha', 'fermented tea'],
    ),

    // --- FRUITS & VEGETABLES ---
    FoodSafetyItem(
      id: 'raw_sprouts',
      name: 'Raw Sprouts (Alfalfa, Clover, Mung Bean)',
      category: 'Fruits & Vegetables',
      status: FoodSafetyStatus.avoid,
      summary: 'Avoid eating raw sprouts. Bacteria (Salmonella and E. coli) can contaminate the seeds before sprouting in warm, humid conditions.',
      riskDescription: 'Washing does not remove bacteria that are inside the sprout during growth.',
      safeAlternativeOrPreparation: 'Cook sprouts thoroughly until steaming hot, or skip them on sandwiches and salads.',
      aliases: ['alfalfa', 'sprouts', 'bean sprouts', 'clover sprouts', 'raw sprouts'],
    ),
    FoodSafetyItem(
      id: 'washed_produce',
      name: 'Fresh Fruits & Vegetables (Thoroughly Washed)',
      category: 'Fruits & Vegetables',
      status: FoodSafetyStatus.safe,
      summary: 'Essential foundation of maternal health for fiber, vitamin C, folate, and potassium.',
      safeAlternativeOrPreparation: 'Always wash produce under running tap water before peeling or eating to remove soil bacteria and Toxoplasma.',
      keyNutrients: ['Folate', 'Fiber', 'Vitamin C', 'Potassium'],
      aliases: ['apples', 'oranges', 'spinach', 'kale', 'berries', 'broccoli', 'carrots', 'vegetables', 'fruit'],
    ),
    FoodSafetyItem(
      id: 'papaya_ripe_vs_unripe',
      name: 'Papaya (Ripe vs Green/Unripe)',
      category: 'Fruits & Vegetables',
      status: FoodSafetyStatus.moderate,
      summary: 'Ripe yellow papaya is safe and full of vitamins. However, green/unripe papaya contains concentrated latex and papain which can stimulate uterine contractions.',
      safeAlternativeOrPreparation: 'Only eat fully ripe, sweet yellow/orange papaya. Avoid green papaya salads (som tam).',
      keyNutrients: ['Vitamin C', 'Folate'],
      aliases: ['papaya', 'pawpaw', 'green papaya'],
    ),
    FoodSafetyItem(
      id: 'pineapple',
      name: 'Pineapple',
      category: 'Fruits & Vegetables',
      status: FoodSafetyStatus.safe,
      summary: 'Completely safe in normal dietary portions! Contains bromelain, but in amounts far too low to affect cervical ripening or contractions.',
      safeAlternativeOrPreparation: 'Enjoy fresh or canned pineapple for vitamin C and hydration.',
      keyNutrients: ['Vitamin C', 'Manganese'],
      aliases: ['pineapple', 'ananas'],
    ),
    FoodSafetyItem(
      id: 'bagged_salad',
      name: 'Pre-Cut Bagged Salad & Salad Bars',
      category: 'Fruits & Vegetables',
      status: FoodSafetyStatus.moderate,
      summary: 'Bagged prepared greens and public buffet salad bars carry higher rates of Listeria and E. coli recalls.',
      safeAlternativeOrPreparation: 'Rinse bagged greens again at home under running water, or purchase fresh heads of lettuce and wash directly.',
      aliases: ['bagged salad', 'pre-cut lettuce', 'salad kit', 'salad bar'],
    ),

    // --- HERBS & SUPPLEMENTS ---
    FoodSafetyItem(
      id: 'ginger_peppermint',
      name: 'Ginger & Peppermint (Tea / Fresh)',
      category: 'Herbs & Supplements',
      status: FoodSafetyStatus.safe,
      summary: 'First-line natural remedy for morning sickness, nausea, and pregnancy indigestion.',
      safeAlternativeOrPreparation: 'Enjoy fresh ginger steeped in hot water or commercially blended peppermint tea up to 2-3 cups daily.',
      keyNutrients: ['Digestive relief'],
      aliases: ['ginger', 'ginger tea', 'peppermint tea', 'mint tea'],
    ),
    FoodSafetyItem(
      id: 'hibiscus_tea',
      name: 'Hibiscus Tea',
      category: 'Herbs & Supplements',
      status: FoodSafetyStatus.avoid,
      summary: 'Hibiscus contains emmenagogue compounds that can induce menstruation and stimulate uterine contractions.',
      safeAlternativeOrPreparation: 'Switch to pregnancy-safe herbal teas like rooibos, lemon balm, or ginger.',
      aliases: ['hibiscus', 'hibiscus tea', 'jamaica tea', 'sour tea', 'karkadeh'],
    ),
    FoodSafetyItem(
      id: 'honey',
      name: 'Honey',
      category: 'Herbs & Supplements',
      status: FoodSafetyStatus.safe,
      summary: 'Safe for pregnant women because adult gut flora neutralizes botulism spores. (Note: honey must only be avoided for infants under 12 months after birth).',
      keyNutrients: ['Natural sweetener', 'Antioxidants'],
      aliases: ['honey', 'raw honey'],
    ),
    FoodSafetyItem(
      id: 'peanuts_nuts',
      name: 'Peanuts & Tree Nuts',
      category: 'Herbs & Supplements',
      status: FoodSafetyStatus.safe,
      summary: 'Unless the mother has an existing personal peanut allergy, eating peanuts during pregnancy actually reduces childhood allergy risk according to current pediatric guidelines.',
      keyNutrients: ['Protein', 'Folate', 'Healthy Fats'],
      aliases: ['peanuts', 'peanut butter', 'almonds', 'walnuts', 'cashews'],
    ),
  ];

  /// Find matching food safety items based on a free-text search query.
  static List<FoodSafetyItem> search(String query, {String? category, FoodSafetyStatus? statusFilter}) {
    final clean = query.trim().toLowerCase();
    return allItems.where((item) {
      if (category != null && category != 'All' && item.category != category) {
        return false;
      }
      if (statusFilter != null && item.status != statusFilter) {
        return false;
      }
      if (clean.isEmpty) return true;

      // Match name
      if (item.name.toLowerCase().contains(clean)) return true;
      // Match summary
      if (item.summary.toLowerCase().contains(clean)) return true;
      // Match aliases
      for (final alias in item.aliases) {
        if (alias.toLowerCase().contains(clean) || clean.contains(alias.toLowerCase())) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  /// Automatically attempt to classify a meal/food name against the database.
  static FoodSafetyItem? matchByName(String foodName) {
    final lower = foodName.trim().toLowerCase();
    if (lower.isEmpty) return null;

    // Direct name match or alias match
    for (final item in allItems) {
      if (lower.contains(item.name.toLowerCase())) {
        return item;
      }
      for (final alias in item.aliases) {
        final a = alias.toLowerCase();
        if (lower == a || lower.contains(a) || a.contains(lower)) {
          return item;
        }
      }
    }
    return null;
  }
}
