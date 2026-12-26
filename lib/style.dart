import 'package:flutter/material.dart';

// ============================================================================
//  Oh baby baby! style sheet
//
//  Every font, colour, size and corner in the app comes from this file.
//  Change a value, save, and the whole app follows (hot reload is enough).
//
//  Colours are written as 0xFF + the hex code, so #FFEA4B is 0xFFFFEA4B.
//  The design board these values come from is the "Oh baby baby! new look
//  preview" artifact.
// ============================================================================

class Style {
  // ---------------------------------------------------------------- Font --

  /// The one font family, bundled in assets/fonts (Regular, Medium, Bold).
  static const font = 'Google Sans';

  // ---------------------------------------------- Primary and secondary --

  /// The main action on a screen: the main button, "Add an entry". Always a
  /// fill with [onPrimary] on it.
  static const primary = Color(0xFF1D1128);
  static const onPrimary = Color(0xFFFFFFFF);

  /// What is chosen or running: the selected tab, a chosen chip or segment,
  /// today in the calendar, a running timer. A fill with [onSecondary] on it.
  static const secondary = Color(0xFF9284EF);
  static const onSecondary = Color(0xFFFFFFFF);

  /// Purple as thin text, lines and small icons ("Skip", "Log in", calendar
  /// dots).
  static const textLight = primary;

  // ------------------------------------------------------------ Neutrals --

  static const lightGround = Color(0xFFF4F4F1); // the page
  static const lightSurface = Color(0xFFFFFFFF); // cards and sheets
  static const lightSoft = Color(0xFFEDEDE9); // chips, fields, idle tiles
  static const lightInk = Color(0xFF111111); // text and icons
  static const lightMuted = Color(0xFF5E5D5D); // secondary text
  static const lightLine = Color(0xFFE4E4E0); // dividers

  static const danger = Color(0xFFA33A2E);

  // ------------------------------------------------- Page background --
  //
  // Behind every page: three soft colour blobs (top left, middle, bottom
  // right) over a plain base. Each blob is mixed toward white by
  // [gradientWhite] and shown at [gradientLight] strength.

  static const gradientTopLeft = Color(0xFF4FC9E3); // cyan
  static const gradientMiddle = Color(0xFF4A7BE0); // blue
  static const gradientBottomRight = Color(0xFF7B3FE4); // violet
  static const gradientLightBase = Color(0xFFE9E9EC);
  static const gradientWhite = 0.55; // 0 = as is, 1 = white
  static const gradientLight = 0.2; // 0 = none, 1 = full colour

  // -------------------------------------------------------- Icon pastels --
  //
  // Soft fills behind entry icons, one per kind of entry. They only ever sit
  // behind icons, so the purples stay the colours that ask for a tap.

  static const pastelFeed = Color(0xFFF2E1F7); // breastfeeding, baby photo
  static const pastelBottle = Color(0xFFFFF2BF); // bottle, breast milk
  static const pastelPump = Color(0xFFDCEAFB); // pumping, health passport
  static const pastelDiaper = Color(0xFFDAF2E2);
  static const pastelSleep = Color(0xFFE3E1FA); // sleep and routines
  static const pastelGrowth = Color(0xFFFBE2D5);
  static const pastelWelcome = Color(0xFFE8FF8A); // the welcome screen circle

  /// Deeper steps of the pastels for thin lines and small icons, such as
  /// chart lines (each at least 4.5:1 on white).
  static const lineFeed = Color(0xFF7E4A92);
  static const lineBottle = Color(0xFF7A6400);
  static const linePump = Color(0xFF2F5F8F);
  static const lineDiaper = Color(0xFF2E6B47);
  static const lineSleep = Color(0xFF5A52A6);

  // ------------------------------------------------------------- Corners --

  static const radiusCard = 28.0;
  static const radiusTile = 20.0;
  static const radiusField = 14.0;

  // ------------------------------------------------------------- Buttons --
  //
  // Every button is a pill. Main actions (Save, Continue, Create account) use
  // [buttonHeight]; buttons inside a card use [buttonHeightCompact].
  // Outlined buttons have a [buttonBorder]-wide grey edge.

  static const buttonHeight = 52.0;
  static const buttonHeightCompact = 48.0;
  static const buttonBorder = 1.5;

  // --------------------------------------------------------- Text sizes --

  static const sizeDisplay = 56.0; // the live timer's clock
  static const sizeTimer = 36.0; // timers inside a drawer
  static const sizeHeadline = 26.0; // page, day and drawer titles
  static const sizeTitle = 22.0; // key figures and card titles
  static const sizeSubtitle = 16.0; // section headings, buttons
  static const sizeBody = 15.0; // regular text and entry names
  static const sizeLabel = 13.0; // details, hints and times
  static const sizeCaption = 11.0; // tags and chart axes
}
