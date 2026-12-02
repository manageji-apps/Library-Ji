import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tBook = 'book';
const tMember = 'member';
const tLoan = 'loan';
const tFine = 'fine';
const tReservation = 'reservation';
const tAcquisition = 'acquisition';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tBook, tMember, tLoan, tFine, tReservation, tAcquisition, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tBook, tMember};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const bookStatuses = ['Active', 'Withdrawn'];
const memberTypes = ['Student', 'Staff', 'Public'];
const memberStatuses = ['Active', 'Suspended', 'Left'];
const loanStatuses = ['Issued', 'Returned', 'Lost'];
const fineKinds = ['Overdue fine', 'Damaged book', 'Lost book', 'Membership fee', 'Other'];
const fineStatuses = ['Due', 'Paid', 'Waived'];
const modes = ['Cash', 'UPI', 'Card', 'Other'];
const resStatuses = ['Waiting', 'Ready', 'Fulfilled', 'Cancelled'];
const acqStatuses = ['Requested', 'Approved', 'Ordered', 'Received', 'Rejected'];

final specUnit = Spec(
  type: tUnit, title: 'Branch', plural: 'Branches', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specBook = Spec(
  type: tBook, title: 'Book', plural: 'Catalogue', icon: Icons.menu_book_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('title', 'Title', FT.text, req: true),
    Fld('author', 'Author', FT.text),
    Fld('isbn', 'ISBN', FT.text),
    Fld('accession', 'Accession number', FT.text),
    Fld('category', 'Category', FT.text),
    Fld('publisher', 'Publisher', FT.text),
    Fld('language', 'Language', FT.text, def: 'English'),
    Fld('copies', 'Copies', FT.number, req: true, def: '1'),
    Fld('price', 'Price (charged if lost)', FT.money),
    Fld('shelf', 'Shelf location', FT.text),
    Fld('lastVerified', 'Stock last verified', FT.date),
    Fld('status', 'Status', FT.choice, opts: bookStatuses, def: 'Active'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('author'), r.s('category'), r.s('shelf'), r.s('available').isEmpty ? '' : '${r.s('available')} of ${r.s('copies')} in']),
  statusKey: 'status',
  alert: (r) => r.s('status') == 'Withdrawn' ? 0 : (r.s('available') == '0' ? 2 : 1),
  beforeSave: bookBefore,
  actions: [
      RecAction('Stock verified today', Icons.fact_check_rounded, (r) => true, (r) => {'lastVerified': dateStr(today())}, roles: {'org_admin', 'librarian'}, ),
    ],
  children: [ChildDef(tLoan, 'bookId', 'Loans'), ChildDef(tReservation, 'bookId', 'Reservations')],
);

final specMember = Spec(
  type: tMember, title: 'Member', plural: 'Members', icon: Icons.badge_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('memberNo', 'Member number', FT.text, hint: 'Filled for you'),
    Fld('name', 'Name', FT.text, req: true),
    Fld('type', 'Type', FT.choice, opts: memberTypes, def: 'Student'),
    Fld('mobile', 'Mobile (member logs in with this)', FT.phone, req: true),
    Fld('email', 'E-mail', FT.text),
    Fld('address', 'Address', FT.text),
    Fld('validTill', 'Valid till', FT.date, req: true),
    Fld('status', 'Status', FT.choice, opts: memberStatuses, def: 'Active'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('memberNo'), r.s('name')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('type'), r.s('mobile'), 'valid till ' + fmtDate(r.s('validTill')), r.s('status')]),
  statusKey: 'status',
  alert: (r) => memberAlert(r),
  beforeSave: memberBefore,
  children: [ChildDef(tLoan, 'memberId', 'Loans'), ChildDef(tFine, 'memberId', 'Fines'), ChildDef(tReservation, 'memberId', 'Reservations')],
);

