// lib/shared/extensions/context_extensions.dart
import 'package:flutter/material.dart';

/// Convenience accessors on [BuildContext] to cut down on
/// `MediaQuery.of(context)...` / `Theme.of(context)...` boilerplate
/// across widgets.
extension ContextX on BuildContext {
  // ── MediaQuery shortcuts ────────────────────────────────────────────────
  Size get screenSize => MediaQuery.of(this).size;
  double get screenWidth => screenSize.width;
  double get screenHeight => screenSize.height;
  EdgeInsets get viewPadding => MediaQuery.of(this).viewPadding;
  EdgeInsets get viewInsets => MediaQuery.of(this).viewInsets;
  double get keyboardHeight => viewInsets.bottom;
  bool get isKeyboardVisible => keyboardHeight > 0;

  /// Breakpoint used consistently across Harry for switching between
  /// BottomNavigationBar (mobile) and NavigationRail (tablet/desktop).
  static const double _wideBreakpoint = 720;

  bool get isWideScreen => screenWidth >= _wideBreakpoint;
  bool get isSmallScreen => screenWidth < 380;

  // ── Theme shortcuts ─────────────────────────────────────────────────────
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => theme.textTheme;
  ColorScheme get colorScheme => theme.colorScheme;

  // ── Navigation shortcuts ────────────────────────────────────────────────
  NavigatorState get navigator => Navigator.of(this);

  void pushNamed(String routeName, {Object? arguments}) =>
      navigator.pushNamed(routeName, arguments: arguments);

  void pushReplacementNamed(String routeName, {Object? arguments}) =>
      navigator.pushReplacementNamed(routeName, arguments: arguments);

  void pop<T extends Object?>([T? result]) => navigator.pop(result);

  bool get canPop => navigator.canPop();

  // ── SnackBar shortcuts ──────────────────────────────────────────────────
  void showSnack(String message, {Color? backgroundColor}) {
    ScaffoldMessenger.of(this).hideCurrentSnackBar();
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void showErrorSnack(String message) =>
      showSnack(message, backgroundColor: const Color(0xFFEF4444));

  void showSuccessSnack(String message) =>
      showSnack(message, backgroundColor: const Color(0xFF22C55E));

  // ── Focus shortcuts ─────────────────────────────────────────────────────
  void unfocus() => FocusScope.of(this).unfocus();
}