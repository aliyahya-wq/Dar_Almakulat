import '../models/recipe.dart';
import '../models/category.dart';
import '../models/comment.dart';
import '../models/report.dart';
import '../models/activity_log.dart';

class RecipeService {
  static final List<RecipeModel> _recipes = [
    RecipeModel(
      id: 'recipe_001',
      title: 'كبسة لحم',
      description:
          'كبسة لحم بالهيل والقرفة من أشهى الأطباق الخليجية الأصيلة، لحم طري مع أرز بسمتي معطر بالهيل والقرفة والزعفران',
      chefId: 'chef_001',
      categoryId: 'cat_001',
      ingredients: [
        '1 كيلو لحم غنم مقطّع',
        '3 أكواب أرز بسمتي',
        '2 بصلة متوسطة مقطعة شرائح',
        '4 فصوص ثوم',
        '2 حبة طماطم مقطعة مكعبات',
        '1 ملعقة كبيرة بهارات كبسة',
        '3 عيدان هيل',
        '2 عود قرفة',
        '1 ملعقة صغيرة زعفران منقوع في ماء دافئ',
        'ملح وفلفل أسود حسب الرغبة',
        '4 أكواب مرق لحم',
        '3 ملاعق كبيرة زيت نباتي',
      ],
      steps: [
        'يُسلق اللحم في قدر مع البصل والثوم والهيل والقرفة حتى ينضج تمامًا',
        'يُصفى المرق ويُحفظ لطبخ الأرز',
        'يُقلي البصل في الزيت حتى يذبل ويتحمر',
        'يُضاف اللحم ويُقلب حتى يتحمر قليلاً',
        'تُضاف الطماطم والبهارات والملح ويُقلب جيداً',
        'يُضاف المرق ويُترك على نار عالية حتى يغلي',
        'يُضاف الأرز المنقول والمغسول والماء',
        'تُخفَّ النار ويُغطّى القدر لمدة 25 دقيقة حتى ينضج الأرز',
        'يُقدَّم اللحم فوق الأرز ويُزيَّن بالبصل المقلي والزبادي',
      ],
      cookingTime: 90,
      servings: 8,
      averageRating: 4.7,
      likedByUserIds: ['user_001', 'user_002', 'user_003'],
      visitCount: 342,
      createdAt: DateTime(2024, 6, 1),
    ),
    RecipeModel(
      id: 'recipe_002',
      title: 'منسف أردني',
      description:
          'المنسف الأردني الأصيل بأوراق الكركبري الطازج ولحم الخروف الطري، طبق تقليدي يُقدَّم في المناسبات الكبيرة والأعياد',
      chefId: 'chef_002',
      categoryId: 'cat_001',
      ingredients: [
        '1.5 كيلو لحم خروف مقطّع',
        '1 كيلو لبنجام (لبن عيران)',
        '1 كيلو أوراق كركبر طازجة',
        '500 جرام أرز بسمتي',
        '4 حبات بطاطا متوسطة مقطعة أنصاف',
        '2 بصلة كبيرة مقطعة شرائح',
        '6 فصوص ثوم',
        '1 ملعقة كبيرة بهارات منسف',
        '1 ملعقة صغيرة هيل ناعم',
        'ملح حسب الرغبة',
        '4 أكواب ماء',
      ],
      steps: [
        'يُسلق اللحم مع البصل والثوم والهيل والملح في قدر كبير حتى ينضج',
        'تُضاف أوراق الكركبري لمرق اللحم وتُترك لمدة 15 دقيقة',
        'تُضاف البطاطا وتُكمل الطبخ حتى تنضج',
        'يُضاف اللبنجام ويُحرّك باستمرار على نار هادئة لمدة 20 دقيقة',
        'في طبق التقديم، يُقدَّم الأرز في الأسفل',
        'يُوضع اللحم فوق الأرز',
        'يُسكب المرق واللبنجام فوق الطبق',
        'يُقدَّم المنسف ساخنًا مع السكر أو العسل حسب الرغبة',
      ],
      cookingTime: 120,
      servings: 10,
      averageRating: 4.9,
      likedByUserIds: ['user_001', 'user_003'],
      visitCount: 521,
      createdAt: DateTime(2024, 6, 10),
    ),
    RecipeModel(
      id: 'recipe_003',
      title: 'فلافل домашняя',
      description:
          'فلافل حُضرية مقرمشة من الخارج وطرية من الداخل، مصنوعة من الحمص المُنقوع والمطحون مع البقدونس والكزبرة والبهارات العربية',
      chefId: 'chef_004',
      categoryId: 'cat_003',
      ingredients: [
        'كوبين حمص مجفف منقوع طوال الليل',
        '1 بصلة كبيرة مقطعة',
        '4 فصوص ثوم',
        '1 كوب بقدونس طازج',
        '1/2 كوب كزبرة طازجة',
        '1 ملعقة كبيرة كمون',
        '1 ملعقة صغيرة كزبرة ناعمة',
        '1/2 ملعقة صغيرة فلفل حار',
        'ملح وفلفل أسود',
        '1 ملعقة صغيرة بيكربونات الصوديوم',
        'زيت للقلي',
      ],
      steps: [
        'يُصفى الحمص المُنقوع ويجفف جيداً',
        'يُوضع الحمص في الخلاط الكهربائي مع البصل والثوم والبقدونس والكزبرة',
        'يُخفق حتى يصبح القوام ناعماً تقريباً',
        'تُضاف التوابل والملح والبيكربونات ويُقلب جيداً',
        'يُغطّى الخليط ويُبرّد في الثلاجة لمدة ساعة',
        'تُشكل الخليط إلى كرات مسطحة أو أقراص',
        'يُقلي في زيت ساخن غزير حتى يصبح ذهبياً ومقرمشاً',
        'تُقدَّم مع الطحينة والسلطة والخيار والطماطم',
      ],
      cookingTime: 45,
      servings: 6,
      averageRating: 4.5,
      likedByUserIds: ['user_002'],
      visitCount: 189,
      createdAt: DateTime(2024, 7, 1),
    ),
    RecipeModel(
      id: 'recipe_004',
      title: 'كبسة دجاج',
      description:
          'كبسة دجاج بالهيل والزعفران، دجاج كامل مشوي مع أرز بسمتي معطر بالهيل والمكسرات والزبيب',
      chefId: 'chef_001',
      categoryId: 'cat_001',
      ingredients: [
        '1 دجاجة كاملة (حوالي 1.5 كيلو)',
        '2.5 أكواب أرز بسمتي',
        '2 بصلة كبيرة مقطعة شرائح',
        '4 فصوص ثوم',
        '1 ملعقة كبيرة بهارات دجاج',
        '3 عيدان هيل',
        '1 ملعقة صغيرة زعفران منقوع',
        '2 ملاعق كبيرة زبيب',
        '2 ملاعق كبيرة لوز مقشر ومحمّص',
        '4 أكواب مرق دجاج',
        '3 ملاعق كبيرة زيت',
        'ملح وفلفل',
      ],
      steps: [
        'يُتبل الدجاج بالبهارات والملح والثوم ويدخل الفرن حتى ينضج ويتحمر',
        'يُقلي البصل في الزيت حتى يذبل ويتحمر',
        'يُضاف الأرز ويُقلّب مع البصل لمدة دقيقتين',
        'تُضاف مرق الدجاج والهيل والزعفران والملح',
        'تُخفَّ النار ويُغطّى حتى ينضج الأرز',
        'تُقدَّم الكبسة في صحن كبير مع الدجاج المشوي فوقها',
        'تُزيَّن بالزبيب واللوز المحمّص',
      ],
      cookingTime: 75,
      servings: 6,
      averageRating: 4.6,
      likedByUserIds: ['user_001', 'user_002', 'user_003'],
      visitCount: 278,
      createdAt: DateTime(2024, 7, 15),
    ),
    RecipeModel(
      id: 'recipe_005',
      title: 'هريس',
      description:
          'هريس لحم بالقمح الكامل، طبق تراثي عربي قديم يُحضَّر في رمضان والمآذن، حبوب قمح مطحونة مع لحم مطهو ببطء',
      chefId: 'chef_002',
      categoryId: 'cat_001',
      ingredients: [
        '500 جرام قمح كامل منقوع طوال الليل',
        '750 جرام لحم غنم بالعظم',
        '1 بصلة كبيرة',
        '3 فصوص ثوم',
        '1 ملعقة كبيرة قرفة ناعمة',
        '1 ملعقة صغيرة هيل',
        'ملح وفلفل',
        '1/2 كوب سمن',
        '2 لتر ماء',
      ],
      steps: [
        'يُسلق القمح في قدر كبير مع الماء على نار هادئة لمدة 3 ساعات',
        'يُسلق اللحم في قدر منفصل مع البصل والثوم والهيل والقرفة',
        'يُصفى اللحم ويُهرس جيداً',
        'يُضاف اللحم المهروس للقمح ويُحرّك باستمرار',
        'يُطبخ على نار هادئة لمدة ساعة أخرى مع التحريك المستمر',
        'يُضاف السمن ويُحرّك حتى يتجانس الخليط',
        'يُقدَّم الهريس مع السمن والقرفة والسكر حسب الرغبة',
      ],
      cookingTime: 240,
      servings: 8,
      averageRating: 4.3,
      likedByUserIds: ['user_001'],
      visitCount: 156,
      createdAt: DateTime(2024, 8, 1),
    ),
    RecipeModel(
      id: 'recipe_006',
      title: 'معكرونة بالجبنة',
      description:
          'معكرونة بالجبنة الكريمية الشهية مع صوص البشاميل، وجبة سريعة ولذيذة يحبها الأطفال والكبار',
      chefId: 'chef_003',
      categoryId: 'cat_001',
      ingredients: [
        '500 جرام معكرونة شكل أنبوب',
        '2 كوب جبنة شيدر مبشورة',
        '1 كوب جبنة موزاريلا مبشورة',
        '1 كوب كريم طبخ',
        '2 ملعقة كبيرة زبدة',
        '2 ملعقة كبيرة دقيق',
        '1.5 كوب حليب',
        'ملح وفلفل',
        'رشة جوزة الطيب',
        '1/2 كوب بقسماط محمّص',
      ],
      steps: [
        'تُسلق المعكرونة في ماء مملح حتى تنضج قليلاً ثم تُصفى',
        'في مقلاة على النار تُذوّب الزبدة وتُضاف الدقيق ويُقلب لمدة دقيقة',
        'يُضاف الحليب تدريجياً مع التحريك المستمر لتجنب التكتّل',
        'تُضاف الكريمة والجبنة الشيدر ويُحرّك حتى يذوب كل الجبن',
        'يُضاف الملح والفلفل وجوزة الطيب',
        'تُخلط المعكرونة مع صوص الجبن',
        'تُوضع في صينية وتُرش بالجبنة الموزاريلا والبقسماط',
        'تُدخل الفرن على حرارة 180 درجة لمدة 20 دقيقة حتى تتكرمل',
      ],
      cookingTime: 40,
      servings: 4,
      averageRating: 4.4,
      likedByUserIds: ['user_002', 'user_003'],
      visitCount: 234,
      createdAt: DateTime(2024, 8, 15),
    ),
    RecipeModel(
      id: 'recipe_007',
      title: 'فتوش شامي',
      description:
          'سلطة فتوش شامية طازجة بخبز الصاج المقرمش والطماطم والخيار والبقدونس وصلصة الرمان الحامضة',
      chefId: 'chef_004',
      categoryId: 'cat_006',
      ingredients: [
        '1 رأس خس مفروم',
        '3 حبات طماطم مقطعة مكعبات',
        '2 حبة خيار مقطعة مكعبات',
        '1 بصلة حمراء مقطعة شرائح',
        '1 كوب بقدونس طازج مفروم',
        '1/2 كوب نعناع طازج',
        '4 حبات خيار مخلي مقطعة أنصاف',
        '2 قطعة خبز صاج محمّص ومكسور',
        '3 ملاعق كبيرة عصير رمان',
        '2 ملاعق كبيرة زيت زيتون',
        '1 ملعقة كبيرة سماق',
        'ملح حسب الرغبة',
      ],
      steps: [
        'تُخلط جميع الخضروات في وعاء كبير: الخس والطماطم والخيار والبصل',
        'تُضاف البقدونس والنعناع وخيار المخلي',
        'يُحضّر التتبيلة: عصير الرمان مع الزيت والملح',
        'يُسكب التتبيلة فوق السلطة ويُقلّب جيداً',
        'يُضاف خبز الصاج المحمّص والكسور',
        'تُرش بالسماق وتُقدَّم فوراً',
      ],
      cookingTime: 15,
      servings: 4,
      averageRating: 4.2,
      likedByUserIds: ['user_001', 'user_002'],
      visitCount: 167,
      createdAt: DateTime(2024, 9, 1),
    ),
    RecipeModel(
      id: 'recipe_008',
      title: 'كنافة نابلسية',
      description:
          'كنافة نابلسية بالجبنة الطازجة مع شيرة القطر، حلوى فلسطينية شهيرة تُقدَّم في رمضان والمناسبات',
      chefId: 'chef_004',
      categoryId: 'cat_002',
      ingredients: [
        '500 جرام عجينة كنافة ناعمة',
        '200 جرام زبدة ذائبة',
        '500 جرام جبنة نابلسية أو جبنة بيضاء طازجة',
        '1 كوب قشطة',
        '1 ملعقة صغيرة ماء الزهر',
        '2 كوب سكر للشيرة',
        '1.5 كوب ماء للشيرة',
        '1 ملعقة عصير ليمون للشيرة',
        'مكسرات للتزيين',
      ],
      steps: [
        'تُفرك عجينة الكنافة بالزبدة حتى تتشرب جيداً',
        'تُفرد نصف الكمية في صينية مدهونة بالزبدة',
        'تُرتب الجبنة فوق العجينة بالتساوي',
        'تُضاف القشطة وماء الزهر فوق الجبنة',
        'تُغطّى ببقية عجينة الكنافة وتُضغط قليلاً',
        'تُدخل الفرن على حرارة 180 درجة حتى تحمر وتنضج',
        'تُخرج وتُقدَّم ساخنة مع الشيرة والمكسرات',
      ],
      cookingTime: 50,
      servings: 8,
      averageRating: 4.8,
      likedByUserIds: ['user_001', 'user_002', 'user_003'],
      visitCount: 412,
      createdAt: DateTime(2024, 9, 15),
    ),
  ];

