import 'package:flutter/material.dart';

import 'models/entry.dart';
import 'style.dart';

export 'style.dart';

/// Colour roles for the app. The values live in style.dart; this class
/// gives each one a job:
/// - a calm neutral base: [background] with [surface] cards and [ink] text;
/// - [primary] purple for the main action, with [onPrimary] on it;
/// - [selected], the lighter secondary purple, for anything chosen or running;
/// - one soft pastel per kind of entry, only ever behind icons.
class AppColors {
  /// Logo colours (the mark's face and features), kept as drawn.
  static const taupe = Color(0xFFEDDCD2);
  static const slate = Color(0xFF263241);

  static Color get primary => Style.primary;
  static Color get onPrimary => Style.onPrimary;

  /// Purple as text, thin lines and small icons on the page or a card.
  static Color get accentText => Style.textLight;

  static Color get ink => Style.lightInk;
  static Color get muted => Style.lightMuted;
  static Color get background => Style.lightGround;

  /// The plain colour under the page gradient.
  static Color get pageBase => Style.gradientLightBase;

  /// The three page-gradient blobs, as they show in this mode.
  static List<Color> get pageBlobs => [
        Style.gradientTopLeft,
        Style.gradientMiddle,
        Style.gradientBottomRight,
      ].map((c) {
        final tint = Color.lerp(c, Colors.white, Style.gradientWhite)!;
        return tint.withValues(alpha: Style.gradientLight);
      }).toList();

  /// Cards and sheets.
  static Color get surface => Style.lightSurface;

  /// The top of each tab: the page itself, so nothing heavy sits behind the
  /// title.
  static Color get header => Colors.transparent;

  /// Inset fills inside cards (chips, idle tiles, steppers).
  static Color get field => Style.lightSoft;
  static Color get softBorder => Style.lightLine;
  static Color get tag => field;
  static Color get divider => Style.lightLine;
  static Color get danger => Style.danger;

  /// Selected and running states (segments, pills, a timed side): the
  /// secondary purple, so one colour means "this one".
  static Color get selected => Style.secondary;
  static Color get onSelected => Style.onSecondary;

  /// The circle behind the mark on the welcome screen.
  static Color get hero => Style.pastelWelcome;

  /// The circle behind the baby's mark when there is no photo.
  static Color get babyCircle => Style.pastelFeed;

  /// The circle behind the health passport icon.
  static Color get health => Style.pastelPump;

  /// The pastel behind each kind of entry's icon, and its drawer header.
  /// Other is the card colour with an outline.
  static Color forType(EntryType type) => switch (type) {
        EntryType.breast => Style.pastelFeed,
        EntryType.bottle || EntryType.breastMilk => Style.pastelBottle,
        EntryType.pump => Style.pastelPump,
        EntryType.diaper => Style.pastelDiaper,
        EntryType.routine => Style.pastelSleep,
        EntryType.other => surface,
      };

  /// The band at the top of a drawer or chart sheet.
  static Color headerForType(EntryType type) => outlined(type) ? field : forType(type);

  /// Text and icons on [headerForType].
  static Color onHeaderForType(EntryType type) => outlined(type) ? ink : onType(type);

  /// Kinds drawn as a plain tile with an outline.
  static bool outlined(EntryType type) => type == EntryType.other;

  /// Text and icons placed on a [forType] fill: thin ink lines.
  static Color onType(EntryType type) => ink;

  /// Deeper steps of the pastels for thin lines and
  /// small icons, which the soft fills are too pale for.
  static Color lineForType(EntryType type) => switch (type) {
        EntryType.breast => Style.lineFeed,
        EntryType.bottle || EntryType.breastMilk => Style.lineBottle,
        EntryType.pump => Style.linePump,
        EntryType.diaper => Style.lineDiaper,
        EntryType.routine => Style.lineSleep,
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
      BoxShadow(color: Color(0x0A111111), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x08111111), blurRadius: 12, offset: Offset(0, 4)),
    ];

/// Stronger shadow for the one card on a screen that should stand out (the
/// live timer).
List<BoxShadow> get raisedShadow => [
      BoxShadow(
        color: const Color(0x1A111111),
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
    // Material's own text, lines and pickers use the purple that reads on
    // this background; the app's filled buttons use the primary itself.
    primary: AppColors.accentText,
    onPrimary: Colors.white,
    primaryContainer: AppColors.selected,
    onPrimaryContainer: Style.onSecondary,
    secondary: AppColors.selected,
    onSecondary: Style.onSecondary,
    secondaryContainer: AppColors.selected,
    onSecondaryContainer: Style.onSecondary,
    tertiary: AppColors.field,
    onTertiary: AppColors.ink,
    tertiaryContainer: AppColors.field,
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
    inversePrimary: AppColors.accentText,
    error: AppColors.danger,
    onError: AppColors.onPrimary,
  );
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: Style.font,
    // Pages draw the gradient themselves (PageBackground), so scaffolds are
    // see-through.
    scaffoldBackgroundColor: Colors.transparent,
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
      selectionColor: Style.secondary.withValues(alpha: 0.4),
      selectionHandleColor: AppColors.accentText,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.selected,
        selectedForegroundColor: AppColors.onSelected,
        foregroundColor: AppColors.ink,
        side: BorderSide(color: AppColors.divider, width: Style.buttonBorder),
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
      actionTextColor: Style.secondary,
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surface),
  );
}
