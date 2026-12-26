import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'palette.dart';

extension MxContext on BuildContext {
  MxColors get mx => Theme.of(this).extension<MxColors>()!;

  /// True when the person asked the system to reduce motion.
  bool get calm => MediaQuery.disableAnimationsOf(this);
  bool get wide => MediaQuery.sizeOf(this).width >= 840;
}

/// Type roles: Familjen Grotesk speaks, Onest explains, DejaVu Sans Mono
/// shows source.
abstract final class MxType {
  static const display = 'FamiljenGrotesk';
  static const body = 'Onest';
  static const code = 'DejaVuSansMono';

  static TextStyle title(double size, {Color? color, FontWeight weight = FontWeight.w600, double height = 1.12}) =>
      TextStyle(
          fontFamily: display,
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color,
          letterSpacing: size > 24 ? -size * .018 : 0);

  static TextStyle text(double size, {Color? color, FontWeight weight = FontWeight.w400, double height = 1.45}) =>
      TextStyle(fontFamily: body, fontSize: size, fontWeight: weight, height: height, color: color);

  static TextStyle mono(double size, {Color? color}) =>
      TextStyle(fontFamily: code, fontSize: size, height: 1.55, color: color);
}

ThemeData buildTheme(Palette palette, {required bool dark}) {
  final c = MxColors.from(palette, dark: dark);
  final brightness = dark ? Brightness.dark : Brightness.light;
  OutlineInputBorder border(Color color, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: color, width: w));
  RoundedRectangleBorder round(double r) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    shape: WidgetStatePropertyAll(round(16)),
    textStyle: WidgetStatePropertyAll(MxType.text(15, weight: FontWeight.w600)),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.main,
      onPrimary: c.onMain,
      secondary: c.spark,
      onSecondary: c.onSpark,
      error: c.danger,
      onError: c.surface,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSoft,
      outline: c.line,
      outlineVariant: c.line,
      surfaceContainerHighest: c.sunken,
    ),
    scaffoldBackgroundColor: c.ground,
    canvasColor: c.ground,
    fontFamily: MxType.body,
    textTheme: TextTheme(
      headlineLarge: MxType.title(34, color: c.ink),
      headlineMedium: MxType.title(26, color: c.ink),
      titleLarge: MxType.title(21, color: c.ink),
      titleMedium: MxType.text(16, color: c.ink, weight: FontWeight.w600, height: 1.3),
      bodyLarge: MxType.text(16, color: c.ink),
      bodyMedium: MxType.text(14.5, color: c.ink),
      bodySmall: MxType.text(13, color: c.inkSoft),
      labelLarge: MxType.text(15, color: c.ink, weight: FontWeight.w600),
    ),
    extensions: [c],
    splashFactory: InkRipple.splashFactory,
    iconTheme: IconThemeData(color: c.ink, size: 22),
    appBarTheme: AppBarTheme(
      backgroundColor: c.ground,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: MxType.title(21, color: c.ink),
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        foregroundColor: WidgetStatePropertyAll(c.ink),
        side: WidgetStatePropertyAll(BorderSide(color: c.line)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: button.copyWith(foregroundColor: WidgetStatePropertyAll(c.mainText))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: MxType.text(15, color: c.inkSoft),
      hintStyle: MxType.text(15, color: c.inkSoft),
      enabledBorder: border(c.line),
      border: border(c.line),
      focusedBorder: border(c.mainText, 2),
      errorMaxLines: 2,
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 5,
      activeTrackColor: c.mainText,
      inactiveTrackColor: c.line,
      thumbColor: c.mainText,
      overlayColor: c.mainText.withValues(alpha: .12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onMain : c.inkSoft),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.main : c.sunken),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.main : c.line),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: MxType.text(14.5, color: c.ground, weight: FontWeight.w500),
      actionTextColor: readable(c.spark, c.ink),
      shape: round(14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.ground,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      constraints: const BoxConstraints(maxWidth: 640),
    ),
    popupMenuTheme: PopupMenuThemeData(
        color: c.surface, surfaceTintColor: Colors.transparent, shape: round(16), textStyle: MxType.text(15, color: c.ink)),
    dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: round(24),
        titleTextStyle: MxType.title(21, color: c.ink),
        contentTextStyle: MxType.text(15, color: c.inkSoft)),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.mainText, selectionColor: c.mainText.withValues(alpha: .22), selectionHandleColor: c.mainText),
  );
}
