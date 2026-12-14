import 'package:csv/csv.dart';
import 'package:flutter/services.dart';

import '../constants.dart';
import '../models/pesticide_model.dart';

class PesticideService {
  static List<Pesticide>? _cache;

  static Future<List<Pesticide>> _loadAll() async {
    if (_cache != null) return _cache!;

    final raw = (await rootBundle.loadString('assets/dataset/pesticide.csv'))
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');

    final rows = const CsvToListConverter(eol: '\n').convert(raw);

    _cache = rows
        .skip(1) // skip header
        .where((row) =>
            row.length >= 13 && row[0].toString().trim().isNotEmpty)
        .map((row) => Pesticide.fromCsvRow(row))
        .toList();

    return _cache!;
  }

  static Future<List<Pesticide>> getByLabel(String label) async {
    final pestTarget = kLabelToPestTarget[label];
    if (pestTarget == null) return [];

    final all = await _loadAll();
    return all
        .where((p) => p.targetPest.contains(pestTarget))
        .toList();
  }
}
