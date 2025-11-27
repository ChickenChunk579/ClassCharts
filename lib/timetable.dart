import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';

class TimetableTab extends StatefulWidget {
  const TimetableTab({super.key});

  @override
  State<TimetableTab> createState() => _TimetableTabState();
}

class _TimetableTabState extends State<TimetableTab> {
  final Map<String, List<dynamic>> _weekCache = {}; // cache per date
  List<String> _availableDates = [];
  String? _selectedDate;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initTimetable();
  }

  Future<void> _initTimetable() async {
    final client = Provider.of<StudentClient?>(context, listen: false);
    if (client == null) return;

    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _fetchWeekTimetable(client, todayIso);
  }

  // Fetch all available dates in the week, cache them
  Future<void> _fetchWeekTimetable(StudentClient client, String date) async {
    setState(() => _loading = true);

    try {
      // Get timetable for the week containing 'date'
      final data = await client.getLessons(date: date);

      final dates =
          (data['meta']?['timetable_dates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];

      // Cache lessons per day
      for (var lesson in (data['data'] ?? [])) {
        final lessonDate = lesson['date'];
        _weekCache.putIfAbsent(lessonDate, () => []);
        _weekCache[lessonDate]!.add(lesson);
      }

      setState(() {
        _availableDates = dates;
        _selectedDate = _weekCache.containsKey(date)
            ? date
            : dates.isNotEmpty
            ? dates.first
            : date;
        _loading = false;
      });
    } catch (e) {
      print("Error fetching timetable: $e");
      setState(() => _loading = false);
    }
  }

  Future<void> _selectDate(String date) async {
    final client = Provider.of<StudentClient?>(context, listen: false);
    if (client == null) return;

    // If we already have lessons cached for this date, just switch
    if (_weekCache.containsKey(date)) {
      setState(() => _selectedDate = date);
      return;
    }

    // Otherwise, fetch timetable for that date (could be new week)
    await _fetchWeekTimetable(client, date);
  }

  void _pickDate() async {
    final initialDate = _selectedDate != null
        ? DateTime.parse(_selectedDate!)
        : DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      final isoDate = DateFormat('yyyy-MM-dd').format(picked);
      await _selectDate(isoDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_selectedDate == null)
      return const Center(child: Text("No timetable available."));

    final lessonsForDay = _weekCache[_selectedDate!] ?? [];

    return Column(
      children: [
        // Date selector row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: _availableDates.map((date) {
              final isSelected = date == _selectedDate;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(
                    DateFormat('EEE dd/MM').format(DateTime.parse(date)),
                  ),
                  selected: isSelected,
                  onSelected: (_) => _selectDate(date),
                ),
              );
            }).toList(),
          ),
        ),

        // Pick date button
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: const Text("Pick a date"),
          ),
        ),

        // Lessons list
        Expanded(
          child: lessonsForDay.isEmpty
              ? const Center(child: Text("No lessons for this day."))
              : ListView.builder(
                  itemCount: lessonsForDay.length,
                  itemBuilder: (context, index) {
                    final lesson = lessonsForDay[index];
                    final startTime = DateTime.parse(lesson['start_time']);
                    final endTime = DateTime.parse(lesson['end_time']);
                    final formattedTime =
                        "${DateFormat.Hm().format(startTime)} - ${DateFormat.Hm().format(endTime)}";

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          "${lesson['lesson_name']} (${lesson['subject_name']})",
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Teacher: ${lesson['teacher_name']}"),
                            Text("Room: ${lesson['room_name']}"),
                            Text("Period: ${lesson['period_name']}"),
                            Text("Time: $formattedTime"),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
