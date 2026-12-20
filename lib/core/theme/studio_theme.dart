import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StudioTheme {
  static const canvas = Color(0xFFF8F5F1);
  static const surface = Color(0xFFFFFDFB);
  static const ink = Color(0xFF302621);
  static const muted = Color(0xFF6E5B52);
  static const border = Color(0xFFE6DAD2);
  static const accent = Color(0xFF824B3D);
  static const tint = Color(0xFFF2E6DF);

  static const weddingCanvas = Color(0xFFF4F7F1);
  static const weddingSurface = Color(0xFFFCFDF9);
  static const weddingInk = Color(0xFF26352B);
  static const weddingMuted = Color(0xFF516458);
  static const weddingBorder = Color(0xFFD5E1D3);
  static const weddingAccent = Color(0xFF365B47);
  static const weddingTint = Color(0xFFE5EFE3);

  static const birthdayAccent = Color(0xFF914E60);
  static const conferenceAccent = Color(0xFF805330);
  static const conferenceCanvas = Color(0xFFF8F1EA);
  static const conferenceBorder = Color(0xFFE4D4C5);
  static const conferenceTint = Color(0xFFF0E6DD);

  static const gutter = 20.0;
  static const cardRadius = 20.0;
  static const heroRadius = 24.0;
  static const controlRadius = 16.0;

  static TextStyle heading(Color color, {double size = 28}) =>
      GoogleFonts.playfairDisplay(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.bold,
        height: 1.2,
      );

  static TextStyle body(Color color, {double size = 14}) =>
      GoogleFonts.plusJakartaSans(color: color, fontSize: size, height: 1.45);

  static BoxDecoration card({Color fill = surface, Color outline = border}) =>
      BoxDecoration(
        color: fill,
        border: Border.all(color: outline),
        borderRadius: BorderRadius.circular(cardRadius),
      );

  static ButtonStyle primary(Color color) => ElevatedButton.styleFrom(
    backgroundColor: color,
    foregroundColor: Colors.white,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    minimumSize: const Size(0, 48),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    ),
    textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
  );

  static ThemeData light({bool wedding = false}) {
    final background = wedding ? weddingCanvas : canvas;
    final paper = wedding ? weddingSurface : surface;
    final foreground = wedding ? weddingInk : ink;
    final secondary = wedding ? weddingMuted : muted;
    final outline = wedding ? weddingBorder : border;
    final primaryColor = wedding ? weddingAccent : accent;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(controlRadius),
      borderSide: BorderSide(color: outline),
    );
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: primaryColor).copyWith(
        primary: primaryColor,
        onPrimary: Colors.white,
        surface: paper,
        onSurface: foreground,
        onSurfaceVariant: secondary,
        outline: outline,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: heading(foreground, size: 22),
      ),
      cardTheme: CardThemeData(
        color: paper,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: outline),
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: paper),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: paper,
        modalBackgroundColor: paper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(heroRadius)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        labelStyle: body(secondary),
        hintStyle: body(secondary),
        border: shape,
        enabledBorder: shape,
        focusedBorder: shape.copyWith(
          borderSide: BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: primary(primaryColor),
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme().apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
    );
  }
}

class StudioPageTheme extends StatelessWidget {
  const StudioPageTheme({super.key, required this.child, this.wedding = false});

  final Widget child;
  final bool wedding;

  @override
  Widget build(BuildContext context) => Theme(
    data: StudioTheme.light(wedding: wedding),
    child: child,
  );
}