final specLoan = Spec(
  type: tLoan, title: 'Loan', plural: 'Issue and return', icon: Icons.swap_horiz_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('bookId', 'Book', FT.ref, ref: tBook, req: true),
    Fld('memberId', 'Member', FT.ref, ref: tMember, req: true),
    Fld('issueDate', 'Issue date', FT.date, req: true),
    Fld('dueDate', 'Due date', FT.date, req: true),
    Fld('returnDate', 'Return date', FT.date),
    Fld('renewals', 'Renewals', FT.number, def: '0'),
    Fld('fine', 'Overdue fine', FT.money, hint: 'Worked out when the book is returned'),
    Fld('status', 'Status', FT.choice, opts: loanStatuses, def: 'Issued'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('bookName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('memberName'), 'due ' + fmtDate(r.s('dueDate')), r.s('status')]),
  statusKey: 'status',
  numberPrefix: 'LIB',
  dateKey: 'issueDate',
  descending: true,
  alert: (r) => loanAlert(r),
  beforeSave: loanBefore,
  afterSave: loanAfter,
  actions: [
      RecAction('Return', Icons.assignment_return_rounded, (r) => r.s('status') == 'Issued', (r) => {'status': 'Returned', 'returnDate': dateStr(today())}, roles: {'org_admin', 'librarian', 'assistant'}, confirm: 'Mark this book as returned today?', ),
      RecAction('Renew', Icons.autorenew_rounded, (r) => r.s('status') == 'Issued' && (int.tryParse(r.s('renewals')) ?? 0) < renewLimit, (r) => {'dueDate': dateStr(today().add(const Duration(days: loanDays))), 'renewals': (int.tryParse(r.s('renewals')) ?? 0) + 1}, roles: {'org_admin', 'librarian', 'assistant'}, confirm: 'Renew this loan?', ),
      RecAction('Mark lost', Icons.report_gmailerrorred_rounded, (r) => r.s('status') == 'Issued', (r) => {'status': 'Lost', 'returnDate': dateStr(today())}, roles: {'org_admin', 'librarian'}, confirm: 'Mark this book as lost? A charge equal to its price is added.', ),
    ],
);

final specFine = Spec(
  type: tFine, title: 'Fine / charge', plural: 'Fines and fees', icon: Icons.receipt_long_rounded, color: const Color(0xFFE5484D),
  fields: [
    Fld('memberId', 'Member', FT.ref, ref: tMember, req: true),
    Fld('loanId', 'Loan', FT.ref, ref: tLoan),
    Fld('kind', 'Type', FT.choice, opts: fineKinds, def: 'Overdue fine'),
    Fld('amount', 'Amount', FT.money, req: true),
    Fld('status', 'Status', FT.choice, opts: fineStatuses, def: 'Due'),
    Fld('paidOn', 'Paid on', FT.date),
    Fld('mode', 'Payment mode', FT.choice, opts: modes),
    Fld('notes', 'Notes', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('memberName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('kind'), money(num_(r, 'amount')), r.s('status')]),
  statusKey: 'status',
  numberPrefix: 'RCT',
  dateKey: 'paidOn',
  descending: true,
  alert: (r) => r.s('status') == 'Due' ? 3 : (r.s('status') == 'Paid' ? 1 : 0),
  beforeSave: fineBefore,
  actions: [
      RecAction('Collect', Icons.paid_rounded, (r) => r.s('status') == 'Due', (r) => {'status': 'Paid', 'paidOn': dateStr(today())}, roles: {'org_admin', 'librarian', 'assistant'}, confirm: 'Record this amount as received today?', ),
      RecAction('Waive', Icons.money_off_rounded, (r) => r.s('status') == 'Due', (r) => {'status': 'Waived'}, roles: {'org_admin', 'librarian'}, confirm: 'Waive this amount?', ),
    ],
);

final specReservation = Spec(
  type: tReservation, title: 'Reservation', plural: 'Reservations', icon: Icons.bookmark_added_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('bookId', 'Book', FT.ref, ref: tBook, req: true),
    Fld('memberId', 'Member', FT.ref, ref: tMember, hint: 'Members: leave empty, it is filled for you'),
    Fld('requestedOn', 'Requested on', FT.date),
    Fld('queue', 'Queue position', FT.number, hint: 'Worked out for you'),
    Fld('status', 'Status', FT.choice, opts: resStatuses, def: 'Waiting'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('bookName'),
  subtitleOf: (r) => _joinNonEmpty([r.s('memberName'), r.s('queue').isEmpty ? '' : 'queue ${r.s('queue')}', r.s('status')]),
  statusKey: 'status',
  dateKey: 'requestedOn',
  descending: true,
  alert: (r) => r.s('status') == 'Ready' ? 2 : (r.s('status') == 'Waiting' ? 1 : 0),
  beforeSave: reservationBefore,
  actions: [
      RecAction('Mark ready', Icons.notifications_active_rounded, (r) => r.s('status') == 'Waiting', (r) => {'status': 'Ready'}, roles: {'org_admin', 'librarian', 'assistant'}, ),
      RecAction('Fulfilled', Icons.task_alt, (r) => r.s('status') == 'Ready', (r) => {'status': 'Fulfilled'}, roles: {'org_admin', 'librarian', 'assistant'}, ),
      RecAction('Cancel', Icons.cancel_outlined, (r) => r.s('status') == 'Waiting' || r.s('status') == 'Ready', (r) => {'status': 'Cancelled'}, ),
    ],
);

final specAcquisition = Spec(
  type: tAcquisition, title: 'Purchase request', plural: 'Acquisitions', icon: Icons.local_shipping_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('title', 'Title', FT.text, req: true),
    Fld('author', 'Author', FT.text),
    Fld('isbn', 'ISBN', FT.text),
    Fld('qty', 'Copies', FT.number, req: true, def: '1'),
    Fld('supplier', 'Supplier', FT.text),
    Fld('estCost', 'Estimated cost', FT.money),
    Fld('status', 'Status', FT.choice, opts: acqStatuses, def: 'Requested'),
    Fld('receivedOn', 'Received on', FT.date),
    Fld('notes', 'Notes', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('title'),
  subtitleOf: (r) => _joinNonEmpty([r.s('author'), '${r.s('qty')} copies', r.s('supplier'), r.s('status')]),
  statusKey: 'status',
  dateKey: 'receivedOn',
  descending: true,
  alert: (r) => r.s('status') == 'Requested' ? 2 : 0,
  afterSave: acquisitionAfter,
  actions: [
      RecAction('Approve', Icons.thumb_up_alt_outlined, (r) => r.s('status') == 'Requested', (r) => {'status': 'Approved'}, roles: {'org_admin', 'librarian'}, ),
      RecAction('Reject', Icons.thumb_down_alt_outlined, (r) => r.s('status') == 'Requested', (r) => {'status': 'Rejected'}, roles: {'org_admin', 'librarian'}, confirm: 'Reject this request?', ),
      RecAction('Received', Icons.inventory_2_rounded, (r) => r.s('status') == 'Approved' || r.s('status') == 'Ordered', (r) => {'status': 'Received', 'receivedOn': dateStr(today())}, roles: {'org_admin', 'librarian'}, confirm: 'Mark as received? The copies are added to the catalogue.', ),
    ],
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tBook: specBook,
  tMember: specMember,
  tLoan: specLoan,
  tFine: specFine,
  tReservation: specReservation,
  tAcquisition: specAcquisition,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  if (spec.type == tFine && f.key == 'status' && !Perms.hasAny({'org_admin', 'librarian'})) return [for (final o in f.opts) if (o != 'Waived') o];
  if (spec.type == tFine && f.key == 'status' && !Perms.hasAny({'org_admin', 'librarian', 'assistant'})) return [for (final o in f.opts) if (o != 'Paid') o];
  if (spec.type == tAcquisition && f.key == 'status' && !Perms.hasAny({'org_admin', 'librarian'})) return [for (final o in f.opts) if (o != 'Approved') o];
  if (spec.type == tReservation && f.key == 'status' && !Perms.hasAny({'org_admin', 'librarian', 'assistant'})) return [for (final o in f.opts) if (o != 'Ready') o];
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}


// ====================================================================== library rules
const int loanDays = 14;     // days a book may be kept
const int renewLimit = 2;    // renewals allowed
const int memberLimit = 5;   // books one member may hold at a time
const double finePerDay = 2; // overdue fine per day

void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

int memberAlert(Rec r) {
  if (r.s('status') != 'Active') return r.s('status') == 'Suspended' ? 3 : 0;
  return dateAlert(r.s('validTill'), 30);
}

int loanAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Returned') return 0;
  if (s == 'Lost') return 3;
  return dateAlert(r.s('dueDate'), 3);
}

int overdueDays(Rec r) {
  final end = r.s('returnDate').isNotEmpty ? r.s('returnDate') : dateStr(today());
  final d = DateTime.parse(end).difference(DateTime.parse(r.s('dueDate'))).inDays;
  return d > 0 ? d : 0;
}

Future<Map<String, dynamic>?> bookBefore(Map<String, dynamic> data, Rec? existing) async {
  final copies = int.tryParse('${data['copies'] ?? ''}') ?? 0;
  if (copies < 1) {
    _say('Copies must be at least 1.');
    return null;
  }
  if (existing != null) {
    final out = (await Store.list(tLoan)).where((x) => x.s('bookId') == existing.id && x.s('status') == 'Issued').length;
    if (copies < out) {
      _say('$out copies are out on loan. Copies cannot be fewer than that.');
      return null;
    }
    data['available'] = copies - out;
  } else {
    data['available'] = copies;
  }
  return data;
}

Future<Map<String, dynamic>?> memberBefore(Map<String, dynamic> data, Rec? existing) async {
  data['mobile'] = normMobile('${data['mobile'] ?? ''}');
  if ('${data['memberNo'] ?? ''}'.isEmpty) {
    final n = (await Store.list(tMember)).length + 1;
    data['memberNo'] = 'M-${n.toString().padLeft(4, '0')}';
  }
  return data;
}

Future<Map<String, dynamic>?> loanBefore(Map<String, dynamic> data, Rec? existing) async {
  final m = await Store.get('${data['memberId'] ?? ''}');
  final b = await Store.get('${data['bookId'] ?? ''}');
  data['mobile'] = m?.s('mobile') ?? '';
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = b?.s('unitId') ?? m?.s('unitId') ?? '';
  if ('${data['issueDate'] ?? ''}'.isEmpty) data['issueDate'] = dateStr(today());
  if ('${data['dueDate'] ?? ''}'.isEmpty) data['dueDate'] = dateStr(DateTime.parse('${data['issueDate']}').add(const Duration(days: loanDays)));
  if ('${data['dueDate']}'.compareTo('${data['issueDate']}') < 0) {
    _say('The due date is before the issue date.');
    return null;
  }
  if (existing != null) {
    if (existing.s('fineDone').isNotEmpty) data['fineDone'] = existing.s('fineDone');
    if ((int.tryParse('${data['renewals'] ?? ''}') ?? 0) > renewLimit) {
      _say('A book can be renewed only $renewLimit times.');
      return null;
    }
  }
  final newlyIssued = existing == null || (existing.s('status') != 'Issued' && '${data['status']}' == 'Issued');
  if (newlyIssued && '${data['status'] ?? 'Issued'}' == 'Issued') {
    if (m != null) {
      if (m.s('status') != 'Active') {
        _say('${m.s('name')} is ${m.s('status')}. Books cannot be issued.');
        return null;
      }
      if (m.s('validTill').isNotEmpty && daysTo(m.s('validTill')) < 0) {
        _say('Membership of ${m.s('name')} expired on ${fmtDate(m.s('validTill'))}.');
        return null;
      }
      final held = (await Store.list(tLoan)).where((x) => x.s('memberId') == m.id && x.s('status') == 'Issued' && x.id != existing?.id).length;
      if (held >= memberLimit) {
        _say('${m.s('name')} already holds $memberLimit books.');
        return null;
      }
    }
    if (b != null) {
      final out = (await Store.list(tLoan)).where((x) => x.s('bookId') == b.id && x.s('status') == 'Issued' && x.id != existing?.id).length;
      if (out >= (int.tryParse(b.s('copies')) ?? 0)) {
        _say('No copy of ${b.s('title')} is available.');
        return null;
      }
      if (b.s('status') == 'Withdrawn') {
        _say('${b.s('title')} has been withdrawn from the catalogue.');
        return null;
      }
    }
  }
  if ('${data['status']}' == 'Returned' || '${data['status']}' == 'Lost') {
    if ('${data['returnDate'] ?? ''}'.isEmpty) data['returnDate'] = dateStr(today());
    if ('${data['status']}' == 'Returned') {
      final days = DateTime.parse('${data['returnDate']}').difference(DateTime.parse('${data['dueDate']}')).inDays;
      data['fine'] = days > 0 ? days * finePerDay : 0;
    }
  }
  return data;
}

/// Keeps copies available in step with the loans, and raises the fine or the lost-book charge once.
Future<void> loanAfter(Rec r) async {
  final b = await Store.get(r.s('bookId'));
  if (b != null) {
    final out = (await Store.list(tLoan)).where((x) => x.s('bookId') == b.id && x.s('status') == 'Issued').length;
    final avail = (int.tryParse(b.s('copies')) ?? 0) - out;
    if (b.s('available') != '$avail') await Store.save(tBook, id: b.id, data: {...b.data, 'available': avail}, audit: false);
  }
  if (r.s('fineDone').isNotEmpty) return;
  double amount = 0;
  String kind = '';
  if (r.s('status') == 'Returned' && num_(r, 'fine') > 0) {
    amount = num_(r, 'fine');
    kind = 'Overdue fine';
  } else if (r.s('status') == 'Lost') {
    amount = b == null ? 0 : num_(b, 'price');
    kind = 'Lost book';
  }
  if (r.s('status') == 'Returned' || r.s('status') == 'Lost') {
    if (amount > 0) {
      final m = await Store.get(r.s('memberId'));
      await Store.save(tFine, data: {'memberId': r.s('memberId'), 'loanId': r.id, 'kind': kind, 'amount': amount, 'status': 'Due', 'mobile': m?.s('mobile') ?? '', 'unitId': r.s('unitId'),
        'notes': r.s('bookName')}, summary: '$kind: ${r.s('memberName')}');
    }
    await Store.save(tLoan, id: r.id, data: {...r.data, 'fineDone': 'Yes'}, audit: false);
  }
}

Future<Map<String, dynamic>?> fineBefore(Map<String, dynamic> data, Rec? existing) async {
  final m = await Store.get('${data['memberId'] ?? ''}');
  data['mobile'] = m?.s('mobile') ?? '';
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = m?.s('unitId') ?? '';
  if ((double.tryParse('${data['amount'] ?? ''}') ?? 0) <= 0) {
    _say('Enter the amount.');
    return null;
  }
  if ('${data['status']}' == 'Paid' && '${data['paidOn'] ?? ''}'.isEmpty) data['paidOn'] = dateStr(today());
  return data;
}

Future<Map<String, dynamic>?> reservationBefore(Map<String, dynamic> data, Rec? existing) async {
  Rec? m = await Store.get('${data['memberId'] ?? ''}');
  if (m == null) {
    final me = normMobile(AppState.instance.mobile);
    for (final x in await Store.list(tMember)) {
      if (normMobile(x.s('mobile')) == me) m = x;
    }
  }
  if (m == null) {
    _say('Choose the member.');
    return null;
  }
  data['memberId'] = m.id;
  data['mobile'] = m.s('mobile');
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = m.s('unitId');
  if ('${data['requestedOn'] ?? ''}'.isEmpty) data['requestedOn'] = dateStr(today());
  if (existing == null) {
    final all = (await Store.list(tReservation)).where((x) => x.s('bookId') == '${data['bookId']}' && (x.s('status') == 'Waiting' || x.s('status') == 'Ready')).toList();
    if (all.any((x) => x.s('memberId') == m!.id)) {
      _say('${m.s('name')} has already reserved this book.');
      return null;
    }
    data['queue'] = all.length + 1;
  } else if (existing.s('queue').isNotEmpty) {
    data['queue'] = existing.s('queue');
  }
  return data;
}

/// A received purchase adds copies to the catalogue (once).
Future<void> acquisitionAfter(Rec r) async {
  if (r.s('status') != 'Received' || r.s('stocked').isNotEmpty) return;
  final qty = int.tryParse(r.s('qty')) ?? 1;
  Rec? b;
  if (r.s('isbn').isNotEmpty) {
    for (final x in await Store.list(tBook)) {
      if (x.s('isbn') == r.s('isbn')) b = x;
    }
  }
  if (b != null) {
    final c = (int.tryParse(b.s('copies')) ?? 0) + qty;
    final a = (int.tryParse(b.s('available')) ?? 0) + qty;
    await Store.save(tBook, id: b.id, data: {...b.data, 'copies': c, 'available': a}, summary: 'Stock added: ${r.s('title')}');
  } else {
    await Store.save(tBook, data: {'title': r.s('title'), 'author': r.s('author'), 'isbn': r.s('isbn'), 'copies': qty, 'available': qty, 'status': 'Active', 'language': 'English', 'unitId': r.s('unitId')},
        summary: 'New title: ${r.s('title')}');
  }
  await Store.save(tAcquisition, id: r.id, data: {...r.data, 'stocked': 'Yes'}, audit: false);
}
