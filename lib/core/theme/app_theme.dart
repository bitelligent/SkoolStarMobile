import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Builds the application-wide [ThemeData].
///
/// Ivory paper, navy (`brand.primary`) and gold (`brand.secondary`). Material
/// components are themed here so screens that use them directly (snack bars,
/// dialogs, pickers, text buttons) match the custom widgets.
class AppTheme {
  AppTheme._();

  static ThemeData light([BrandColors brand = BrandColors.fallback]) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brand.primary,
      primary: brand.primary,
      onPrimary: brand.onPrimary,
      secondary: brand.secondary,
      onSecondary: brand.onSecondary,
      tertiary: brand.secondaryText,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.divider,
      error: AppColors.danger,
    );

    const pill = StadiumBorder();
    final buttonText = AppTextStyles.titleSmall;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [brand],
      fontFamily: AppFonts.sans,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      textTheme: TextTheme(
        displayLarge: AppTextStyles.displayLarge,
        displayMedium: AppTextStyles.displayMedium,
        headlineLarge: AppTextStyles.headingLarge,
        headlineMedium: AppTextStyles.headingMedium,
        headlineSmall: AppTextStyles.headingSmall,
        titleLarge: AppTextStyles.titleLarge,
        titleMedium: AppTextStyles.titleMedium,
        titleSmall: AppTextStyles.titleSmall,
        bodyLarge: AppTextStyles.bodyLarge,
        bodyMedium: AppTextStyles.bodyMedium,
        bodySmall: AppTextStyles.bodySmall,
        labelLarge: AppTextStyles.labelLarge,
        labelMedium: AppTextStyles.labelMedium,
        labelSmall: AppTextStyles.labelSmall,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTextStyles.headingMedium,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: brand.primary,
        selectionColor: brand.secondary.withValues(alpha: 0.35),
        selectionHandleColor: brand.secondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceMuted,
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textTertiary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        border: _field(AppColors.border),
        enabledBorder: _field(AppColors.border),
        focusedBorder: _field(brand.secondary, width: 1.5),
        errorBorder: _field(AppColors.danger),
        focusedErrorBorder: _field(AppColors.danger, width: 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.primary,
          foregroundColor: brand.onPrimary,
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brand.primary,
          foregroundColor: brand.onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.primary,
          minimumSize: const Size(0, 44),
          side: BorderSide(color: brand.primary),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand.secondaryText,
          textStyle: buttonText,
          shape: pill,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? brand.onPrimary
              : AppColors.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? brand.primary
              : AppColors.borderStrong,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? brand.primary : null,
        ),
        checkColor: WidgetStateProperty.all(brand.onPrimaryAccent),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: brand.secondary,
        linearTrackColor: AppColors.divider,
        circularTrackColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: brand.primary,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: brand.onPrimary,
        ),
        actionTextColor: brand.onPrimaryAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
        ),
        titleTextStyle: AppTextStyles.headingMedium,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: brand.primary,
        headerForegroundColor: brand.onPrimary,
        todayBorder: BorderSide(color: brand.secondary),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surface,
      ),
    );
  }

  static OutlineInputBorder _field(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
}
