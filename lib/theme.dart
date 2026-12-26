import 'package:flutter/material.dart';

import 'models/entry.dart';
import 'style.dart';

export 'style.dart';

/// Colour roles for the app. The values live in style.dart; this class
/// gives each one a job:
/// - a calm neutral base: [background] with [surface] cards and [ink] text;
/// - one action colour, [primary], for the main button on a screen;
/// - one selection colour, [selected], for anything chosen or running;
/// - one soft colour per group of entries: feeds, pumping, diapers, routines.
class AppColors {
  static const taupe = Style.taupe;
  static const mint = Style.mint;
  static const mist = Style.mist;
  static const linen = Style.linen;

  /// Charcoal, also used by the logo's features.
  static const slate = Style.ink;

  static Color get primary => Style.primary;
  static Color get onPrimary => Style.onPrimary;

  /// The action colour as text, thin lines and small icons.
  static Color get accentText => Style.primary;

  static Color get ink => Style.ink;
  static Color get muted => Style.muted;
  static Color get background => Style.page;

  /// Cards and sheets.
  static Color get surface => Style.surface;

  /// The top of each tab: the page itself, so nothing heavy sits behind the
  /// title.
  static Color get header => background;

  /// Inset fills inside cards (chips, idle tiles, steppers).
  static Color get field => Style.field;
  static Color get softBorder => Style.softBorder;
  static Color get tag => Style.tag;
  static Color get divider => Style.divider;
  static Color get danger => Style.danger;

  /// Selected and running states (segments, pills, a timed side). Kept apart
  /// from [primary], which is only for the main action on a screen.
  static Color get selected => Style.selected;
  static Color get onSelected => Style.onSelected;

  /// The circle behind the mark on the welcome screen.
  static Color get hero => Style.mist;

  /// The circle behind the baby's mark when there is no photo.
  static Color get babyCircle => Style.mist;

  /// Fill for each kind of entry: the icon circle and the drawer header.
  /// Feeds share one colour; Other is the card colour with an outline.
  static Color forType(EntryType type) => switch (type) {
        EntryType.breast || EntryType.bottle || EntryType.breastMilk => Style.entryFeed,
        EntryType.pump => Style.entryPump,
        EntryType.diaper => Style.entryDiaper,
        EntryType.routine => Style.entryRoutine,
        EntryType.medicine => Style.entryMedicine,
        EntryType.measurement => Style.entryMeasurement,
        EntryType.other => surface,
      };

  /// The band at the top of a drawer or chart sheet.
  static Color headerForType(EntryType type) => outlined(type) ? field : forType(type);

  /// Text and icons on [headerForType].
  static Color onHeaderForType(EntryType type) => outlined(type) ? ink : onType(type);

  /// Kinds drawn as a plain tile with an outline.
  static bool outlined(EntryType type) => type == EntryType.other;

  /// Text and icons placed on a [forType] fill.
  static Color onType(EntryType type) => ink;

  /// Deeper steps of the same hues for thin lines and small icons, which the
  /// fills are too soft for.
  static Color lineForType(EntryType type) => switch (type) {
        EntryType.breast || EntryType.bottle || EntryType.breastMilk => Style.lineFeed,
        EntryType.pump => Style.linePump,
        EntryType.diaper => Style.lineDiaper,
        EntryType.routine => Style.lineRoutine,
        EntryType.medicine => Style.lineMedicine,
        EntryType.measurement => Style.lineMeasurement,
        EntryType.other => muted,
      };
}

/// Corner radii: cards, then tiles inside or beside them. Chips and buttons
/// are full pills and entry icons are circles.
class AppRadius {
  static const card = Style.radiusCard;
  static const tile = Style.radiusTile;
  static const field = Style.radiusField;
}

/// A light lift for cards and tiles in light mode, so white surfaces separate
/// from the page.
List<BoxShadow> get cardShadow => const [
      BoxShadow(color: Color(0x0F263241), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0D263241), blurRadius: 12, offset: Offset(0, 4)),
    ];

/// Stronger shadow for the one card on a screen that should stand out (the
/// live timer).
List<BoxShadow> get raisedShadow => [
      BoxShadow(
        color: const Color(0x1F263241),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];

/// The type scale. Every text size in the app comes from here, so the
/// levels stay distinct: headline > title > subtitle > body > label > caption.
class AppText {
  /// The live timer's clock.
  static const display = Style.sizeDisplay;

  /// Timers inside a drawer.
  static const timer = Style.sizeTimer;

  /// Page, day and drawer titles.
  static const headline = Style.sizeHeadline;

  /// Key figures, such as a trend's value.
  static const title = Style.sizeTitle;

  /// Section headings, buttons and big choices.
  static const subtitle = Style.sizeSubtitle;

  /// Regular text and entry names.
  static const body = Style.sizeBody;

  /// Secondary details, hints and times.
  static const label = Style.sizeLabel;

  /// Tags and chart axes.
  static const caption = Style.sizeCaption;
}

ThemeData buildTheme() {
  const brightness = Brightness.light;
  // Every role the Material widgets read is set from the palette, so no
  // generated colour (such as the default lilac) shows anywhere.
  final scheme = ColorScheme.fromSeed(seedColor: Style.primary, brightness: brightness).copyWith(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.selected,
    onPrimaryContainer: AppColors.onSelected,
    secondary: AppColors.selected,
    onSecondary: AppColors.onSelected,
    secondaryContainer: AppColors.selected,
    onSecondaryContainer: AppColors.onSelected,
    tertiary: AppColors.taupe,
    onTertiary: AppColors.ink,
    tertiaryContainer: AppColors.taupe,
    onTertiaryContainer: AppColors.ink,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.field,
    surfaceContainerHigh: AppColors.surface,
    surfaceContainerHighest: AppColors.field,
    surfaceTint: Colors.transparent,
    outline: AppColors.muted,
    outlineVariant: AppColors.divider,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.background,
    inversePrimary: AppColors.selected,
    error: AppColors.danger,
    onError: AppColors.onPrimary,
  );
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: Style.font,
    scaffoldBackgroundColor: AppColors.background,
    useMaterial3: true,
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      titleLarge:
          TextStyle(fontSize: AppText.headline, fontWeight: FontWeight.w700, color: AppColors.ink),
      titleMedium:
          TextStyle(fontSize: AppText.subtitle, fontWeight: FontWeight.w700, color: AppColors.ink),
      bodyLarge: TextStyle(fontSize: AppText.body, color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: AppText.body, color: AppColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size.fromHeight(Style.buttonHeight),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: Style.font,
          fontSize: AppText.subtitle,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentText,
        textStyle: const TextStyle(fontFamily: Style.font, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        side: BorderSide(color: AppColors.divider, width: Style.buttonBorder),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: Style.font,
          fontSize: AppText.subtitle,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColors.accentText),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.ink,
      selectionColor: AppColors.selected.withValues(alpha: 0.3),
      selectionHandleColor: AppColors.accentText,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.selected,
        selectedForegroundColor: AppColors.onSelected,
        foregroundColor: AppColors.ink,
        side: BorderSide(color: AppColors.selected, width: Style.buttonBorder),
        textStyle: const TextStyle(fontFamily: Style.font, fontWeight: FontWeight.w700),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.surface : AppColors.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.selected : AppColors.field,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      actionTextColor: AppColors.taupe,
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surface),
  );
}
