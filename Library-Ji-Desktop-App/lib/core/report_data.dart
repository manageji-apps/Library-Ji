import 'db.dart';
import 'store.dart';
import 'util.dart';

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> notes;
  ReportTable(this.title, this.headers, this.rows, {this.notes = const []});
}

class DateRange {
  final DateTime from, to; // inclusive
  const DateRange(this.from, this.to);
  bool has(String? s) {
    final d = parseDate(s);
    return d != null && !d.isBefore(from) && !d.isAfter(to);
  }

  String get label => '${fmtDate(dateStr(from))} to ${fmtDate(dateStr(to))}';
}

String _n(num v) => v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(1);
String d(Rec x, String k) => x.s(k).isEmpty ? '' : fmtDate(x.s(k));

/// The reports of the requirements document. Every figure is calculated from the recorded data, not typed in.
const reportNames = ['Books issued', 'Overdue books', 'Fines collected', 'Fines unpaid', 'Popular titles', 'Members list', 'Stock verification', 'Reservations'];

Future<ReportTable> buildReport(String name, DateRange r) async {
  switch (name) {
    case 'Books issued':
      final rows = [for (final x in await Store.sorted(tLoan)) if (r.has(x.s('issueDate'))) [x.s('no'), d(x, 'issueDate'), x.s('bookName'), x.s('memberName'), d(x, 'dueDate'), d(x, 'returnDate'), x.s('status')]];
      return ReportTable(name, ['No', 'Issued', 'Book', 'Member', 'Due', 'Returned', 'Status'], rows, notes: []);
    case 'Overdue books':
      final rows = [for (final x in await Store.sorted(tLoan)) if ((x.s('status') == 'Issued' && loanAlert(x) == 3)) [x.s('no'), x.s('bookName'), x.s('memberName'), d(x, 'dueDate'), '${overdueDays(x)}', '${overdueDays(x) * finePerDay}']];
      return ReportTable(name, ['No', 'Book', 'Member', 'Due', 'Days overdue', 'Fine so far'], rows, notes: []);
    case 'Fines collected':
      final rows = [for (final x in await Store.sorted(tFine)) if (r.has(x.s('paidOn')) && (x.s('status') == 'Paid')) [x.s('no'), d(x, 'paidOn'), x.s('memberName'), x.s('kind'), x.s('mode'), x.s('amount')]];
      return ReportTable(name, ['Receipt', 'Paid on', 'Member', 'Type', 'Mode', 'Amount'], rows, notes: []);
    case 'Fines unpaid':
      final rows = [for (final x in await Store.sorted(tFine)) if ((x.s('status') == 'Due')) [x.s('no'), x.s('memberName'), x.s('kind'), x.s('amount')]];
      return ReportTable(name, ['Receipt', 'Member', 'Type', 'Amount'], rows, notes: []);
    case 'Popular titles':
      final by = <String, int>{};
      for (final x in await Store.list(tLoan)) {
        if (!r.has(x.s('issueDate'))) continue;
        by[x.s('bookName')] = (by[x.s('bookName')] ?? 0) + 1;
      }
      final es = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      return ReportTable(name, ['Title', 'Times issued'], [for (final e in es) [e.key, '${e.value}']], notes: [r.label]);
    case 'Members list':
      final rows = [for (final x in await Store.sorted(tMember)) if (true) [x.s('memberNo'), x.s('name'), x.s('type'), x.s('mobile'), d(x, 'validTill'), x.s('status')]];
      return ReportTable(name, ['No', 'Name', 'Type', 'Mobile', 'Valid till', 'Status'], rows, notes: []);
    case 'Stock verification':
      final rows = [for (final x in await Store.sorted(tBook)) if ((x.s('status') == 'Active')) [x.s('accession'), x.s('title'), x.s('shelf'), x.s('copies'), x.s('available'), d(x, 'lastVerified')]];
      return ReportTable(name, ['Accession', 'Title', 'Shelf', 'Copies', 'In library', 'Last verified'], rows, notes: ['Books never verified, or not verified for a long time, are the ones to check on the shelf.']);
    case 'Reservations':
      final rows = [for (final x in await Store.sorted(tReservation)) if (r.has(x.s('requestedOn'))) [d(x, 'requestedOn'), x.s('bookName'), x.s('memberName'), x.s('queue'), x.s('status')]];
      return ReportTable(name, ['Requested', 'Book', 'Member', 'Queue', 'Status'], rows, notes: []);
  }
  return ReportTable(name, ['Report'], const [], notes: ['Unknown report']);
}
