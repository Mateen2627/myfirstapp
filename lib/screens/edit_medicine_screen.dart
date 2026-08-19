import 'package:flutter/material.dart';

import '../models/medicine.dart';

class EditMedicineScreen
    extends StatefulWidget {
  final Medicine medicine;

  const EditMedicineScreen({
    super.key,
    required this.medicine,
  });

  @override
  State<EditMedicineScreen> createState() =>
      _EditMedicineScreenState();
}

class _EditMedicineScreenState
    extends State<EditMedicineScreen> {
  late TextEditingController nameController;
  late TextEditingController dosageController;
  late TextEditingController timeController;

  late String frequency;

  final frequencies = [
    'Every day',
    'Once a day',
    'Twice a day',
    'Three times a day',
    'Weekly',
  ];

  @override
  void initState() {
    super.initState();

    nameController =
        TextEditingController(
          text: widget.medicine.name,
        );

    dosageController =
        TextEditingController(
          text: widget.medicine.dosage,
        );

    timeController =
        TextEditingController(
          text: widget.medicine.time,
        );

    frequency =
        widget.medicine.frequency;
  }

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
      initialTime:
      TimeOfDay.now(),
    );

    if (time != null) {
      timeController.text =
          time.format(context);
    }
  }

  void update() {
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
        isTaken:
        widget.medicine.isTaken,
        takenDate:
        widget.medicine.takenDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Medicine',
        ),
      ),
      body: ListView(
        padding:
        const EdgeInsets.all(20),
        children: [
          const Text(
            'Update Medicine',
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
              onPressed: update,
              icon: const Icon(
                Icons.update,
              ),
              label: const Text(
                'Update Medicine',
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