  static final List<CategoryModel> _categories = [
    CategoryModel(
      id: 'cat_001',
      name: 'الأطباق الرئيسية',
      description: 'أشهر الأطباق الرئيسية العربية والخليجية والشرقية',
      icon: 'main_dish',
      createdAt: DateTime(2024, 1, 1),
    ),
    CategoryModel(
      id: 'cat_002',
      name: 'الحلويات',
      description: 'حلويات عربية تقليدية وعصرية ولذيذة',
      icon: 'dessert',
      createdAt: DateTime(2024, 1, 1),
    ),
    CategoryModel(
      id: 'cat_003',
      name: 'المقبلات',
      description: 'مقبلات وسناكات شهية ومتنوعة',
      icon: 'appetizer',
      createdAt: DateTime(2024, 1, 1),
    ),
    CategoryModel(
      id: 'cat_004',
      name: 'الشوربات',
      description: 'شوربات ساخنة وباردة مغذية ولذيذة',
      icon: 'soup',
      createdAt: DateTime(2024, 1, 1),
    ),
    CategoryModel(
      id: 'cat_005',
      name: 'المشروبات',
      description: 'مشروبات منعشة ومشروبات ساخنة تقليدية',
      icon: 'drink',
      createdAt: DateTime(2024, 1, 1),
    ),
    CategoryModel(
      id: 'cat_006',
      name: 'السلط',
      description: 'سلطات طازجة ومتنوعة من المطبخ العربي',
      icon: 'salad',
      createdAt: DateTime(2024, 1, 1),
    ),
  ];

