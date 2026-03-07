import '../models/meal_models.dart';

const MealPlan sampleMealPlan = MealPlan(
  title: '퇴근 후 냉장고 구조대',
  summary: '계란, 양파, 김치 조합으로 20분 안에 끝나는 저녁 후보를 골랐습니다.',
  heroTone: 'warm sunset editorial',
  meals: <MealOption>[
    MealOption(
      id: 'meal_0',
      name: '김치 달걀 볶음밥',
      cuisine: 'Korean comfort',
      cookMinutes: 18,
      difficulty: 'easy',
      ingredientsUsed: <String>['김치', '계란', '양파', '밥'],
      missingIngredients: <String>['참기름'],
      stepsPreview: <String>[
        '양파를 먼저 볶아 단맛을 낸다.',
        '김치를 넣고 수분을 날린 뒤 밥을 섞는다.',
        '스크램블한 계란을 마지막에 섞어 마무리한다.',
      ],
      whyThisFits: '팬 하나로 끝나고 익숙한 재료만 써서 실패 확률이 낮습니다.',
    ),
    MealOption(
      id: 'meal_1',
      name: '양파 달걀 덮밥',
      cuisine: 'Japanese-inspired bowl',
      cookMinutes: 12,
      difficulty: 'easy',
      ingredientsUsed: <String>['계란', '양파', '밥'],
      missingIngredients: <String>['간장'],
      stepsPreview: <String>[
        '양파를 얇게 썰어 살짝 투명해질 때까지 볶는다.',
        '간장 베이스 양념을 더하고 계란을 반숙으로 익힌다.',
        '따뜻한 밥 위에 올려 덮밥으로 낸다.',
      ],
      whyThisFits: '가장 빠르고, 자극적이지 않아 늦은 저녁에도 부담이 적습니다.',
    ),
    MealOption(
      id: 'meal_2',
      name: '김치 오믈렛 플레이트',
      cuisine: 'Brunch plate',
      cookMinutes: 15,
      difficulty: 'medium',
      ingredientsUsed: <String>['김치', '계란', '양파'],
      missingIngredients: <String>['치즈'],
      stepsPreview: <String>[
        '김치와 양파를 볶아 속재료를 만든다.',
        '계란물을 부어 반달 모양으로 접는다.',
        '남은 밥이나 토스트가 있으면 함께 곁들인다.',
      ],
      whyThisFits: '집밥 느낌은 유지하면서 plating이 좋아 데모 화면이 살아납니다.',
    ),
  ],
  shoppingShortfall: <ShoppingItem>[
    ShoppingItem(name: '참기름', reason: '볶음밥 풍미 보강'),
    ShoppingItem(name: '간장', reason: '덮밥 간 맞춤'),
    ShoppingItem(name: '치즈', reason: '오믈렛 풍미 업그레이드'),
  ],
  quickActions: <QuickAction>[
    QuickAction(
      id: 'faster',
      label: '더 빨리',
      deltaPrompt: '15분 안에 끝나는 메뉴 위주로 다시 골라줘.',
    ),
    QuickAction(
      id: 'hearty',
      label: '더 든든하게',
      deltaPrompt: '포만감이 더 높은 메뉴 위주로 다시 골라줘.',
    ),
    QuickAction(
      id: 'no-shopping',
      label: '추가 구매 없이',
      deltaPrompt: '추가 장보기 없이 만들 수 있는 메뉴만 보여줘.',
    ),
    QuickAction(
      id: 'spicy',
      label: '매콤하게',
      deltaPrompt: '조금 더 매콤하고 스트레스 풀리는 방향으로 조정해줘.',
    ),
  ],
);
