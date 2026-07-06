import 'package:flutter/material.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';

class CategoryIconWidget extends StatelessWidget {
  final Category category;
  final double size;
  final double iconSize;

  const CategoryIconWidget({
    super.key,
    required this.category,
    this.size = 40,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final background = context.isDarkMode
        ? category.color.withValues(alpha: 0.15)
        : category.color.withValues(alpha: 0.18);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(category.icon, color: category.color, size: iconSize),
    );
  }
}

class BudgetProgressBar extends StatelessWidget {
  final double percentage;
  final String status;

  const BudgetProgressBar(
      {super.key, required this.percentage, required this.status});

  Color get _color {
    if (status == 'over') return const Color(0xFFFF6B6B);
    if (status == 'warning') return const Color(0xFFFCD34D);
    return const Color(0xFF00D09C);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final fill = (percentage.clamp(0, 100) / 100) * constraints.maxWidth;
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: context.isDarkMode
              ? Colors.white.withValues(alpha: 0.08)
              : context.appBorder,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            width: fill,
            decoration: BoxDecoration(
              color: _color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      );
    });
  }
}
