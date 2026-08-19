import 'package:flutter/material.dart';

import '../models/medicine.dart';

class MedicinesScreen
    extends StatelessWidget {
  final List<Medicine> medicines;

  const MedicinesScreen({
    super.key,
    required this.medicines,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Medicines',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: medicines.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medication_outlined,
              size: 70,
            ),
            SizedBox(
              height: 15,
            ),
            Text(
              'No medicines added',
              style: TextStyle(
                fontSize: 20,
                fontWeight:
                FontWeight.bold,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding:
        const EdgeInsets.all(15),
        itemCount:
        medicines.length,
        itemBuilder:
            (context, index) {
          final medicine =
          medicines[index];

          return Card(
            elevation: 0,
            margin:
            const EdgeInsets.only(
              bottom: 10,
            ),
            child: ListTile(
              leading:
              const CircleAvatar(
                child: Icon(
                  Icons.medication,
                ),
              ),
              title: Text(
                medicine.name,
                style:
                const TextStyle(
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${medicine.dosage} • ${medicine.time}\n${medicine.frequency}',
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}