import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
abstract final class KoterColors {
  static const background=Color(0xFF0C0D14);
  static const surface=Color(0xFF151723);
  static const surfaceElevated=Color(0xFF1D2030);
  static const border=Color(0xFF292C3D);
  static const purple=Color(0xFF9565FF);
  static const blue=Color(0xFF586BFF);
  static const muted=Color(0xFF9297AA);
  static const success=Color(0xFF4ED5A1);
}
abstract final class KoterTheme {
  static ThemeData get dark {
      final colors=ColorScheme.fromSeed(seedColor:KoterColors.purple,
      brightness:Brightness.dark,
    surface:KoterColors.surface);
      return ThemeData(useMaterial3:true,
      brightness:Brightness.dark,
      colorScheme:colors,
      scaffoldBackgroundColor:KoterColors.background,
      textTheme:GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        appBarTheme:const AppBarTheme(backgroundColor:KoterColors.background,
      surfaceTintColor:Colors.transparent),
        cardTheme:CardThemeData(color:KoterColors.surface,
        elevation:0,
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),
      side:const BorderSide(color:KoterColors.border))),
      navigationBarTheme:const NavigationBarThemeData(backgroundColor:KoterColors.surface),
        inputDecorationTheme:InputDecorationTheme(filled:true,
        fillColor:KoterColors.surface,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)),
          enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),
    borderSide:const BorderSide(color:KoterColors.border))));
  }
}
