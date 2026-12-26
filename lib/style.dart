import 'package:flutter/material.dart';

// ============================================================================
//  Oh baby baby! style sheet
//
//  Every font, colour, size and corner in the app comes from this file.
//  Change a value, save, and the whole app follows (hot reload is enough).
//
//  Colours are written as 0xFF + the hex code, so #17192C is 0xFF17192C.
// ============================================================================

class Style {
  // ---------------------------------------------------------------- Font --

  /// The one font family, bundled in assets/fonts (Regular, Medium, Bold).
  static const font = 'Google Sans';

  // -------------------------------------------------------------- Palette --
  //
  // Main colours: taupe, mint and mist on a linen page, with charcoal text
  // a near-black navy main button and an indigo for what is selected.

  static const taupe = Color(0xFFEDDCD2);
  static const mint = Color(0xFFDBE7E4);
  static const mist = Color(0xFFD6E2E9); // welcome circle, baby photo circle
  static const linen = Color(0xFFF0EFEB);

  // ------------------------------------------------------- Colour roles --

  /// The main action on a screen: the main button, "Add an entry". A fill
  /// with [onPrimary] on it (17:1). Also used for thin accent text and lines.
  static const primary = Color(0xFF17192C);
  static const onPrimary = Color(0xFFFFFFFF);

  /// What is chosen or running: the selected tab, chips and segments, a
  /// running timer, the icon circles on cards. Text on it is [onSelected].
  static const selected = Color(0xFF5962A4);
  static const onSelected = Color(0xFFFFFFFF); // 6:1 on [selected]

  static const ink = Color(0xFF263241); // text and icons (charcoal)
  static const muted = Color(0xFF5C6570); // secondary text
  static const page = Color(0xFFF6F4F1); // the page behind the cards
  static const surface = Color(0xFFFFFFFF); // cards and sheets
  static const field = Color(0xFFF1EFEA); // chips, fields, idle tiles
  static const softBorder = mist;
  static const tag = mint;
  static const divider = Color(0xFFE2DFD8);
  static const danger = Color(0xFFA33A2E);

  // -------------------------------------------------- Entry colours --
  //
  // The fill behind each kind of entry's icon, and its drawer header. Feeds
  // share one colour (their icons tell them apart).

  static const entryFeed = Color(0xFFE8CFC0); // breastfeeding, bottle, breast milk
  static const entryPump = Color(0xFFC9DAE5);
  static const entryDiaper = Color(0xFFCBDFD8);
  static const entryRoutine = Color(0xFFDDD5EA); // sleep and routines
  static const entryMedicine = Color(0xFFEBD3D6); // medicine and vaccines
  static const entryMeasurement = Color(0xFFE4E0CC); // weight, height…

  /// Deeper steps of the entry colours for thin lines and small icons, such
  /// as chart lines (each at least 4.5:1 on white).
  static const lineFeed = Color(0xFF8E6A57);
  static const linePump = Color(0xFF4F7189);
  static const lineDiaper = Color(0xFF4F7A6C);
  static const lineRoutine = Color(0xFF6E6290);
  static const lineMedicine = Color(0xFF8E5A63);
  static const lineMeasurement = Color(0xFF6F6640);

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
