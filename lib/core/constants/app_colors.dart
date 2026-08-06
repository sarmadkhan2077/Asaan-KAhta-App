import 'package:flutter/material.dart';

/// Centralized color palette for the whole app.
/// Using constants here means changing the brand color updates
/// every screen at once — no hunting through files.
class AppColors {
  AppColors._(); // prevents instantiation

  static const Color primary = Color(0xFF1565C0);      // Deep blue - trust, finance
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color primaryLight = Color(0xFFE3F2FD);

  static const Color secondary = Color(0xFF00A896);     // Teal accent

  // Ledger-specific semantic colors (Khata module)
  static const Color credit = Color(0xFF2E7D32);        // Green: money received
  static const Color debit = Color(0xFFC62828);         // Red: money owed/given

  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);

  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE0E3E7);

  // Status colors (Customer/Supplier: Active, Inactive, Blocked)
  static const Color statusActive = Color(0xFF2E7D32);
  static const Color statusInactive = Color(0xFF9E9E9E);
  static const Color statusBlocked = Color(0xFFC62828);
}