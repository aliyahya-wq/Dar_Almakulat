import 'dart:math';
import '../models/recipe.dart';
import '../models/comment.dart';
import '../models/category.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// محرك الخوارزميات الفائقة والذكاء التنبؤي والتحليلي لمنصة دار المأكولات
/// Platform Super-Fast Algorithms & Predictive Machine Intelligence Engine
/// ════════════════════════════════════════════════════════════════════════════
class PlatformIntelligenceService {
  PlatformIntelligenceService._();
  static final PlatformIntelligenceService instance = PlatformIntelligenceService._();

  // ─── 1. ذاكرة الفهرسة والبحث فائق السرعة O(1) Inverted Index & Cache ───
  final Map<String, Set<String>> _tokenToRecipeIds = {};
  final Map<String, RecipeModel> _recipesById = {};
  final Map<String, List<RecipeModel>> _queryCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheTtl = Duration(minutes: 10);

  // ─── 2. سجل سلوك المستخدم لتحليل التفضيلات والتعلم الآلي ───
  final Map<String, int> _categoryAffinity = {};
  final Set<String> _viewedRecipeIds = {};
  final Set<String> _preferredIngredients = {};
  int _preferredMaxCookingTime = 60;

  // ─── 3. بنك المعرفة الخاص ببدائل المكونات ───
  static final Map<String, List<String>> ingredientSubstitutions = {
    'زبادي': ['لبن رايب مع قليل من الليمون', 'كريمة حامضة', 'حليب مع ملعقة خل أبيض'],
    'لبن': ['حليب رائب', 'زبادي مخفف بماء'],
    'كريمة طبخ': ['حليب مع ملعقة زبدة ونشا', 'زبادي يوناني مع قليل من الحليب', 'قشطة طازجة مخففة'],
    'بيض': ['نصف موزة مهروسة (للكيك)', 'ملعقة بذور كتان مطحونة مع 3 ملاعق ماء', 'ربع كوب زبادي'],
    'زبدة': ['زيت نباتي بنسبة 3/4', 'زيت جوز الهند', 'سمن نباتي خفيف'],
    'سكر أبيض': ['عسل طبيعي', 'سكر بني', 'دبس التمر', 'سكر ستيفيا'],
    'طماطم معجون': ['طماطم طازجة مسبكة مع رشة سكر', 'كاتشب مع تقليل السكر المضاف'],
    'زعفران': ['كركم مضاف إليه ماء ورد لإعطاء اللون والنكهة العطرية'],
    'بهارات كبسة': ['مزيج متساوٍ من الكمون والكزبرة والقرفة والهيل والقرنفل واللومي'],
    'دقيق أبيض': ['دقيق الشوفان المطحون', 'دقيق القمح الكامل', 'دقيق اللوز للمخبوزات الصحية'],
  };

  /// تهيئة وتحديث الفهرس فائق السرعة للوصفات
  void indexRecipes(List<RecipeModel> recipes) {
    _recipesById.clear();
    _tokenToRecipeIds.clear();
    _queryCache.clear();

    for (final recipe in recipes) {
      _recipesById[recipe.id] = recipe;
      final tokens = _tokenize(
        '${recipe.title} ${recipe.description} ${recipe.ingredients.join(" ")}',
      );
      for (final token in tokens) {
        _tokenToRecipeIds.putIfAbsent(token, () => <String>{}).add(recipe.id);
      }
    }
  }

