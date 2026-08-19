import 'package:flutter/material.dart';

import '../models/medicine.dart';

class AddMedicineScreen
    extends StatefulWidget {
  const AddMedicineScreen({
    super.key,
  });

  @override
  State<AddMedicineScreen> createState() =>
      _AddMedicineScreenState();
}

class _AddMedicineScreenState
    extends State<AddMedicineScreen> {
  final nameController =
  TextEditingController();

  final dosageController =
  TextEditingController();

  final timeController =
  TextEditingController();

  String frequency = 'Every day';

  final frequencies = [
    'Every day',
    'Once a day',
    'Twice a day',
    'Three times a day',
    'Weekly',
  ];

  @override
  void dispose() {
    nameController.dispose();
    dosageController.dispose();
    timeController.dispose();
    super.dispose();
  }

  Future<void> selectTime() async {
    final TimeOfDay? time =
    await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time != null) {
      timeController.text =
          time.format(context);
    }
  }

  void save() {
    if (nameController.text
        .trim()
        .isEmpty ||
        dosageController.text
            .trim()
            .isEmpty ||
        timeController.text
            .trim()
            .isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill all fields',
          ),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      Medicine(
        name:
        nameController.text.trim(),
        dosage:
        dosageController.text.trim(),
        time:
        timeController.text.trim(),
        frequency: frequency,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Medicine',
        ),
      ),
      body: ListView(
        padding:
        const EdgeInsets.all(20),
        children: [
          const Text(
            'Medicine Details',
            style: TextStyle(
              fontSize: 27,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 25,
          ),

          TextField(
            controller:
            nameController,
            decoration:
            const InputDecoration(
              labelText:
              'Medicine Name',
              hintText:
              'e.g. Paracetamol',
              prefixIcon:
              Icon(Icons.medication),
              border:
              OutlineInputBorder(),
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          TextField(
            controller:
            dosageController,
            decoration:
            const InputDecoration(
              labelText: 'Dosage',
              hintText: 'e.g. 500 mg',
              prefixIcon: Icon(
                Icons.medical_information,
              ),
              border:
              OutlineInputBorder(),
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          TextField(
            controller:
            timeController,
            readOnly: true,
            onTap: selectTime,
            decoration:
            const InputDecoration(
              labelText:
              'Reminder Time',
              prefixIcon:
              Icon(Icons.access_time),
              suffixIcon:
              Icon(Icons.arrow_drop_down),
              border:
              OutlineInputBorder(),
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          DropdownButtonFormField<
              String>(
            initialValue: frequency,
            decoration:
            const InputDecoration(
              labelText: 'Frequency',
              prefixIcon:
              Icon(Icons.repeat),
              border:
              OutlineInputBorder(),
            ),
            items: frequencies
                .map(
                  (item) =>
                  DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  ),
            )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  frequency =
                      value;
                });
              }
            },
          ),

          const SizedBox(
            height: 30,
          ),

          SizedBox(
            height: 55,
            child:
            FilledButton.icon(
              onPressed: save,
              icon: const Icon(
                Icons.save,
              ),
              label: const Text(
                'Save Medicine',
                style: TextStyle(
                  fontSize: 17,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}