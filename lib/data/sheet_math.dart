import 'dart:math' as math;
import '../domain/work.dart';

/// Splits pasted CSV, TSV or semicolon text, honouring double quotes.
List<List<String>> readTable(String text) {
  final src = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
  if (src.isEmpty) return const [];
  final head = src.split('\n').first;
  final sep = ['\t', ';', ',', '|'].reduce((a, b) => head.split(a).length >= head.split(b).length ? a : b);
  final rows = <List<String>>[[]];
  final cell = StringBuffer();
  var quoted = false;
  void end() {
    rows.last.add(cell.toString().trim());
    cell.clear();
  }

  for (var i = 0; i < src.length; i++) {
    final ch = src[i];
    if (quoted) {
      if (ch != '"') {
        cell.write(ch);
      } else if (i + 1 < src.length && src[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (ch == '"') {
      quoted = true;
    } else if (ch == sep) {
      end();
    } else if (ch == '\n') {
      end();
      rows.add([]);
    } else {
      cell.write(ch);
    }
  }
  end();
  final width = rows.map((r) => r.length).reduce(math.max);
  return [
    for (final r in rows)
      if (r.any((c) => c.isNotEmpty)) [...r, ...List.filled(width - r.length, '')],
  ];
}

/// Reads "1 250,50 TND", "$3,000" or "12%" as a number.
double? numberIn(String cell) {
  var t = cell.replaceAll(RegExp(r'[\s\u00A0]|TND|DT|EUR|USD|[€$£%]', caseSensitive: false), '');
  if (!RegExp(r'^[-+]?[\d.,]+$').hasMatch(t)) return null;
  final comma = t.lastIndexOf(','), dot = t.lastIndexOf('.');
  if (comma >= 0 && dot >= 0) {
    t = comma > dot ? t.replaceAll('.', '').replaceAll(',', '.') : t.replaceAll(',', '');
  } else if (comma >= 0) {
    final thousands = RegExp(r'^[-+]?\d{1,3}(,\d{3})+$').hasMatch(t);
    t = thousands ? t.replaceAll(',', '') : t.replaceAll(',', '.');
  }
  return double.tryParse(t);
}

String showNumber(double v) {
  if (!v.isFinite) return '#ERROR';
  final fixed = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return fixed.replaceFirstMapped(RegExp(r'^(-?)(\d+)'), (m) {
    final d = m.group(2)!;
    final b = StringBuffer(m.group(1)!);
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && (d.length - i) % 3 == 0) b.write(',');
      b.write(d[i]);
    }
    return b.toString();
  });
}

String columnName(int i) => i < 26 ? String.fromCharCode(65 + i) : '${columnName(i ~/ 26 - 1)}${columnName(i % 26)}';

class SheetError implements Exception {
  const SheetError();
}

/// Evaluates cells. Row 1 holds the column titles, so data starts at row 2,
/// as it does in the exported file.
class SheetMath {
  SheetMath(this.sheet);
  final SheetWork sheet;
  final _open = <(int, int)>{};

  /// What a cell shows: text as typed, or the result of its formula.
  String show(int row, int col) {
    final raw = sheet.rows[row][col];
    if (!raw.startsWith('=')) return raw;
    try {
      return showNumber(_value(row, col));
    } on SheetError {
      return '#ERROR';
    }
  }

  double? number(int row, int col) {
    try {
      final raw = sheet.rows[row][col];
      return raw.startsWith('=') ? _value(row, col) : numberIn(raw);
    } on SheetError {
      return null;
    }
  }

  /// A column counts as numeric when most of its filled cells are numbers.
  bool isNumeric(int col) {
    final filled = [for (var r = 0; r < sheet.rows.length; r++) if (sheet.rows[r][col].isNotEmpty) r];
    return filled.isNotEmpty && filled.where((r) => number(r, col) != null).length > filled.length / 2;
  }

  double _value(int row, int col) {
    if (row < 0 || row >= sheet.rows.length || col < 0 || col >= sheet.columns.length) throw const SheetError();
    final raw = sheet.rows[row][col];
    if (!raw.startsWith('=')) return numberIn(raw) ?? 0;
    if (!_open.add((row, col))) throw const SheetError();
    try {
      final p = _Parser(raw.substring(1).toUpperCase().replaceAll(' ', ''), this);
      final v = p.sum();
      if (!p.atEnd) throw const SheetError();
      return v;
    } finally {
      _open.remove((row, col));
    }
  }
}

class _Parser {
  _Parser(this.s, this.math_);
  final String s;
  final SheetMath math_;
  int i = 0;

  bool get atEnd => i >= s.length;
  bool _eat(String c) => !atEnd && s[i] == c && ++i > 0;

  double sum() {
    var v = _product();
    while (!atEnd) {
      if (_eat('+')) {
        v += _product();
      } else if (_eat('-')) {
        v -= _product();
      } else {
        break;
      }
    }
    return v;
  }

  double _product() {
    var v = _unit();
    while (!atEnd) {
      if (_eat('*')) {
        v *= _unit();
      } else if (_eat('/')) {
        v /= _unit();
      } else {
        break;
      }
    }
    return v;
  }

  double _unit() {
    if (_eat('-')) return -_unit();
    if (_eat('(')) {
      final v = sum();
      if (!_eat(')')) throw const SheetError();
      return v;
    }
    final num = RegExp(r'\d+(\.\d+)?').matchAsPrefix(s, i);
    if (num != null) {
      i = num.end;
      return double.parse(num.group(0)!);
    }
    final fn = RegExp(r'(SUM|AVERAGE|AVG|MIN|MAX|COUNT)\(').matchAsPrefix(s, i);
    if (fn != null) {
      i = fn.end;
      final list = _range();
      if (!_eat(')')) throw const SheetError();
      if (fn.group(1) == 'COUNT') return list.length.toDouble();
      if (list.isEmpty) return 0;
      final total = list.fold(0.0, (a, b) => a + b);
      return switch (fn.group(1)) {
        'SUM' => total,
        'MIN' => list.reduce(math.min),
        'MAX' => list.reduce(math.max),
        _ => total / list.length,
      };
    }
    final (r, c) = _ref();
    return math_._value(r, c);
  }

  (int, int) _ref() {
    final m = RegExp(r'([A-Z]{1,2})(\d+)').matchAsPrefix(s, i);
    if (m == null) throw const SheetError();
    i = m.end;
    final col = m.group(1)!.codeUnits.fold(0, (v, u) => v * 26 + u - 64) - 1;
    return (int.parse(m.group(2)!) - 2, col);
  }

  List<double> _range() {
    final (r1, c1) = _ref();
    if (!_eat(':')) return [math_._value(r1, c1)];
    final (r2, c2) = _ref();
    if (r1 < 0 || r2 >= math_.sheet.rows.length || c2 >= math_.sheet.columns.length) throw const SheetError();
    return [
      for (var r = r1; r <= r2; r++)
        for (var c = c1; c <= c2; c++)
          if (math_.sheet.rows[r][c].startsWith('=') || numberIn(math_.sheet.rows[r][c]) != null) math_._value(r, c),
    ];
  }
}

/// Sorts by a column, keeping a closing "Total" row in place.
SheetWork sortSheet(SheetWork s, int col, {bool down = false}) {
  final m = SheetMath(s);
  final hasTotal = s.rows.isNotEmpty && s.rows.last.first.toLowerCase().startsWith('total');
  final count = s.rows.length - (hasTotal ? 1 : 0);
  final numeric = m.isNumeric(col);
  final order = List.generate(count, (i) => i)
    ..sort((a, b) {
      final d = numeric
          ? (m.number(a, col) ?? double.infinity).compareTo(m.number(b, col) ?? double.infinity)
          : s.rows[a][col].toLowerCase().compareTo(s.rows[b][col].toLowerCase());
      return d == 0 ? a - b : (down ? -d : d);
    });
  return s.copyWith(rows: [
    for (var to = 0; to < order.length; to++)
      [for (final c in s.rows[order[to]]) _shiftRow(c, order[to] + 2, to + 2)],
    if (hasTotal) s.rows.last,
  ]);
}

/// A row's own references (B4 in row 4) follow it to its new place.
String _shiftRow(String cell, int from, int to) => !cell.startsWith('=')
    ? cell
    : cell.replaceAllMapped(RegExp(r'([A-Za-z]{1,2})(\d+)'), (m) => m.group(2) == '$from' ? '${m.group(1)}$to' : m.group(0)!);

/// Columns whose sum would mean nothing.
final _perUnit = RegExp(r'\b(price|rate|unit|year|age|average|percent)\b|%', caseSensitive: false);

/// Adds or refreshes a closing row that sums every numeric column
/// that can be summed.
SheetWork withTotals(SheetWork s) {
  final rows = [...s.rows];
  if (rows.isNotEmpty && rows.last.first.toLowerCase().startsWith('total')) rows.removeLast();
  final body = s.copyWith(rows: rows);
  final m = SheetMath(body);
  if (rows.isEmpty) return body;
  return body.copyWith(rows: [
    ...rows,
    [
      for (var c = 0; c < s.columns.length; c++)
        c == 0 ? 'Total' : (m.isNumeric(c) && !_perUnit.hasMatch(s.columns[c]) ? '=SUM(${columnName(c)}2:${columnName(c)}${rows.length + 1})' : ''),
    ],
  ]);
}