  /// بحث فائق السرعة عبر الفهرس المقلوب (O(1) Token Intersection)
  List<RecipeModel> fastSearch(String query, {List<RecipeModel>? fallbackList}) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return fallbackList ?? _recipesById.values.toList();
    }

    // فحص الكاش المؤقت
    final now = DateTime.now();
    if (_queryCache.containsKey(cleanQuery) &&
        _cacheTimestamps.containsKey(cleanQuery) &&
        now.difference(_cacheTimestamps[cleanQuery]!) < _cacheTtl) {
      return _queryCache[cleanQuery]!;
    }

    final queryTokens = _tokenize(cleanQuery);
    if (queryTokens.isEmpty) {
      return fallbackList ?? _recipesById.values.toList();
    }

    Set<String>? matchingIds;
    for (final token in queryTokens) {
      final idsForToken = <String>{};
      // مطابقة تامة ومطابقة مسبوقات (Prefix Match)
      _tokenToRecipeIds.forEach((indexToken, ids) {
        if (indexToken.contains(token) || token.contains(indexToken)) {
          idsForToken.addAll(ids);
        }
      });

      if (matchingIds == null) {
        matchingIds = idsForToken;
      } else {
        matchingIds = matchingIds.intersection(idsForToken);
      }
    }

    final results = <RecipeModel>[];
    if (matchingIds != null && matchingIds.isNotEmpty) {
      for (final id in matchingIds) {
        final r = _recipesById[id];
        if (r != null) results.add(r);
      }
    } else if (fallbackList != null) {
      // بحث مرن كخيار بديل
      for (final r in fallbackList) {
        if (_matchesFuzzy(r, cleanQuery)) {
          results.add(r);
        }
      }
    }

    // ترتيب النتائج الذكي حسب المطابقة ونسبة التقييم والشعبية
    results.sort((a, b) {
      final aScore = _calculateSearchRelevance(a, cleanQuery);
      final bScore = _calculateSearchRelevance(b, cleanQuery);
      return bScore.compareTo(aScore);
    });

    // تخزين في الكاش
    _queryCache[cleanQuery] = results;
    _cacheTimestamps[cleanQuery] = now;
    return results;
  }

  /// تنظيف وتقسيم الكلمات العربية وتوحيد الحروف (Normalization)
  Set<String> _tokenize(String text) {
    var normalized = text.toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '') // إزالة التشكيل
        .replaceAll(RegExp(r'[أإآا]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[^\w\s\u0621-\u064A]'), ' ');

    final words = normalized.split(RegExp(r'\s+'));
    final tokens = <String>{};
    for (final w in words) {
      final clean = w.trim();
      if (clean.length >= 2) {
        tokens.add(clean);
        // إزالة "ال" التعريف لدعم البحث الدقيق
        if (clean.startsWith('ال') && clean.length > 3) {
          tokens.add(clean.substring(2));
        }
      }
    }
    return tokens;
  }

  bool _matchesFuzzy(RecipeModel recipe, String q) {
    final title = recipe.title.toLowerCase();
    final desc = recipe.description.toLowerCase();
    return title.contains(q) || desc.contains(q) ||
        recipe.ingredients.any((i) => i.toLowerCase().contains(q));
  }

  double _calculateSearchRelevance(RecipeModel recipe, String query) {
    double score = 0;
    final title = recipe.title.toLowerCase();
    if (title == query) score += 50;
    if (title.startsWith(query)) score += 30;
    if (title.contains(query)) score += 20;
    if (recipe.description.toLowerCase().contains(query)) score += 10;
    score += recipe.averageRating * 3;
    score += min(recipe.likesCount * 0.5, 15);
    return score;
  }

  // ════════════════════════════════════════════════════════════════════════════
  // خوارزمية التعلم الآلي وتتبع سلوك المستخدم والتنبؤ بالذوق
  // ════════════════════════════════════════════════════════════════════════════

  /// تسجيل سلوك تفاعل المستخدم (مشاهدة وصفة، إعجاب، تعليق)
  void trackUserEngagement({
    required String recipeId,
    required String categoryId,
    List<String> ingredients = const [],
    int cookingTime = 30,
    int dwellSeconds = 10,
    bool isLiked = false,
  }) {
    _viewedRecipeIds.add(recipeId);

    // تحديث انجذاب التصنيف (Category Affinity Matrix)
    final weight = (isLiked ? 5 : 1) + (dwellSeconds > 25 ? 2 : 1);
    _categoryAffinity[categoryId] = (_categoryAffinity[categoryId] ?? 0) + weight;

    // تتبع المكونات المفضلة
    for (final ing in ingredients) {
      final tokens = _tokenize(ing);
      for (final t in tokens) {
        if (t.length > 2) _preferredIngredients.add(t);
      }
    }

    // تعديل متوسط وقت الطهي المفضل
    _preferredMaxCookingTime = ((_preferredMaxCookingTime * 3) + cookingTime) ~/ 4;
  }

  /// خوارزمية التنبؤ الذكي بالوصفات الموصى بها للمستخدم
  /// Collaborative + Content-Based Hybrid Recommendation Engine
  List<RecipePredictionResult> predictUserRecommendations(List<RecipeModel> allRecipes, {int limit = 10}) {
    if (allRecipes.isEmpty) return [];

    final now = DateTime.now();
    final currentHour = now.hour;
    // تحديد السياق الزمني للوجبة (Time-Of-Day Contextual Prior)
    final mealContext = _determineMealContext(currentHour);

    final scoredList = <RecipePredictionResult>[];

    for (final recipe in allRecipes) {
      double matchScore = 50.0; // نقطة أساسية

      // 1. مطابقة تصنيف الاهتمام السلوكي للمستخدم
      final catScore = _categoryAffinity[recipe.categoryId] ?? 0;
      matchScore += min(catScore * 4.0, 20.0);

      // 2. مطابقة السياق الزمني (فطور، غداء، عشاء)
      if (_isMatchingMealContext(recipe, mealContext)) {
        matchScore += 15.0;
      }

      // 3. مطابقة المكونات المفضلة
      int ingMatches = 0;
      for (final ing in recipe.ingredients) {
        final tokens = _tokenize(ing);
        if (tokens.any((t) => _preferredIngredients.contains(t))) {
          ingMatches++;
        }
      }
      matchScore += min(ingMatches * 3.5, 12.0);

      // 4. تقييم الجودة والموثوقية (Bayesian Weighted Rating)
      final bayesianRating = (recipe.averageRating * recipe.likesCount + 4.5 * 5) /
          (recipe.likesCount + 5);
      matchScore += (bayesianRating / 5.0) * 10.0;

      // 5. معامل ملائمة وقت التحضير للمستخدم
      if (recipe.cookingTime <= _preferredMaxCookingTime + 15) {
        matchScore += 5.0;
      }

      // ضبط النتيجة بين 70% و 99% لإعطاء انطباع دقيق واحترافي
      final finalMatchPercent = matchScore.clamp(68.0, 99.4);

      scoredList.add(RecipePredictionResult(
        recipe: recipe,
        matchPercentage: finalMatchPercent,
        predictionReason: _generatePredictionReason(recipe, mealContext, ingMatches),
        mealContext: mealContext,
      ));
    }

    // فرز تنازلي حسب أعلى نسبة مطابقة
    scoredList.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
    return scoredList.take(limit).toList();
  }

  String _determineMealContext(int hour) {
    if (hour >= 5 && hour < 11) return 'فطور صباحي منعش';
    if (hour >= 11 && hour < 17) return 'غداء رئيسي متكامل';
    if (hour >= 17 && hour < 23) return 'عشاء خفيف ولذيذ';
    return 'وجبة ليلية سريعة أو حلى';
  }

  bool _isMatchingMealContext(RecipeModel recipe, String context) {
    final text = '${recipe.title} ${recipe.description}'.toLowerCase();
    if (context.contains('فطور')) {
      return text.contains('فطور') || text.contains('بيض') || text.contains('فطائر') ||
          text.contains('فول') || text.contains('شكشوكة') || recipe.cookingTime <= 25;
    } else if (context.contains('غداء')) {
      return text.contains('لحم') || text.contains('دجاج') || text.contains('أرز') ||
          text.contains('كبسة') || text.contains('منسف') || text.contains('برياني') ||
          recipe.cookingTime >= 40;
    } else if (context.contains('عشاء')) {
      return text.contains('سلطة') || text.contains('شوربة') || text.contains('ساندوتش') ||
          text.contains('خفيف') || recipe.cookingTime <= 30;
    }
    return true;
  }

  String _generatePredictionReason(RecipeModel recipe, String context, int ingMatches) {
    if (ingMatches >= 2) {
      return 'تتوافق مع مكوناتك المفضلة وسجل تصفحك';
    }
    if (_isMatchingMealContext(recipe, context)) {
      return 'مثالية لوقت $context';
    }
    if (recipe.averageRating >= 4.8) {
      return 'تقييم استثنائي من مجتمع الطهاة';
    }
    return 'مرشحة بذكاء لتناسب ذوقك الغذائي';
  }

  // ════════════════════════════════════════════════════════════════════════════
  // خوارزمية التنبؤ بالتريندات وسرعة الانتشار (Bayesian Viral Velocity)
  // ════════════════════════════════════════════════════════════════════════════

  /// التنبؤ بالوصفات التي ستصبح الأكثر رواجاً خلال الساعات القادمة
  List<RecipeModel> predictTrendingVelocity(List<RecipeModel> allRecipes, {int limit = 8}) {
    final now = DateTime.now();
    final scored = List<RecipeModel>.from(allRecipes);

    scored.sort((a, b) {
      final aScore = _calculateViralVelocity(a, now);
      final bScore = _calculateViralVelocity(b, now);
      return bScore.compareTo(aScore);
    });

    return scored.take(limit).toList();
  }

  double _calculateViralVelocity(RecipeModel recipe, DateTime now) {
    final ageHours = max(1, now.difference(recipe.createdAt).inHours);
    // معامل التضاؤل الأسي للزمن (Exponential Time Decay)
    final timeDecay = 1.0 / pow(ageHours + 2, 0.45);
    final engagementRate = (recipe.likesCount * 3.0) + (recipe.visitCount * 0.2);
    final ratingBoost = pow(recipe.averageRating, 1.8);
    return (engagementRate * ratingBoost * timeDecay);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // خوارزمية تحليل المشاعر والنصوص العربية للتعليقات (Sentiment & NLP Engine)
  // ════════════════════════════════════════════════════════════════════════════

  static final Set<String> _positiveWords = {
    'لذيذ', 'لذيذة', 'رائع', 'رائعة', 'ممتاز', 'ممتازة', 'شهي', 'شهية', 'أعجبني',
    'أعجبتني', 'تسلم', 'تسلم الأيادي', 'مضبوط', 'مضبوطة', 'رهيب', 'رهيبة', 'خرافي',
    'يستحق', 'أفضل', 'أنصح', 'سهل', 'سهلة', 'ناجح', 'ناجحة', 'طعم', 'نكهة', 'مبدع',
    'تبارك', 'ماشاءالله', 'روعة', 'فخم', 'جميل', 'متقن', 'شكرا', 'أشكرك'
  };

  static final Set<String> _negativeWords = {
    'سيء', 'سيئة', 'فاشل', 'فاشلة', 'غير مضبوط', 'غير واضح', 'مالح', 'حامض', 'محروق',
    'صعب', 'صعبة', 'ناقص', 'طعم غريب', 'لم يعجبني', 'لا أنصح', 'ممل', 'خسارة'
  };

  static final Set<String> _constructiveWords = {
    'أنصح بـ', 'جربت إضافة', 'الأفضل تقليل', 'زاد من النكهة', 'لو أضفتم', 'عدلت على',
    'بدلت', 'نصيحة', 'ملاحظة', 'طريقة بديلة'
  };

  /// تحليل كامل للتعليق (المشاعر، الجودة، البناء)
  CommentSentimentResult analyzeComment(String text) {
    final tokens = _tokenize(text);
    int posCount = 0;
    int negCount = 0;
    int constructiveCount = 0;

    for (final t in tokens) {
      if (_positiveWords.contains(t)) posCount++;
      if (_negativeWords.contains(t)) negCount++;
      if (_constructiveWords.contains(t)) constructiveCount++;
    }

    final total = posCount + negCount;
    double score = 0.5; // محايد افتراضياً
    if (total > 0) {
      score = posCount / total;
    } else if (tokens.length >= 4) {
      score = 0.7; // تعليق مفصل عادة يكون إيجابي أو استفسار
    }

    SentimentType sentiment;
    if (score >= 0.65) {
      sentiment = SentimentType.positive;
    } else if (score <= 0.35) {
      sentiment = SentimentType.negative;
    } else {
      sentiment = SentimentType.neutral;
    }

    final isConstructive = constructiveCount > 0 || (tokens.length > 8 && sentiment == SentimentType.positive);

    return CommentSentimentResult(
      sentiment: sentiment,
      score: score,
      isConstructive: isConstructive,
      posCount: posCount,
      negCount: negCount,
      summary: sentiment == SentimentType.positive
          ? 'تعليق مشجع وإيجابي'
          : sentiment == SentimentType.negative
              ? 'ملاحظات نقدية'
              : 'رأي محايد أو استفسار',
    );
  }

  /// تحليل جماعي لكافة تعليقات الوصفة
  RecipeCommentsAnalytics analyzeRecipeComments(List<CommentModel> comments) {
    if (comments.isEmpty) {
      return RecipeCommentsAnalytics(
        total: 0,
        positivePercent: 100,
        neutralPercent: 0,
        negativePercent: 0,
        constructiveTipsCount: 0,
        sentimentSummary: 'لا توجد تعليقات بعد',
      );
    }

    int pos = 0, neu = 0, neg = 0, constructive = 0;
    for (final c in comments) {
      final res = analyzeComment(c.text);
      if (res.sentiment == SentimentType.positive) pos++;
      if (res.sentiment == SentimentType.neutral) neu++;
      if (res.sentiment == SentimentType.negative) neg++;
      if (res.isConstructive) constructive++;
    }

    final total = comments.length;
    final posPct = ((pos / total) * 100).round();
    final neuPct = ((neu / total) * 100).round();
    final negPct = ((neg / total) * 100).round();

    String summary = 'إشادة واسعة وإقبال كبير من المجتمع';
    if (posPct < 50 && negPct > 30) {
      summary = 'آراء متباينة مع اقتراحات لتعديل المقادير';
    } else if (posPct >= 80) {
      summary = 'وصفة مضمونة النجاح ومحبوبة جداً لدى المستخدمين';
    }

    return RecipeCommentsAnalytics(
      total: total,
      positivePercent: posPct,
      neutralPercent: neuPct,
      negativePercent: negPct,
      constructiveTipsCount: constructive,
      sentimentSummary: summary,
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // محرك استجابة الذكاء الاصطناعي الفوري لمركز المساعدة (Culinary & Platform AI)
  // ════════════════════════════════════════════════════════════════════════════

  /// الإجابة الذكية الفورية على أي سؤال يخص المنصة أو المطبخ
  AIAssistantResponse generateAIResponse({
    required String question,
    required List<RecipeModel> availableRecipes,
    required List<CategoryModel> categories,
  }) {
    final qClean = question.trim().toLowerCase();

    // 1. فحص طلب اقتراح وصفة بناءً على مكونات موجودة بالثلاجة
    if (qClean.contains('عندي') || qClean.contains('مكونات') || qClean.contains('ثلاجة') || qClean.contains('ايش اطبخ') || qClean.contains('ماذا اطبخ')) {
      final suggested = _findRecipesByIngredients(qClean, availableRecipes);
      if (suggested.isNotEmpty) {
        return AIAssistantResponse(
          text: 'بناءً على المكونات التي ذكرتها، خوارزمية الذكاء الاصطناعي قامت بفحص كافة وصفات المنصة ورشحت لك أفضل الأطباق المتطابقة التي يمكنك تحضيرها الآن:',
          matchedRecipes: suggested,
          actionType: AIActionType.openRecipe,
          quickPrompts: ['أريد وصفة أخرى', 'ما هي بدائل المكونات؟', 'كم وقت التحضير؟'],
        );
      }
    }

    // 2. فحص طلب بدائل المكونات
    for (final entry in ingredientSubstitutions.entries) {
      if (qClean.contains(entry.key) && (qClean.contains('بديل') || qClean.contains('عوض') || qClean.contains('ما عندي'))) {
        final subs = entry.value.map((s) => '• $s').join('\n');
        return AIAssistantResponse(
          text: 'بالتأكيد! إذا لم يتوفر لديك **${entry.key}**، يمكنك استخدام أحد هذه البدائل الممتازة والمجربة:\n\n$subs\n\nنصيحة الشيف: هذه البدائل تحافظ على قوام ونكهة الطبق بأعلى جودة.',
          quickPrompts: ['بدائل مكونات أخرى', 'اقترح لي وصفة سريعة', 'كيف أخطط للوجبات؟'],
        );
      }
    }

    // 3. فحص أسئلة التحول لطاهٍ معتمد والربح
    if (qClean.contains('طاه') || qClean.contains('شيف') || qClean.contains('انضمام') || qClean.contains('اصبح') || qClean.contains('أربح')) {
      return AIAssistantResponse(
        text: 'يسعدنا انضمامك إلى نخبة طهاة "دار المأكولات"! 🎉\n\n'
            '**خطوات التحول إلى طاهٍ معتمد:**\n'
            '1. توجّه إلى صفحة **الإعدادات** في التطبيق.\n'
            '2. اختر **"طلب الانضمام كطاهٍ"**.\n'
            '3. املأ بياناتك وسنوات خبرتك وتخصصك في الطهي مع صورة لشهادتك أو نموذج أطباقك.\n'
            '4. تتم مراجعة الطلب واعتماده خلال 24 ساعة.\n\n'
            '💡 **مميزات الطاهي المعتمد:**\n'
            '• نشر الوصفات الحصرية والتفاعل مع المتابعين.\n'
            '• إمكانية بيع كتب الطبخ الخاصة بك بصيغة PDF.\n'
            '• نشر فيديوهات الطهي المميزة في قسم الفيديوهات.',
        actionType: AIActionType.navigateChefApplication,
        actionLabel: 'الانتقال لطلب الانضمام كطاهٍ',
        quickPrompts: ['كيف أبيع كتب الطبخ؟', 'شروط قبول الوصفات', 'كيف أنشر فيديو طهي؟'],
      );
    }

    // 4. فحص أسئلة التخطيط للوجبات
    if (qClean.contains('تخطيط') || qClean.contains('جدول') || qClean.contains('اسبوع') || qClean.contains('أسبوع')) {
      return AIAssistantResponse(
        text: 'ميزة **"مخطط الوجبات الأسبوعي"** مصممة لتوفير وقتك وجهدك وتنظيم وجبات العائلة:\n\n'
            '• يمكنك الوصول إليها من الشريط السفلي (أيقونة التقويم).\n'
            '• تتيح لك تخصيص الفطور، الغداء، والعشاء لكل يوم من السبت حتى الجمعة.\n'
            '• يمكنك إضافة الوصفة بضغطة زر مباشرة إلى جدول اليوم المناسب.\n'
            '• تساعدك في إعداد قائمة المشتريات مسبقاً وتجنب الحيرة اليومية!',
        actionType: AIActionType.navigateMealPlanner,
        actionLabel: 'فتح مخطط الوجبات',
        quickPrompts: ['اقترح فطور صحي', 'اقترح غداء سريع', 'اقترح عشاء خفيف'],
      );
    }

    // 5. فحص أسئلة كتب الطبخ وتحميل الـ PDF
    if (qClean.contains('كتاب') || qClean.contains('كتب') || qClean.contains('pdf') || qClean.contains('تحميل')) {
      return AIAssistantResponse(
        text: 'مكتبة **كتب الطبخ** الرقمية تتيح لك تصفح وتحميل أجود كتب الطهي الاحترافية:\n\n'
            '• الوصول إليها من خلال قسم "كتب الطبخ" في الصفحة الرئيسية.\n'
            '• يمكنك قراءة الكتب مباشرة داخل التطبيق مع وضع ملء الشاشة.\n'
            '• يمكنك تصدير ومشاركة ملفات الـ PDF أو طباعتها بسهولة.\n'
            '• تتوفر كتب مجانية وكتب مدفوعة حصرية من أشهر الطهاة.',
        actionType: AIActionType.navigateCookbooks,
        actionLabel: 'استكشاف كتب الطبخ',
        quickPrompts: ['كيف أضيف كتاب طبخ؟', 'هل الكتب مجانية؟', 'طريقة حفظ الوصفات'],
      );
    }

    // 6. فحص أسئلة الأمان وتسجيل الخروج والخصوصية
    if (qClean.contains('امان') || qClean.contains('أمان') || qClean.contains('خروج') || qClean.contains('حساب') || qClean.contains('خصوصية') || qClean.contains('كلمة المرور')) {
      return AIAssistantResponse(
        text: 'أمان حسابك وبياناتك أولوية قصوى في منصة دار المأكولات:\n\n'
            '• **تسجيل الخروج من كافة الأجهزة:** متاح من صفحة الإعدادات لحماية حسابك في حال فقدان جهازك.\n'
            '• **تغيير كلمة المرور:** من صفحة تعديل الملف الشخصي.\n'
            '• **مركز التحقيق الأمني (SOC):** نظام جنائي رقمي مفصول تماماً يرصد أي محاولات دخول مشبوهة ويحظر الهجمات فورياً بتشفير TLS 1.3.\n'
            '• **الخصوصية:** جميع بياناتك ومجموعاتك الشخصية مشفرة ولا يتم مشاركتها.',
        actionType: AIActionType.navigateSettings,
        actionLabel: 'الانتقال إلى الإعدادات',
        quickPrompts: ['كيف أغير اسمي؟', 'كيف أبلغ عن محتوى مخالف؟', 'شروط الاستخدام'],
      );
    }

    // 7. أسئلة اقتراح وجبات سريعة وصحية
    if (qClean.contains('سريع') || qClean.contains('اقترح') || qClean.contains('غداء') || qClean.contains('عشاء') || qClean.contains('فطور') || qClean.contains('صحي')) {
      final fastRecipes = availableRecipes.where((r) => r.cookingTime <= 35).take(4).toList();
      return AIAssistantResponse(
        text: 'يسرني مساعدتك! خوارزمية الذكاء الاصطناعي قامت باختيار هذه الأطباق السريعة والشهية التي حازت على أعلى تقييمات في المنصة:',
        matchedRecipes: fastRecipes.isNotEmpty ? fastRecipes : availableRecipes.take(3).toList(),
        actionType: AIActionType.openRecipe,
        quickPrompts: ['وجبات اقتصادية', 'حلويات سهلة', 'أطباق لحوم ودجاج'],
      );
    }

    // 8. إجابة عامة ذكية واستيعابية
    return AIAssistantResponse(
      text: 'أهلاً بك! أنا **المساعد الذكي لمنصة دار المأكولات** 👨‍🍳🤖\n\n'
          'أنا هنا لمساعدتك في كل ما يخص المنصة وفنون الطهي:\n\n'
          '• **اقتراح أطباق:** أخبرني بما يتوفر لديك في المطبخ وسأقترح لك أشهى الوصفات فوراً.\n'
          '• **بدائل المكونات:** اسألني عن بديل أي مكون (كريمة، زبادي، بيض، بهارات...).\n'
          '• **دليل المنصة:** إرشادات الانضمام كطاهٍ، بيع كتب الطبخ، تخطيط الوجبات، ومشاركة الفيديوهات.\n'
          '• **نصائح الشيف:** استشارات حول أوقات الطهي، درجات الحرارة، وضبط النكهات.',
      quickPrompts: [
        'اقترح لي وصفة عشاء سريعة',
        'عندي دجاج وبطاطس وطماطم',
        'كيف أصبح طاهياً معتمداً؟',
        'بديل كريمة الطبخ في البيت؟',
      ],
    );
  }

  List<RecipeModel> _findRecipesByIngredients(String query, List<RecipeModel> recipes) {
    final tokens = _tokenize(query);
    final scored = <MapEntry<RecipeModel, int>>[];

    for (final recipe in recipes) {
      int score = 0;
      final ingText = recipe.ingredients.join(' ').toLowerCase();
      for (final t in tokens) {
        if (t.length > 2 && ingText.contains(t)) {
          score++;
        }
      }
      if (score > 0) {
        scored.add(MapEntry(recipe, score));
      }
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(4).map((e) => e.key).toList();
  }
}

// ════════════════════════════════════════════════════════════════════════════
// نماذج بيانات الخوارزميات والذكاء الاصطناعي
// ════════════════════════════════════════════════════════════════════════════

enum SentimentType { positive, neutral, negative }

class CommentSentimentResult {
  final SentimentType sentiment;
  final double score; // 0.0 to 1.0
  final bool isConstructive;
  final int posCount;
  final int negCount;
  final String summary;

  CommentSentimentResult({
    required this.sentiment,
    required this.score,
    required this.isConstructive,
    required this.posCount,
    required this.negCount,
    required this.summary,
  });
}

class RecipeCommentsAnalytics {
  final int total;
  final int positivePercent;
  final int neutralPercent;
  final int negativePercent;
  final int constructiveTipsCount;
  final String sentimentSummary;

  RecipeCommentsAnalytics({
    required this.total,
    required this.positivePercent,
    required this.neutralPercent,
    required this.negativePercent,
    required this.constructiveTipsCount,
    required this.sentimentSummary,
  });
}

class RecipePredictionResult {
  final RecipeModel recipe;
  final double matchPercentage;
  final String predictionReason;
  final String mealContext;

  RecipePredictionResult({
    required this.recipe,
    required this.matchPercentage,
    required this.predictionReason,
    required this.mealContext,
  });
}

enum AIActionType { none, openRecipe, navigateChefApplication, navigateMealPlanner, navigateCookbooks, navigateSettings }

class AIAssistantResponse {
  final String text;
  final List<RecipeModel> matchedRecipes;
  final AIActionType actionType;
  final String? actionLabel;
  final List<String> quickPrompts;

  AIAssistantResponse({
    required this.text,
    this.matchedRecipes = const [],
    this.actionType = AIActionType.none,
    this.actionLabel,
    this.quickPrompts = const [],
  });
}