  static final List<CommentModel> _comments = [
    CommentModel(
      id: 'comment_001',
      recipeId: 'recipe_001',
      userId: 'user_001',
      text: 'وصفة رائعة! جربتها وكانت لذيذة جداً، شكراً أم أحمد',
      replies: [
        ReplyModel(
          id: 'reply_001',
          userId: 'chef_001',
          text: 'العفو يا محمد، سعيدة إن عجبتك! جرّب تزيد الهيل شوي للطعم أكثر',
        ),
      ],
      createdAt: DateTime(2024, 6, 5),
    ),
    CommentModel(
      id: 'comment_002',
      recipeId: 'recipe_001',
      userId: 'user_003',
      text: 'أفضل كبسة جربتها في حياتي! الطعم أصيل 100%',
      replies: [],
      createdAt: DateTime(2024, 6, 8),
    ),
    CommentModel(
      id: 'comment_003',
      recipeId: 'recipe_002',
      userId: 'user_002',
      text: 'المنسف وصّلني ذكريات الطفولة عند جدتي، الله يرحمها',
      replies: [
        ReplyModel(
          id: 'reply_002',
          userId: 'chef_002',
          text: 'الله يرحمها يا سارة، المنسف فعلاً طبق فيه ذكريات كتير حلوة',
        ),
        ReplyModel(
          id: 'reply_003',
          userId: 'user_001',
          text: 'يا سلام عليكِ يا سارة، والله كلام جميل',
        ),
      ],
      createdAt: DateTime(2024, 6, 15),
    ),
    CommentModel(
      id: 'comment_004',
      recipeId: 'recipe_003',
      userId: 'user_001',
      text: 'الفلافل طلعت مقرمشة وطعمها أحلى من الجاهز! شكراً أبو مازن',
      replies: [],
      createdAt: DateTime(2024, 7, 5),
    ),
    CommentModel(
      id: 'comment_005',
      recipeId: 'recipe_006',
      userId: 'user_003',
      text: 'أطفالي أكلوا وطلبوا كمان! وصفة سهلة وسريعة ومغذية',
      replies: [
        ReplyModel(
          id: 'reply_004',
          userId: 'chef_003',
          text: 'الحمد لله إن عجبتهم! جرّب المرة الجاية تضيفي صلصة طماطم',
        ),
      ],
      createdAt: DateTime(2024, 8, 20),
    ),
    CommentModel(
      id: 'comment_006',
      recipeId: 'recipe_008',
      userId: 'user_002',
      text: 'الكنافة طلعت ذايبة ولذيذة جداً، الشيرة كانت مثالية',
      replies: [
        ReplyModel(
          id: 'reply_005',
          userId: 'chef_004',
          text: 'أهلاً يا سارة! السر في أن تكون الشيرة بحرارة الغرفة عند الصب',
        ),
      ],
      createdAt: DateTime(2024, 9, 20),
    ),
  ];

