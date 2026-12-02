import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_ji/core/app_state.dart';
import 'package:library_ji/core/db.dart';
import 'package:library_ji/core/report_data.dart';
import 'package:library_ji/core/store.dart';
import 'package:library_ji/core/util.dart';
import 'package:library_ji/screens/dashboard.dart';
import 'package:library_ji/screens/forms.dart';
import 'package:library_ji/screens/notifications_screen.dart';
import 'package:library_ji/screens/reports_screen.dart';
import 'package:library_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tBook: {"title": "Wings of Fire", "author": "A P J Abdul Kalam", "isbn": "9788173711466", "accession": "A-0001", "category": "Biography", "copies": 3, "available": 3, "price": 250, "status": "Active"},
    tMember: {"name": "Anita Rao", "memberNo": "M-0001", "type": "Student", "mobile": "9777777771", "validTill": "2030-06-30", "status": "Active"},
    tLoan: {"no": "LIB-2026-0001", "bookName": "Wings of Fire", "memberName": "Anita Rao", "issueDate": "2026-11-20", "dueDate": "2030-12-04", "renewals": 0, "status": "Issued"},
    tFine: {"no": "RCT-2026-0001", "memberName": "Anita Rao", "kind": "Overdue fine", "amount": 20, "status": "Due"},
    tReservation: {"bookName": "Wings of Fire", "memberName": "Anita Rao", "requestedOn": "2026-11-22", "queue": 1, "status": "Waiting"},
    tAcquisition: {"title": "Atomic Habits", "author": "James Clear", "qty": 2, "supplier": "Local Books", "status": "Requested"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });

  test('library: due alert, overdue days and fine', () async {
    final due = dateStr(today().subtract(const Duration(days: 3)));
    final r = Rec(id: 'x', orgId: '', type: tLoan, data: {'status': 'Issued', 'dueDate': due}, updatedAt: '');
    expect(loanAlert(r), 3);
    expect(overdueDays(r), 3);
    final ok = Rec(id: 'y', orgId: '', type: tLoan, data: {'status': 'Issued', 'dueDate': dateStr(today().add(const Duration(days: 30)))}, updatedAt: '');
    expect(loanAlert(ok), 1);
    final back = await loanBefore({'bookId': '', 'memberId': '', 'issueDate': dateStr(today().subtract(const Duration(days: 20))), 'dueDate': due, 'status': 'Returned'}, Rec(id: 'z', orgId: '', type: tLoan, data: {'status': 'Issued'}, updatedAt: ''));
    expect(back!['fine'], 6);
  });
}
