import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// ============================================================
// NOTIFICATION PLUGIN
// ============================================================

final FlutterLocalNotificationsPlugin notifications =
FlutterLocalNotificationsPlugin();

// ============================================================
// MAIN
// ============================================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Start the Flutter application immediately.
  runApp(const MedicineReminderApp());

  // Initialize notifications separately so they cannot prevent
  // the application UI from opening.
  initializeNotifications();
}

// ============================================================
// INITIALIZE NOTIFICATIONS
// ============================================================

Future<void> initializeNotifications() async {
  try {
    tz.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
    InitializationSettings(
      android: androidSettings,
    );

    await notifications.initialize(
      settings: settings,
    );

    final androidPlugin =
    notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    debugPrint('Notifications initialized successfully');
  } catch (e) {
    debugPrint(
      'Notification initialization error: $e',
    );
  }
}

// ============================================================
// MEDICINE MODEL
// ============================================================

class Medicine {
  String id;
  String name;
  String dosage;
  String time;
  bool taken;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.time,
    required this.taken,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'time': time,
      'taken': taken,
    };
  }

  factory Medicine.fromJson(
      Map<String, dynamic> json,
      ) {
    return Medicine(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      dosage: json['dosage'] ?? '',
      time: json['time'] ?? '',
      taken: json['taken'] ?? false,
    );
  }
}

// ============================================================
// APP
// ============================================================

class MedicineReminderApp extends StatelessWidget {
  const MedicineReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Medicine Reminder',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        scaffoldBackgroundColor:
        const Color(0xFFF5F7FB),
      ),
      home: const MainScreen(),
    );
  }
}