  static final List<Map<String, dynamic>> _ratings = [
    {'recipeId': 'recipe_001', 'userId': 'user_001', 'rating': 5.0},
    {'recipeId': 'recipe_001', 'userId': 'user_002', 'rating': 4.5},
    {'recipeId': 'recipe_001', 'userId': 'user_003', 'rating': 4.5},
    {'recipeId': 'recipe_002', 'userId': 'user_001', 'rating': 5.0},
    {'recipeId': 'recipe_002', 'userId': 'user_003', 'rating': 4.8},
    {'recipeId': 'recipe_003', 'userId': 'user_002', 'rating': 4.5},
    {'recipeId': 'recipe_004', 'userId': 'user_001', 'rating': 5.0},
    {'recipeId': 'recipe_004', 'userId': 'user_002', 'rating': 4.2},
    {'recipeId': 'recipe_004', 'userId': 'user_003', 'rating': 4.6},
    {'recipeId': 'recipe_006', 'userId': 'user_002', 'rating': 4.5},
    {'recipeId': 'recipe_006', 'userId': 'user_003', 'rating': 4.3},
    {'recipeId': 'recipe_008', 'userId': 'user_001', 'rating': 5.0},
    {'recipeId': 'recipe_008', 'userId': 'user_002', 'rating': 4.7},
    {'recipeId': 'recipe_008', 'userId': 'user_003', 'rating': 4.8},
  ];

