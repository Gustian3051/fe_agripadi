class Pesticide {
  final int no;
  final String productName;
  final String pesticideType;
  final String formulation;
  final String ingredientName;
  final String ingredientConcentration;
  final String ingredientUnit;
  final String targetPest;
  final String doseValue;
  final String doseUnit;
  final String registeredAt;
  final String expiredAt;

  const Pesticide({
    required this.no,
    required this.productName,
    required this.pesticideType,
    required this.formulation,
    required this.ingredientName,
    required this.ingredientConcentration,
    required this.ingredientUnit,
    required this.targetPest,
    required this.doseValue,
    required this.doseUnit,
    required this.registeredAt,
    required this.expiredAt,
  });

  // CSV column order:
  // 0:no, 1:product_name, 2:pesticide_type, 3:formulation,
  // 4:ingredient_name, 5:ingredient_concentration, 6:ingredient_unit,
  // 7:nama_komoditas, 8:target_pest, 9:dose_value,
  // 10:dose_unit, 11:registered_at, 12:expired_at
  factory Pesticide.fromCsvRow(List<dynamic> row) {
    return Pesticide(
      no: int.tryParse(row[0].toString()) ?? 0,
      productName: row[1].toString().trim(),
      pesticideType: row[2].toString().trim(),
      formulation: row[3].toString().trim(),
      ingredientName: row[4].toString().trim(),
      ingredientConcentration: row[5].toString().trim(),
      ingredientUnit: row[6].toString().trim(),
      targetPest: row[8].toString().toLowerCase().trim(),
      doseValue: row[9].toString().trim(),
      doseUnit: row[10].toString().trim(),
      registeredAt: row[11].toString().trim(),
      expiredAt: row[12].toString().trim(),
    );
  }

  String get ingredientSummary =>
      '$ingredientName $ingredientConcentration $ingredientUnit';

  String get doseSummary => '$doseValue $doseUnit';
}
