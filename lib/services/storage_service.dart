import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medicine.dart';

class StorageService {
  static const String medicineKey = 'medicines';

  static Future<List<Medicine>> loadMedicines() async {
    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    final String? savedData =
    prefs.getString(medicineKey);

    if (savedData == null) {
      return [];
    }

    try {
      final List<dynamic> decoded =
      jsonDecode(savedData);

      return decoded
          .map(
            (item) => Medicine.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> saveMedicines(
      List<Medicine> medicines,
      ) async {
    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    final String data = jsonEncode(
      medicines
          .map(
            (medicine) => medicine.toJson(),
      )
          .toList(),
    );

    await prefs.setString(
      medicineKey,
      data,
    );
  }
}