  static final List<ReportModel> _reports = [
    ReportModel(
      id: 'report_001',
      reporterId: 'user_002',
      target: ReportTarget.comment,
      targetId: 'comment_004',
      reason: 'محتوى غير لائق',
      description: 'التعليق يحتوي على ألفاظ غير مناسبة',
      status: ReportStatus.pending,
      createdAt: DateTime(2024, 7, 10),
    ),
    ReportModel(
      id: 'report_002',
      reporterId: 'user_001',
      target: ReportTarget.recipe,
      targetId: 'recipe_005',
      reason: 'وصفة غير دقيقة',
      description: 'المقادير غير صحيحة في بعض الخطوات',
      status: ReportStatus.resolved,
      createdAt: DateTime(2024, 8, 5),
      resolvedAt: DateTime(2024, 8, 6),
    ),
  ];

  static final List<ActivityLogModel> _activityLogs = [
    ActivityLogModel(
      id: 'log_001',
      userId: 'chef_001',
      action: 'add_recipe',
      targetId: 'recipe_001',
      targetType: 'recipe',
      details: 'أضافة وصفة كبسة لحم',
      createdAt: DateTime(2024, 6, 1),
    ),
    ActivityLogModel(
      id: 'log_002',
      userId: 'chef_002',
      action: 'add_recipe',
      targetId: 'recipe_002',
      targetType: 'recipe',
      details: 'أضافة وصفة منسف أردني',
      createdAt: DateTime(2024, 6, 10),
    ),
    ActivityLogModel(
      id: 'log_003',
      userId: 'user_001',
      action: 'like_recipe',
      targetId: 'recipe_001',
      targetType: 'recipe',
      details: 'أعجب محمد بوصفة كبسة لحم',
      createdAt: DateTime(2024, 6, 12),
    ),
    ActivityLogModel(
      id: 'log_004',
      userId: 'user_002',
      action: 'comment',
      targetId: 'recipe_002',
      targetType: 'comment',
      details: 'علقت سارة على وصفة المنسف',
      createdAt: DateTime(2024, 6, 15),
    ),
    ActivityLogModel(
      id: 'log_005',
      userId: 'user_001',
      action: 'follow',
      targetId: 'chef_002',
      targetType: 'user',
      details: 'محمد تبع الشيف خالد',
      createdAt: DateTime(2024, 6, 16),
    ),
    ActivityLogModel(
      id: 'log_006',
      userId: 'admin_001',
      action: 'update_profile',
      targetId: 'user_004',
      targetType: 'user',
      details: 'تم حظر مستخدم بسبب محتوى غير لائق',
      createdAt: DateTime(2024, 7, 1),
    ),
    ActivityLogModel(
      id: 'log_007',
      userId: 'chef_004',
      action: 'add_recipe',
      targetId: 'recipe_008',
      targetType: 'recipe',
      details: 'أضافة أبو مازن وصفة كنافة نابلسية',
      createdAt: DateTime(2024, 9, 15),
    ),
  ];

