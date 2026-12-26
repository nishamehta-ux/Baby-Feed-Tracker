import 'package:flutter/material.dart';

import 'models/entry.dart';
import 'style.dart';

export 'style.dart';

/// Colour roles for the app. The values live in style.dart; this class
/// only picks the light or dark one and gives each a job:
/// - a calm neutral base: [background] with [surface] cards and [ink] text;
/// - [primary] purple for the main action, with [onPrimary] on it;
/// - [selected], the lighter secondary purple, for anything chosen or running;
/// - one soft pastel per kind of entry, only ever behind icons.
///
/// [dark] picks between the light and dark values. The app sets it before
/// building the theme and rebuilds everything when it changes, so widgets
/// simply read the roles.
class AppColors {
  /// Whether the dark palette is in use.
  static bool dark = false;

  static Color _pick(Color light, Color darkValue) => dark ? darkValue : light;

  /// A pastel as it shows in dark mode: blended into the dark card colour.
  static Color _soft(Color pastel) =>
      dark ? Color.lerp(Style.darkSurface, pastel, Style.pastelInDark)! : pastel;

  /// Logo colours (the mark's face and features), kept as drawn.
  static const taupe = Color(0xFFEDDCD2);
  static const slate = Color(0xFF263241);

  static Color get primary => _pick(Style.primary, Style.secondary);
  static Color get onPrimary => _pick(Style.onPrimary, Style.primary);

  /// Purple as text, thin lines and small icons on the page or a card.
  static Color get accentText => _pick(Style.textLight, Style.textDark);

  static Color get ink => _pick(Style.lightInk, Style.darkInk);
  static Color get muted => _pick(Style.lightMuted, Style.darkMuted);
  static Color get background => _pick(Style.lightGround, Style.darkGround);

  /// The plain colour under the page gradient.
  static Color get pageBase => _pick(Style.gradientLightBase, Style.gradientDarkBase);

  /// The three page-gradient blobs, as they show in this mode.
  static List<Color> get pageBlobs => [
        Style.gradientTopLeft,
        Style.gradientMiddle,
        Style.gradientBottomRight,
      ].map((c) {
        final tint = dark ? c : Color.lerp(c, Colors.white, Style.gradientWhite)!;
        return tint.withValues(alpha: dark ? Style.gradientDark : Style.gradientLight);
      }).toList();

  /// Cards and sheets.
  static Color get surface => _pick(Style.lightSurface, Style.darkSurface);

  /// The top of each tab: the page itself, so nothing heavy sits behind the
  /// title.
  static Color get header => Colors.transparent;

  /// Inset fills inside cards (chips, idle tiles, steppers).
  static Color get field => _pick(Style.lightSoft, Style.darkSoft);
  static Color get softBorder => _pick(Style.lightLine, Style.darkLine);
  static Color get tag => field;
  static Color get divider => _pick(Style.lightLine, Style.darkLine);
  static Color get danger => _pick(Style.danger, Style.dangerDark);

  /// Selected and running states (segments, pills, a timed side): the
  /// secondary purple, so one colour means "this one".
  static Color get selected => Style.secondary;
  static Color get onSelected => Style.onSecondary;

  /// The circle behind the mark on the welcome screen.
  static Color get hero => _soft(Style.pastelWelcome);

  /// The circle behind the baby's mark when there is no photo.
  static Color get babyCircle => _soft(Style.pastelFeed);

  /// The circle behind the health passport icon.
  static Color get health => _soft(Style.pastelPump);

  /// The pastel behind each kind of entry's icon, and its drawer header.
  /// Other is the card colour with an outline.
  static Color forType(EntryType type) => switch (type) {
        EntryType.breast => _soft(Style.pastelFeed),
        EntryType.bottle || EntryType.breastMilk => _soft(Style.pastelBottle),
        EntryType.pump => _soft(Style.pastelPump),
        EntryType.diaper => _soft(Style.pastelDiaper),
        EntryType.routine => _soft(Style.pastelSleep),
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

  /// Deeper (light mode) or the pastel itself (dark mode) for thin lines and
  /// small icons, which the soft fills are too pale for.
  static Color lineForType(EntryType type) => switch (type) {
        EntryType.breast => _pick(Style.lineFeed, Style.pastelFeed),
        EntryType.bottle || EntryType.breastMilk => _pick(Style.lineBottle, Style.pastelBottle),
        EntryType.pump => _pick(Style.linePump, Style.pastelPump),
        EntryType.diaper => _pick(Style.lineDiaper, Style.pastelDiaper),
        EntryType.routine => _pick(Style.lineSleep, Style.pastelSleep),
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
/// from the page; dark mode relies on the lighter card colour instead.
List<BoxShadow> get cardShadow => AppColors.dark
    ? const []
    : const [
        BoxShadow(color: Color(0x0A111111), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(color: Color(0x08111111), blurRadius: 12, offset: Offset(0, 4)),
      ];

/// Stronger shadow for the one card on a screen that should stand out (the
/// live timer).
List<BoxShadow> get raisedShadow => [
      BoxShadow(
        color: AppColors.dark ? const Color(0x66000000) : const Color(0x1A111111),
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
  final brightness = AppColors.dark ? Brightness.dark : Brightness.light;
  // Every role the Material widgets read is set from the palette, so no
  // generated colour (such as the default lilac) shows anywhere.
  final scheme = ColorScheme.fromSeed(seedColor: Style.primary, brightness: brightness).copyWith(
    // Material's own text, lines and pickers use the purple that reads on
    // this background; the app's filled buttons use the primary itself.
    primary: AppColors.accentText,
    onPrimary: AppColors.dark ? const Color(0xFF111111) : Colors.white,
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
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle:
            const TextStyle(fontFamily: Style.font, fontSize: 17, fontWeight: FontWeight.w700),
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
        side: BorderSide(color: AppColors.divider, width: 1.5),
        shape: const StadiumBorder(),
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
        side: BorderSide(color: AppColors.divider, width: 1.5),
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
      actionTextColor: AppColors.dark ? Style.primary : Style.secondary,
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surface),
  );
}
