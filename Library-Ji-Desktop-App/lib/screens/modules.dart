import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';


/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.swap_horiz_rounded, 'Issue and return', const Color(0xFFF08A24), () => Perms.canRead(tLoan), () => EntityListScreen(spec: specLoan, prefill: {'issueDate': dateStr(today()), 'status': 'Issued'})),
      Module(Icons.menu_book_rounded, 'Catalogue', const Color(0xFF2F6AE0), () => Perms.canRead(tBook), () => EntityListScreen(spec: specBook)),
      Module(Icons.badge_rounded, 'Members', const Color(0xFF2EA66B), () => Perms.canRead(tMember), () => EntityListScreen(spec: specMember)),
      Module(Icons.bookmark_added_rounded, 'Reservations', const Color(0xFF8B6CF0), () => Perms.canRead(tReservation), () => EntityListScreen(spec: specReservation, prefill: {'requestedOn': dateStr(today()), 'status': 'Waiting'})),
      Module(Icons.receipt_long_rounded, 'Fines and fees', const Color(0xFFE5484D), () => Perms.canRead(tFine), () => EntityListScreen(spec: specFine, prefill: {'status': 'Due'})),
      Module(Icons.local_shipping_rounded, 'Acquisitions', const Color(0xFFF0668F), () => Perms.canRead(tAcquisition), () => EntityListScreen(spec: specAcquisition, prefill: {'status': 'Requested'})),

      Module(Icons.apartment_rounded, 'Branches', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tLoan)) (Icons.swap_horiz_rounded, 'Issue a book', const Color(0xFFF08A24), () => EntityEditScreen(spec: specLoan, prefill: {'issueDate': dateStr(today()), 'status': 'Issued'})),
      if (Perms.canWrite(tBook)) (Icons.menu_book_rounded, 'Add a book', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specBook)),
      if (Perms.canWrite(tMember)) (Icons.badge_rounded, 'Add a member', const Color(0xFF2EA66B), () => EntityEditScreen(spec: specMember)),
      if (Perms.canWrite(tReservation)) (Icons.bookmark_added_rounded, 'Reserve a book', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specReservation, prefill: {'requestedOn': dateStr(today()), 'status': 'Waiting'})),
      if (Perms.canWrite(tFine)) (Icons.receipt_long_rounded, 'Add a fine / fee', const Color(0xFFE5484D), () => EntityEditScreen(spec: specFine, prefill: {'status': 'Due'})),

    ];