  static final List<Map<String, dynamic>> _visits = [
    {'recipeId': 'recipe_001', 'date': '2024-06-01', 'count': 12},
    {'recipeId': 'recipe_001', 'date': '2024-06-02', 'count': 18},
    {'recipeId': 'recipe_001', 'date': '2024-06-03', 'count': 25},
    {'recipeId': 'recipe_002', 'date': '2024-06-10', 'count': 30},
    {'recipeId': 'recipe_002', 'date': '2024-06-11', 'count': 42},
    {'recipeId': 'recipe_002', 'date': '2024-06-12', 'count': 38},
    {'recipeId': 'recipe_003', 'date': '2024-07-01', 'count': 15},
    {'recipeId': 'recipe_003', 'date': '2024-07-02', 'count': 22},
    {'recipeId': 'recipe_004', 'date': '2024-07-15', 'count': 28},
    {'recipeId': 'recipe_004', 'date': '2024-07-16', 'count': 35},
    {'recipeId': 'recipe_006', 'date': '2024-08-15', 'count': 20},
    {'recipeId': 'recipe_006', 'date': '2024-08-16', 'count': 27},
    {'recipeId': 'recipe_008', 'date': '2024-09-15', 'count': 45},
    {'recipeId': 'recipe_008', 'date': '2024-09-16', 'count': 52},
    {'recipeId': 'recipe_008', 'date': '2024-09-17', 'count': 38},
  ];

