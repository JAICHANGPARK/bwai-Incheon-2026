import 'dart:async';

import 'package:flutter/material.dart';

import 'config/env.dart';
import 'logic/meal_planner_controller.dart';
import 'ui/home_page.dart';
import 'ui/theme.dart';

class FridgeMealPlannerApp extends StatefulWidget {
  const FridgeMealPlannerApp({super.key});

  @override
  State<FridgeMealPlannerApp> createState() => _FridgeMealPlannerAppState();
}

class _FridgeMealPlannerAppState extends State<FridgeMealPlannerApp> {
  late final MealPlannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MealPlannerController(env: EnvConfig.fromEnvironment());
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fridge Meal Planner',
      theme: buildMealPlannerTheme(),
      home: MealPlannerHomePage(controller: _controller),
    );
  }
}
