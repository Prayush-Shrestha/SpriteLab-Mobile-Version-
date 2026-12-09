import 'package:flutter/material.dart';

class AppColors {
  static const cream = Color(0xFFF6F2E9);
  static const creamDeep = Color(0xFFECE5D6);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceTint = Color(0xFFFAF7F0);
  static const ink = Color(0xFF181A20);
  static const inkMuted = Color(0xFF5F6677);
  static const border = Color(0xFFD8D1C2);
  static const coral = Color(0xFFFF5A36);
  static const coralSoft = Color(0xFFFFEAE4);
  static const butter = Color(0xFFFFE598);
  static const mint = Color(0xFF149E6B);
  static const mintSoft = Color(0xFFE3F7EE);
  static const rose = Color(0xFFE1395E);
  static const roseSoft = Color(0xFFFDE8ED);
  static const amber = Color(0xFFE68A00);
  static const amberSoft = Color(0xFFFFF4DC);
}

ThemeData buildSpriteLabTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      surface: AppColors.surface,
      primary: AppColors.coral,
      onPrimary: Colors.white,
      onSurface: AppColors.ink,
    ),
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 19,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
    ),
  );
}

class InkCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final double shadowOffset;
  final Color borderColor;

  const InkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surface,
    this.radius = 18,
    this.shadowOffset = 3,
    this.borderColor = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: borderColor,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

class CoralButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool fullWidth;
  final Color background;
  final Color foreground;

  const CoralButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.fullWidth = true,
    this.background = AppColors.coral,
    this.foreground = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: onPressed == null ? AppColors.border : background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.ink, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.ink,
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