  // ──── Recipes CRUD ────

  static RecipeModel addRecipe(RecipeModel recipe) {
    _recipes.add(recipe);
    return recipe;
  }

  static RecipeModel updateRecipe(RecipeModel recipe) {
    final index = _recipes.indexWhere((r) => r.id == recipe.id);
    if (index == -1) throw Exception('الوصفة غير موجودة');
    recipe.updatedAt = DateTime.now();
    _recipes[index] = recipe;
    return recipe;
  }

  static bool deleteRecipe(String id) {
    final index = _recipes.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    _recipes[index].isDeleted = true;
    _recipes[index].updatedAt = DateTime.now();
    return true;
  }

  // ──── Getters ────

  static List<RecipeModel> getRecipes() {
    return _recipes.where((r) => !r.isDeleted && r.isApproved).toList();
  }

  static List<RecipeModel> getRecipesByCategory(String categoryId) {
    return _recipes
        .where(
            (r) => !r.isDeleted && r.isApproved && r.categoryId == categoryId)
        .toList();
  }

  static RecipeModel? getRecipeById(String id) {
    try {
      return _recipes.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<RecipeModel> searchRecipes(String query) {
    final q = query.toLowerCase();
    return _recipes.where((r) {
      if (r.isDeleted || !r.isApproved) return false;
      final matchTitle = r.title.toLowerCase().contains(q);
      final matchDesc = r.description.toLowerCase().contains(q);
      final matchIngredients =
          r.ingredients.any((i) => i.toLowerCase().contains(q));
      return matchTitle || matchDesc || matchIngredients;
    }).toList();
  }

  static List<RecipeModel> getRecipesByChef(String chefId) {
    return _recipes.where((r) => !r.isDeleted && r.chefId == chefId).toList();
  }

  // ──── Likes ────

  static void likeRecipe(String recipeId, String userId) {
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index == -1) throw Exception('الوصفة غير موجودة');
    if (!_recipes[index].likedByUserIds.contains(userId)) {
      _recipes[index].likedByUserIds.add(userId);
    }
  }

  static void unlikeRecipe(String recipeId, String userId) {
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index == -1) throw Exception('الوصفة غير موجودة');
    _recipes[index].likedByUserIds.remove(userId);
  }

  // ──── Comments ────

  static CommentModel addComment(CommentModel comment) {
    _comments.add(comment);
    return comment;
  }

  static bool deleteComment(String id) {
    final index = _comments.indexWhere((c) => c.id == id);
    if (index == -1) return false;
    _comments.removeAt(index);
    return true;
  }

  static List<CommentModel> getCommentsByRecipe(String recipeId) {
    return _comments.where((c) => c.recipeId == recipeId).toList();
  }

  // ──── Replies ────

  static void addReply(String commentId, ReplyModel reply) {
    final index = _comments.indexWhere((c) => c.id == commentId);
    if (index == -1) throw Exception('التعليق غير موجود');
    _comments[index].replies.add(reply);
  }

  static bool deleteReply(String commentId, String replyId) {
    final commentIndex = _comments.indexWhere((c) => c.id == commentId);
    if (commentIndex == -1) return false;
    final replyIndex = _comments[commentIndex]
        .replies
        .indexWhere((r) => r.id == replyId);
    if (replyIndex == -1) return false;
    _comments[commentIndex].replies.removeAt(replyIndex);
    return true;
  }

  // ──── Ratings ────

