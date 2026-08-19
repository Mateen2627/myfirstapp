import 'package:flutter/material.dart';

import '../models/medicine.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import 'add_medicine_screen.dart';
import 'edit_medicine_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<Medicine> medicines;

  final Future<void> Function() onDataChanged;

  const HomeScreen({
    super.key,
    required this.medicines,
    required this.onDataChanged,
  });

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState
    extends State<HomeScreen> {
  String todayDate() {
    final DateTime now = DateTime.now();

    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int get takenCount {
    return widget.medicines
        .where(
          (medicine) => medicine.isTaken,
    )
        .length;
  }

  int get remainingCount {
    return widget.medicines.length -
        takenCount;
  }

  double get progress {
    if (widget.medicines.isEmpty) {
      return 0;
    }

    return takenCount /
        widget.medicines.length;
  }

  TimeOfDay? parseTime(String time) {
    try {
      final String value =
      time.trim().toUpperCase();

      final RegExp regex = RegExp(
        r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
      );

      final Match? match =
      regex.firstMatch(value);

      if (match == null) {
        return null;
      }

      int hour =
      int.parse(match.group(1)!);

      final int minute =
      int.parse(match.group(2)!);

      final String? period =
      match.group(3);

      if (period == 'PM' &&
          hour != 12) {
        hour += 12;
      }

      if (period == 'AM' &&
          hour == 12) {
        hour = 0;
      }

      return TimeOfDay(
        hour: hour,
        minute: minute,
      );
    } catch (e) {
      return null;
    }
  }

  Medicine? get nextMedicine {
    final List<Medicine> remaining =
    widget.medicines
        .where(
          (medicine) =>
      !medicine.isTaken,
    )
        .toList();

    if (remaining.isEmpty) {
      return null;
    }

    final DateTime now =
    DateTime.now();

    Medicine? next;
    DateTime? nextTime;

    for (final medicine in remaining) {
      final TimeOfDay? time =
      parseTime(medicine.time);

      if (time == null) {
        continue;
      }

      DateTime medicineDate =
      DateTime(
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );

      if (medicineDate.isBefore(now)) {
        medicineDate =
            medicineDate.add(
              const Duration(days: 1),
            );
      }

      if (nextTime == null ||
          medicineDate.isBefore(nextTime)) {
        nextTime = medicineDate;
        next = medicine;
      }
    }

    return next;
  }

  String get greeting {
    final int hour =
        DateTime.now().hour;

    if (hour < 12) {
      return 'Good Morning!';
    }

    if (hour < 17) {
      return 'Good Afternoon!';
    }

    return 'Good Evening!';
  }

  Future<void> addMedicine() async {
    final Medicine? medicine =
    await Navigator.push<Medicine>(
      context,
      MaterialPageRoute(
        builder: (_) =>
        const AddMedicineScreen(),
      ),
    );

    if (medicine == null) {
      return;
    }

    widget.medicines.add(medicine);

    await StorageService.saveMedicines(
      widget.medicines,
    );

    final int index =
        widget.medicines.length - 1;

    final TimeOfDay? time =
    parseTime(medicine.time);

    if (time != null) {
      await NotificationService
          .scheduleMedicine(
        id: 1000 + index,
        medicineName: medicine.name,
        dosage: medicine.dosage,
        hour: time.hour,
        minute: time.minute,
      );
    }

    await widget.onDataChanged();

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Medicine added successfully',
        ),
      ),
    );
  }

  Future<void> editMedicine(
      int index,
      ) async {
    final Medicine? updated =
    await Navigator.push<Medicine>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditMedicineScreen(
              medicine:
              widget.medicines[index],
            ),
      ),
    );

    if (updated == null) {
      return;
    }

    await NotificationService
        .cancelMedicine(
      1000 + index,
    );

    widget.medicines[index] =
        updated;

    await StorageService.saveMedicines(
      widget.medicines,
    );

    final TimeOfDay? time =
    parseTime(updated.time);

    if (time != null) {
      await NotificationService
          .scheduleMedicine(
        id: 1000 + index,
        medicineName: updated.name,
        dosage: updated.dosage,
        hour: time.hour,
        minute: time.minute,
      );
    }

    await widget.onDataChanged();

    if (!mounted) return;

    setState(() {});
  }

  Future<void> deleteMedicine(
      int index,
      ) async {
    final bool? confirm =
    await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(
          'Delete Medicine?',
        ),
        content: Text(
          'Delete ${widget.medicines[index].name}?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(
                  context,
                  false,
                ),
            child: const Text(
              'Cancel',
            ),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(
                  context,
                  true,
                ),
            child: const Text(
              'Delete',
            ),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    await NotificationService
        .cancelMedicine(
      1000 + index,
    );

    widget.medicines.removeAt(index);

    await StorageService.saveMedicines(
      widget.medicines,
    );

    await widget.onDataChanged();

    if (!mounted) return;

    setState(() {});
  }

  Future<void> markTaken(
      int index,
      ) async {
    final Medicine medicine =
    widget.medicines[index];

    medicine.isTaken =
    !medicine.isTaken;

    medicine.takenDate =
    medicine.isTaken
        ? todayDate()
        : '';

    await StorageService.saveMedicines(
      widget.medicines,
    );

    await widget.onDataChanged();

    if (!mounted) return;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Medicine? next =
        nextMedicine;

    final int percentage =
    (progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MediReminder',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          20,
          15,
          20,
          100,
        ),
        children: [
          Text(
            greeting,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 5,
          ),

          Text(
            'Stay on track with your medicines',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 16,
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          // PROGRESS CARD
          Card(
            elevation: 0,
            child: Padding(
              padding:
              const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,
                    children: [
                      const Text(
                        "Today's Progress",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$percentage%',
                        style: const TextStyle(
                          color: Colors.teal,
                          fontSize: 20,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  Row(
                    children: [
                      SizedBox(
                        width: 85,
                        height: 85,
                        child: Stack(
                          alignment:
                          Alignment.center,
                          children: [
                            SizedBox(
                              width: 85,
                              height: 85,
                              child:
                              CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 8,
                              ),
                            ),
                            Text(
                              '$takenCount/${widget.medicines.length}',
                              style:
                              const TextStyle(
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(
                        width: 20,
                      ),

                      Expanded(
                        child: Text(
                          remainingCount == 0 &&
                              widget.medicines
                                  .isNotEmpty
                              ? 'All medicines completed! 🎉'
                              : '$remainingCount medicine${remainingCount == 1 ? '' : 's'} remaining',
                          style:
                          const TextStyle(
                            fontSize: 16,
                            fontWeight:
                            FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 18,
                  ),

                  ClipRRect(
                    borderRadius:
                    BorderRadius.circular(
                      10,
                    ),
                    child:
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          // NEXT MEDICINE
          if (next != null)
            Card(
              elevation: 0,
              child: ListTile(
                leading: CircleAvatar(
                  child: const Icon(
                    Icons.access_time,
                  ),
                ),
                title: const Text(
                  'Next Medicine',
                  style: TextStyle(
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  '${next.name} • ${next.dosage}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
                trailing: Text(
                  next.time,
                  style: const TextStyle(
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
              ),
            ),

          const SizedBox(
            height: 25,
          ),

          Row(
            mainAxisAlignment:
            MainAxisAlignment
                .spaceBetween,
            children: [
              const Text(
                "Today's Medicines",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              Text(
                '${widget.medicines.length}',
                style: TextStyle(
                  color:
                  Colors.grey.shade600,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          if (widget.medicines.isEmpty)
            Card(
              elevation: 0,
              child: Padding(
                padding:
                const EdgeInsets.all(30),
                child: Column(
                  children: [
                    Icon(
                      Icons
                          .medication_outlined,
                      size: 60,
                      color: Colors
                          .grey.shade400,
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    const Text(
                      'No medicines yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    const Text(
                      'Add your first medicine reminder.',
                      textAlign:
                      TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

          ...List.generate(
            widget.medicines.length,
                (index) {
              final Medicine medicine =
              widget.medicines[index];

              return Card(
                elevation: 0,
                margin:
                const EdgeInsets.only(
                  bottom: 10,
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      medicine.isTaken
                          ? Icons.check
                          : Icons.medication,
                    ),
                  ),

                  title: Text(
                    medicine.name,
                    style: TextStyle(
                      fontWeight:
                      FontWeight.bold,
                      decoration:
                      medicine.isTaken
                          ? TextDecoration
                          .lineThrough
                          : null,
                    ),
                  ),

                  subtitle: Text(
                    '${medicine.dosage} • ${medicine.time}',
                  ),

                  trailing: Row(
                    mainAxisSize:
                    MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () =>
                            editMedicine(
                              index,
                            ),
                        icon: const Icon(
                          Icons.edit_outlined,
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            markTaken(
                              index,
                            ),
                        icon: Icon(
                          medicine.isTaken
                              ? Icons
                              .check_circle
                              : Icons
                              .radio_button_unchecked,
                          color:
                          medicine.isTaken
                              ? Colors.green
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),

      floatingActionButton:
      FloatingActionButton.extended(
        onPressed: addMedicine,
        icon: const Icon(
          Icons.add,
        ),
        label: const Text(
          'Add Medicine',
        ),
      ),
    );
  }
}