// ============================================================
// MAIN SCREEN
// ============================================================

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() =>
      _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;

  List<Medicine> medicines = [];

  @override
  void initState() {
    super.initState();

    loadMedicines();
  }

  // ==========================================================
  // LOAD MEDICINES
  // ==========================================================

  Future<void> loadMedicines() async {
    final prefs =
    await SharedPreferences.getInstance();

    final savedData =
    prefs.getString('medicines');

    if (savedData == null) {
      return;
    }

    try {
      final List<dynamic> decodedData =
      jsonDecode(savedData);

      setState(() {
        medicines = decodedData
            .map(
              (item) => Medicine.fromJson(item),
        )
            .toList();
      });
    } catch (e) {
      debugPrint(
        'Error loading medicines: $e',
      );
    }
  }

  // ==========================================================
  // SAVE MEDICINES
  // ==========================================================

  Future<void> saveMedicines() async {
    final prefs =
    await SharedPreferences.getInstance();

    final data = medicines
        .map(
          (medicine) => medicine.toJson(),
    )
        .toList();

    await prefs.setString(
      'medicines',
      jsonEncode(data),
    );
  }

  // ==========================================================
  // CONVERT STRING TIME TO TIME OF DAY
  // ==========================================================

  TimeOfDay parseTime(
      String timeString,
      ) {
    try {
      final parts =
      timeString.split(' ');

      final timeParts =
      parts[0].split(':');

      int hour =
      int.parse(timeParts[0]);

      final minute =
      int.parse(timeParts[1]);

      final period =
      parts.length > 1
          ? parts[1].toUpperCase()
          : '';

      if (period == 'PM' && hour != 12) {
        hour += 12;
      }

      if (period == 'AM' && hour == 12) {
        hour = 0;
      }

      return TimeOfDay(
        hour: hour,
        minute: minute,
      );
    } catch (e) {
      return TimeOfDay.now();
    }
  }

  // ==========================================================
  // ADD MEDICINE
  // ==========================================================

  Future<void> addMedicine({
    required String name,
    required String dosage,
    required String time,
  }) async {
    final String id =
    DateTime.now()
        .millisecondsSinceEpoch
        .toString();

    final medicine = Medicine(
      id: id,
      name: name,
      dosage: dosage,
      time: time,
      taken: false,
    );

    setState(() {
      medicines.add(medicine);
    });

    await saveMedicines();

    // Schedule notification.
    try {
      final timeOfDay =
      parseTime(time);

      await scheduleMedicineNotification(
        id: int.parse(id),
        medicineName: name,
        dosage: dosage,
        time: timeOfDay,
      );

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(
              '$name reminder scheduled for $time',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint(
        'Notification scheduling error: $e',
      );
    }
  }

  // ==========================================================
  // SCHEDULE NOTIFICATION
  // ==========================================================

  Future<void> scheduleMedicineNotification({
    required int id,
    required String medicineName,
    required String dosage,
    required TimeOfDay time,
  }) async {
    final now =
    tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduledDate =
    tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    // If the selected time has already passed,
    // schedule it for tomorrow.
    if (scheduledDate.isBefore(now)) {
      scheduledDate =
          scheduledDate.add(
            const Duration(days: 1),
          );
    }

    const AndroidNotificationDetails
    androidDetails =
    AndroidNotificationDetails(
      'medicine_reminders',
      'Medicine Reminders',
      channelDescription:
      'Notifications for medicine reminders',
      importance:
      Importance.high,
      priority:
      Priority.high,
    );

    const NotificationDetails
    notificationDetails =
    NotificationDetails(
      android: androidDetails,
    );

    await notifications.zonedSchedule(
      id: id,
      title:
      'Medicine Reminder 💊',
      body:
      'Time to take $medicineName ($dosage)',
      scheduledDate:
      scheduledDate,
      notificationDetails:
      notificationDetails,
      androidScheduleMode:
      AndroidScheduleMode
          .inexactAllowWhileIdle,
      matchDateTimeComponents:
      DateTimeComponents.time,
    );
  }

  // ==========================================================
  // TOGGLE MEDICINE
  // ==========================================================

  Future<void> toggleMedicine(
      String id,
      ) async {
    setState(() {
      for (final medicine in medicines) {
        if (medicine.id == id) {
          medicine.taken =
          !medicine.taken;
          break;
        }
      }
    });

    await saveMedicines();
  }

  // ==========================================================
  // DELETE MEDICINE
  // ==========================================================

  Future<void> deleteMedicine(
      String id,
      ) async {
    setState(() {
      medicines.removeWhere(
            (medicine) =>
        medicine.id == id,
      );
    });

    try {
      await notifications.cancel(
        id: int.parse(id),
      );
    } catch (e) {
      debugPrint(
        'Error cancelling notification: $e',
      );
    }

    await saveMedicines();
  }

  // ==========================================================
  // CURRENT PAGE
  // ==========================================================

  Widget getCurrentPage() {
    if (selectedIndex == 0) {
      return HomeScreen(
        medicines: medicines,
        onToggle: toggleMedicine,
        onDelete: deleteMedicine,
        onAdd: addMedicine,
      );
    }

    if (selectedIndex == 1) {
      return DashboardScreen(
        medicines: medicines,
      );
    }

    return HistoryScreen(
      medicines: medicines,
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: getCurrentPage(),

      bottomNavigationBar:
      NavigationBar(
        selectedIndex:
        selectedIndex,

        onDestinationSelected:
            (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(
              Icons.home_outlined,
            ),
            selectedIcon:
            Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.bar_chart_outlined,
            ),
            selectedIcon:
            Icon(Icons.bar_chart),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.history_outlined,
            ),
            selectedIcon:
            Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen
    extends StatelessWidget {
  final List<Medicine> medicines;

  final Function(String) onToggle;
  final Function(String) onDelete;

  final Future<void> Function({
  required String name,
  required String dosage,
  required String time,
  }) onAdd;

  const HomeScreen({
    super.key,
    required this.medicines,
    required this.onToggle,
    required this.onDelete,
    required this.onAdd,
  });

  Future<void> openAddMedicine(
      BuildContext context,
      ) async {
    final result =
    await Navigator.push<Medicine>(
      context,
      MaterialPageRoute(
        builder: (context) =>
        const AddMedicineScreen(),
      ),
    );

    if (result != null) {
      await onAdd(
        name: result.name,
        dosage: result.dosage,
        time: result.time,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total =
        medicines.length;

    final taken =
        medicines.where(
              (medicine) =>
          medicine.taken,
        ).length;

    final progress =
    total == 0
        ? 0.0
        : taken / total;

    return SafeArea(
      child: Padding(
        padding:
        const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                    children: [
                      const Text(
                        'Medicine Reminder',
                        style:
                        TextStyle(
                          fontSize: 27,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Text(
                        'Stay on track with your medicines',
                        style:
                        TextStyle(
                          color: Colors
                              .grey
                              .shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                FloatingActionButton.small(
                  onPressed: () {
                    openAddMedicine(
                      context,
                    );
                  },
                  child:
                  const Icon(
                    Icons.add,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 20,
            ),

            // PROGRESS CARD
            Card(
              elevation: 0,
              shape:
              RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(
                  20,
                ),
              ),

              child: Padding(
                padding:
                const EdgeInsets.all(
                  20,
                ),

                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding:
                          const EdgeInsets
                              .all(
                            12,
                          ),

                          decoration:
                          BoxDecoration(
                            color: Colors
                                .blue
                                .withOpacity(
                              0.1,
                            ),
                            shape:
                            BoxShape
                                .circle,
                          ),

                          child:
                          const Icon(
                            Icons.medication,
                            color:
                            Colors.blue,
                            size: 28,
                          ),
                        ),

                        const SizedBox(
                          width: 15,
                        ),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                            children: [
                              const Text(
                                "Today's Progress",
                                style:
                                TextStyle(
                                  fontSize:
                                  17,
                                  fontWeight:
                                  FontWeight
                                      .bold,
                                ),
                              ),
                              const SizedBox(
                                height: 5,
                              ),
                              Text(
                                '$taken of $total medicines taken',
                                style:
                                TextStyle(
                                  color: Colors
                                      .grey
                                      .shade600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Text(
                          '${(progress * 100).round()}%',
                          style:
                          const TextStyle(
                            fontSize: 22,
                            fontWeight:
                            FontWeight
                                .bold,
                            color:
                            Colors.blue,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 9,
                      borderRadius:
                      BorderRadius
                          .circular(
                        10,
                      ),
                    ),
                  ],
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
                  style:
                  TextStyle(
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                Text(
                  '$total medicines',
                  style:
                  TextStyle(
                    color: Colors
                        .grey
                        .shade600,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 12,
            ),

            Expanded(
              child: medicines.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment:
                  MainAxisAlignment
                      .center,
                  children: [
                    Icon(
                      Icons
                          .medication_outlined,
                      size: 70,
                      color: Colors
                          .grey
                          .shade400,
                    ),

                    const SizedBox(
                      height: 15,
                    ),

                    Text(
                      'No medicines added',
                      style:
                      TextStyle(
                        fontSize:
                        18,
                        color: Colors
                            .grey
                            .shade600,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    const Text(
                      'Tap + to add a medicine',
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                itemCount:
                medicines.length,

                itemBuilder:
                    (context, index) {
                  final medicine =
                  medicines[
                  index];

                  return MedicineCard(
                    medicine:
                    medicine,
                    onToggle:
                    onToggle,
                    onDelete:
                    onDelete,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MEDICINE CARD
// ============================================================

class MedicineCard
    extends StatelessWidget {
  final Medicine medicine;

  final Function(String) onToggle;
  final Function(String) onDelete;

  const MedicineCard({
    super.key,
    required this.medicine,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,

      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),

      shape:
      RoundedRectangleBorder(
        borderRadius:
        BorderRadius.circular(
          18,
        ),
      ),

      child: ListTile(
        contentPadding:
        const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 8,
        ),

        leading: GestureDetector(
          onTap: () {
            onToggle(
              medicine.id,
            );
          },

          child: Container(
            width: 48,
            height: 48,

            decoration:
            BoxDecoration(
              color: medicine.taken
                  ? Colors.green
                  .withOpacity(
                0.15,
              )
                  : Colors.blue
                  .withOpacity(
                0.1,
              ),

              shape:
              BoxShape.circle,
            ),

            child: Icon(
              medicine.taken
                  ? Icons.check
                  : Icons.medication,

              color: medicine.taken
                  ? Colors.green
                  : Colors.blue,
            ),
          ),
        ),

        title: Text(
          medicine.name,

          style: TextStyle(
            fontSize: 17,
            fontWeight:
            FontWeight.bold,

            decoration:
            medicine.taken
                ? TextDecoration
                .lineThrough
                : null,
          ),
        ),

        subtitle: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,

          children: [
            const SizedBox(
              height: 4,
            ),

            Text(
              medicine.dosage,
            ),

            const SizedBox(
              height: 4,
            ),

            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 15,
                ),

                const SizedBox(
                  width: 4,
                ),

                Text(
                  medicine.time,
                ),
              ],
            ),
          ],
        ),

        trailing: IconButton(
          icon: const Icon(
            Icons.delete_outline,
            color: Colors.red,
          ),

          onPressed: () {
            showDialog(
              context: context,

              builder: (context) {
                return AlertDialog(
                  title:
                  const Text(
                    'Delete medicine?',
                  ),

                  content: Text(
                    'Delete ${medicine.name}?',
                  ),

                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },

                      child:
                      const Text(
                        'Cancel',
                      ),
                    ),

                    TextButton(
                      onPressed: () {
                        onDelete(
                          medicine.id,
                        );

                        Navigator.pop(
                          context,
                        );
                      },

                      child:
                      const Text(
                        'Delete',
                        style:
                        TextStyle(
                          color:
                          Colors.red,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// ADD MEDICINE SCREEN
// ============================================================

class AddMedicineScreen
    extends StatefulWidget {
  const AddMedicineScreen({
    super.key,
  });

  @override
  State<AddMedicineScreen>
  createState() =>
      _AddMedicineScreenState();
}

class _AddMedicineScreenState
    extends State<AddMedicineScreen> {
  final nameController =
  TextEditingController();

  final dosageController =
  TextEditingController();

  TimeOfDay selectedTime =
  TimeOfDay.now();

  @override
  void dispose() {
    nameController.dispose();
    dosageController.dispose();

    super.dispose();
  }

  // ==========================================================
  // TIME PICKER
  // ==========================================================

  Future<void> selectTime() async {
    final pickedTime =
    await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (pickedTime != null) {
      setState(() {
        selectedTime =
            pickedTime;
      });
    }
  }

  // ==========================================================
  // SAVE
  // ==========================================================

  void saveMedicine() {
    final name =
    nameController.text.trim();

    final dosage =
    dosageController.text.trim();

    if (name.isEmpty ||
        dosage.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter medicine name and dosage',
          ),
        ),
      );

      return;
    }

    final medicine =
    Medicine(
      id: DateTime.now()
          .millisecondsSinceEpoch
          .toString(),

      name: name,

      dosage: dosage,

      time:
      selectedTime.format(
        context,
      ),

      taken: false,
    );

    Navigator.pop(
      context,
      medicine,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Add Medicine',
        ),
      ),

      body:
      SingleChildScrollView(
        padding:
        const EdgeInsets.all(
          20,
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,

          children: [
            const Text(
              'Medicine Information',

              style:
              TextStyle(
                fontSize: 24,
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
              InputDecoration(
                labelText:
                'Medicine Name',

                hintText:
                'e.g. Panadol',

                prefixIcon:
                const Icon(
                  Icons.medication,
                ),

                border:
                OutlineInputBorder(
                  borderRadius:
                  BorderRadius
                      .circular(
                    15,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            TextField(
              controller:
              dosageController,

              decoration:
              InputDecoration(
                labelText:
                'Dosage',

                hintText:
                'e.g. 500 mg',

                prefixIcon:
                const Icon(
                  Icons.science_outlined,
                ),

                border:
                OutlineInputBorder(
                  borderRadius:
                  BorderRadius
                      .circular(
                    15,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            Card(
              elevation: 0,

              child: ListTile(
                leading:
                const Icon(
                  Icons.access_time,
                  color:
                  Colors.blue,
                ),

                title:
                const Text(
                  'Reminder Time',
                ),

                subtitle:
                Text(
                  selectedTime
                      .format(
                    context,
                  ),

                  style:
                  const TextStyle(
                    fontSize: 17,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                trailing:
                FilledButton(
                  onPressed:
                  selectTime,

                  child:
                  const Text(
                    'Change',
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 30,
            ),

            SizedBox(
              width:
              double.infinity,

              height: 55,

              child:
              FilledButton.icon(
                onPressed:
                saveMedicine,

                icon:
                const Icon(
                  Icons.save,
                ),

                label:
                const Text(
                  'Save Medicine',

                  style:
                  TextStyle(
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DASHBOARD / PROGRESS
// ============================================================

class DashboardScreen
    extends StatelessWidget {
  final List<Medicine> medicines;

  const DashboardScreen({
    super.key,
    required this.medicines,
  });

  @override
  Widget build(BuildContext context) {
    final total =
        medicines.length;

    final taken =
        medicines.where(
              (medicine) =>
          medicine.taken,
        ).length;

    final remaining =
        total - taken;

    final progress =
    total == 0
        ? 0.0
        : taken / total;

    return SafeArea(
      child: Padding(
        padding:
        const EdgeInsets.all(
          20,
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,

          children: [
            const Text(
              'Progress',

              style:
              TextStyle(
                fontSize: 28,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 5,
            ),

            Text(
              'Your medicine progress today',

              style:
              TextStyle(
                color: Colors
                    .grey
                    .shade600,
              ),
            ),

            const SizedBox(
              height: 30,
            ),

            Center(
              child: SizedBox(
                width: 190,
                height: 190,

                child: Stack(
                  alignment:
                  Alignment.center,

                  children: [
                    SizedBox(
                      width: 190,
                      height: 190,

                      child:
                      CircularProgressIndicator(
                        value:
                        progress,

                        strokeWidth:
                        16,
                      ),
                    ),

                    Column(
                      mainAxisSize:
                      MainAxisSize
                          .min,

                      children: [
                        Text(
                          '${(progress * 100).round()}%',

                          style:
                          const TextStyle(
                            fontSize:
                            38,
                            fontWeight:
                            FontWeight
                                .bold,
                          ),
                        ),

                        Text(
                          'Completed',

                          style:
                          TextStyle(
                            color: Colors
                                .grey
                                .shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(
              height: 30,
            ),

            Row(
              children: [
                Expanded(
                  child:
                  ProgressStatCard(
                    title: 'Total',
                    value:
                    '$total',
                    icon:
                    Icons.medication,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child:
                  ProgressStatCard(
                    title: 'Taken',
                    value:
                    '$taken',
                    icon:
                    Icons.check_circle,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child:
                  ProgressStatCard(
                    title:
                    'Remaining',
                    value:
                    '$remaining',
                    icon:
                    Icons.schedule,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PROGRESS CARD
// ============================================================

class ProgressStatCard
    extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const ProgressStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,

      child: Padding(
        padding:
        const EdgeInsets.symmetric(
          vertical: 18,
          horizontal: 5,
        ),

        child: Column(
          children: [
            Icon(
              icon,
              color:
              Colors.blue,
            ),

            const SizedBox(
              height: 7,
            ),

            Text(
              value,

              style:
              const TextStyle(
                fontSize: 22,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            Text(
              title,

              style:
              TextStyle(
                fontSize: 12,
                color: Colors
                    .grey
                    .shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HISTORY SCREEN
// ============================================================

class HistoryScreen
    extends StatelessWidget {
  final List<Medicine> medicines;

  const HistoryScreen({
    super.key,
    required this.medicines,
  });

  @override
  Widget build(BuildContext context) {
    final taken =
        medicines.where(
              (medicine) =>
          medicine.taken,
        ).length;

    final pending =
        medicines.where(
              (medicine) =>
          !medicine.taken,
        ).length;

    return SafeArea(
      child: Padding(
        padding:
        const EdgeInsets.all(
          20,
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,

          children: [
            const Text(
              'History',

              style:
              TextStyle(
                fontSize: 28,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 5,
            ),

            Text(
              'Your medicine activity',

              style:
              TextStyle(
                color: Colors
                    .grey
                    .shade600,
              ),
            ),

            const SizedBox(
              height: 25,
            ),

            Row(
              children: [
                Expanded(
                  child:
                  HistorySummaryCard(
                    title: 'Taken',
                    value:
                    '$taken',
                    icon:
                    Icons.check_circle,
                    iconColor:
                    Colors.green,
                  ),
                ),

                const SizedBox(
                  width: 12,
                ),

                Expanded(
                  child:
                  HistorySummaryCard(
                    title:
                    'Pending',
                    value:
                    '$pending',
                    icon:
                    Icons.schedule,
                    iconColor:
                    Colors.orange,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 25,
            ),

            const Text(
              'Medicine Records',

              style:
              TextStyle(
                fontSize: 20,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 12,
            ),

            Expanded(
              child: medicines.isEmpty
                  ? const Center(
                child: Text(
                  'No medicine history yet.',
                ),
              )
                  : ListView.builder(
                itemCount:
                medicines.length,

                itemBuilder:
                    (context, index) {
                  final medicine =
                  medicines[
                  index];

                  return Card(
                    elevation: 0,

                    margin:
                    const EdgeInsets
                        .only(
                      bottom: 10,
                    ),

                    child:
                    ListTile(
                      leading:
                      CircleAvatar(
                        child:
                        Icon(
                          medicine
                              .taken
                              ? Icons
                              .check
                              : Icons
                              .schedule,
                        ),
                      ),

                      title:
                      Text(
                        medicine
                            .name,

                        style:
                        const TextStyle(
                          fontWeight:
                          FontWeight
                              .bold,
                        ),
                      ),

                      subtitle:
                      Text(
                        '${medicine.dosage} • ${medicine.time}',
                      ),

                      trailing:
                      Text(
                        medicine.taken
                            ? 'Taken'
                            : 'Pending',

                        style:
                        TextStyle(
                          fontWeight:
                          FontWeight
                              .bold,

                          color: medicine
                              .taken
                              ? Colors
                              .green
                              : Colors
                              .orange,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HISTORY SUMMARY CARD
// ============================================================

class HistorySummaryCard
    extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;

  const HistorySummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,

      child: Padding(
        padding:
        const EdgeInsets.all(
          18,
        ),

        child: Row(
          children: [
            CircleAvatar(
              backgroundColor:
              iconColor.withOpacity(
                0.12,
              ),

              child: Icon(
                icon,
                color: iconColor,
              ),
            ),

            const SizedBox(
              width: 12,
            ),

            Column(
              crossAxisAlignment:
              CrossAxisAlignment
                  .start,

              children: [
                Text(
                  value,

                  style:
                  const TextStyle(
                    fontSize: 22,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                Text(
                  title,

                  style:
                  TextStyle(
                    color: Colors
                        .grey
                        .shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}