  static void rateRecipe(String recipeId, double rating) {
    final recipeIndex = _recipes.indexWhere((r) => r.id == recipeId);
    if (recipeIndex == -1) throw Exception('الوصفة غير موجودة');

    final recipeRatings =
        _ratings.where((r) => r['recipeId'] == recipeId).toList();
    if (recipeRatings.isEmpty) {
      _recipes[recipeIndex].averageRating = rating;
    } else {
      final totalRating = recipeRatings.fold<double>(
              0, (sum, r) => sum + (r['rating'] as double)) +
          rating;
      _recipes[recipeIndex].averageRating =
          totalRating / (recipeRatings.length + 1);
    }
  }

  // ──── Categories CRUD ────

  static CategoryModel addCategory(CategoryModel category) {
    _categories.add(category);
    return category;
  }

  static CategoryModel updateCategory(CategoryModel category) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) throw Exception('التصنيف غير موجود');
    _categories[index] = category;
    return category;
  }

  static bool deleteCategory(String id) {
    final index = _categories.indexWhere((c) => c.id == id);
    if (index == -1) return false;
    _categories.removeAt(index);
    return true;
  }

  static List<CategoryModel> getAllCategories() {
    return List<CategoryModel>.from(_categories);
  }

  static CategoryModel? getCategoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ──── Trash Management ────

  static List<RecipeModel> getTrashRecipes() {
    return _recipes.where((r) => r.isDeleted).toList();
  }

  static bool restoreRecipe(String id) {
    final index = _recipes.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    _recipes[index].isDeleted = false;
    _recipes[index].updatedAt = DateTime.now();
    return true;
  }

  static bool permanentDeleteRecipe(String id) {
    final index = _recipes.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    _recipes.removeAt(index);
    _comments.removeWhere((c) => c.recipeId == id);
    _ratings.removeWhere((r) => r['recipeId'] == id);
    return true;
  }

  // ──── Reports ────

  static ReportModel addReport(ReportModel report) {
    _reports.add(report);
    return report;
  }

  static List<ReportModel> getAllReports() {
    return List<ReportModel>.from(_reports);
  }

  static bool resolveReport(String id) {
    final index = _reports.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    _reports[index].status = ReportStatus.resolved;
    _reports[index].resolvedAt = DateTime.now();
    return true;
  }

  static bool dismissReport(String id) {
    final index = _reports.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    _reports[index].status = ReportStatus.dismissed;
    _reports[index].resolvedAt = DateTime.now();
    return true;
  }

  // ──── Activity Logs ────

  static ActivityLogModel addLog(ActivityLogModel log) {
    _activityLogs.add(log);
    return log;
  }

  static List<ActivityLogModel> getAllLogs() {
    return List<ActivityLogModel>.from(_activityLogs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  // ──── Visits Tracking ────

  static void incrementVisits(String recipeId) {
    final index = _recipes.indexWhere((r) => r.id == recipeId);
    if (index != -1) {
      _recipes[index].visitCount++;
    }

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final visitIndex = _visits.indexWhere(
        (v) => v['recipeId'] == recipeId && v['date'] == today);
    if (visitIndex != -1) {
      _visits[visitIndex]['count'] =
          (_visits[visitIndex]['count'] as int) + 1;
    } else {
      _visits.add({'recipeId': recipeId, 'date': today, 'count': 1});
    }
  }

  static int getVisitCount(String recipeId) {
    try {
      final recipe = _recipes.firstWhere((r) => r.id == recipeId);
      return recipe.visitCount;
    } catch (_) {
      return 0;
    }
  }

  static List<Map<String, dynamic>> getDailyVisits() {
    final Map<String, int> dailyTotals = {};
    for (final visit in _visits) {
      final date = visit['date'] as String;
      final count = visit['count'] as int;
      dailyTotals[date] = (dailyTotals[date] ?? 0) + count;
    }
    return dailyTotals.entries
        .map((e) => {'date': e.key, 'count': e.value})
        .toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  }

  static int getTotalVisits() {
    return _recipes.fold<int>(0, (sum, r) => sum + r.visitCount);
  }
}
