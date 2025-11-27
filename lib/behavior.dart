import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class BehaviorPieChart extends StatefulWidget {
  final PointSummary summary;

  const BehaviorPieChart({super.key, required this.summary});

  @override
  State<BehaviorPieChart> createState() => _BehaviorPieChartState();
}

class _BehaviorPieChartState extends State<BehaviorPieChart> {
  String? hoveredReason;
  Offset? touchPosition;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sections = <PieChartSectionData>[];

        // Positive reasons
        widget.summary.positiveReasons.forEach((reason, count) {
          sections.add(
            PieChartSectionData(
              value: count.toDouble(),
              color: Colors.green.shade400,
              title: '',
              radius: constraints.maxWidth * 0.1, // optional: small emphasis
            ),
          );
        });

        // Negative reasons
        widget.summary.negativeReasons.forEach((reason, count) {
          sections.add(
            PieChartSectionData(
              value: count.toDouble(),
              color: Colors.red.shade400,
              title: '',
              radius: 50, // same radius for all slices
            ),
          );
        });

        // Wrap in SizedBox to control overall size
        return SizedBox(
          width: constraints.maxWidth * 0.5, // desired width of the pie chart
          height:
              constraints.maxHeight * 0.5, // desired height of the pie chart
          child: Stack(
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 0,
                  sectionsSpace: 2,
                  borderData: FlBorderData(show: false),
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (response != null &&
                          response.touchedSection != null &&
                          event is FlTapUpEvent) {
                        final index =
                            response.touchedSection!.touchedSectionIndex;
                        setState(() {
                          if (index < widget.summary.positiveReasons.length) {
                            hoveredReason =
                                "${widget.summary.positiveReasons.keys.elementAt(index)}: ${widget.summary.positiveReasons.values.elementAt(index)}";
                          } else {
                            final negIndex =
                                index - widget.summary.positiveReasons.length;
                            hoveredReason =
                                "${widget.summary.negativeReasons.keys.elementAt(negIndex)}: ${widget.summary.negativeReasons.values.elementAt(negIndex)}";
                          }
                          touchPosition = event.localPosition;
                        });
                      } else {
                        setState(() {
                          hoveredReason = null;
                          touchPosition = null;
                        });
                      }
                    },
                  ),
                ),
              ),
              if (hoveredReason != null && touchPosition != null)
                Positioned(
                  left: touchPosition!.dx + 10,
                  top: touchPosition!.dy - 20,
                  child: Material(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(5),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      child: Text(
                        hoveredReason!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class BehaviorTab extends StatefulWidget {
  const BehaviorTab({super.key});

  @override
  State<BehaviorTab> createState() => _BehaviorTabState();
}

class _BehaviorTabState extends State<BehaviorTab> {
  DateTime? _fromDate;
  DateTime? _toDate;

  PointSummary? _cachedSummary; // in-memory cache

  @override
  void initState() {
    super.initState();
    _toDate = DateTime.now();
    _fromDate = DateTime(_toDate!.year, _toDate!.month - 3, _toDate!.day);
  }

  Future<PointSummary?> _fetchBehavior(StudentClient client) async {
    // Return cached data if available
    if (_cachedSummary != null) return _cachedSummary;

    if (_fromDate == null || _toDate == null) return null;

    try {
      final behaviourData = await client.getBehaviour(
        from: _fromDate!.toIso8601String().split('T')[0],
        to: _toDate!.toIso8601String().split('T')[0],
      );
      final summary = PointSummary.fromJson(behaviourData);
      _cachedSummary = summary; // cache it
      return summary;
    } catch (e) {
      print("Error fetching behavior: $e");
      return null;
    }
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final initialDate = isFrom
        ? _fromDate ?? DateTime.now()
        : _toDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isFrom)
          _fromDate = picked;
        else
          _toDate = picked;

        // Clear cache to fetch new data for new date range
        _cachedSummary = null;
      });
    }
  }

  Future<void> _refreshBehavior() async {
    setState(() {
      _cachedSummary = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final client = Provider.of<StudentClient?>(context);
    if (client == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refreshBehavior,
      child: Column(
        children: [
          // Date pickers
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => _selectDate(context, true),
                  child: Text(
                    _fromDate == null
                        ? "From"
                        : "From: ${DateFormat('dd/MM/yyyy').format(_fromDate!)}",
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () => _selectDate(context, false),
                  child: Text(
                    _toDate == null
                        ? "To"
                        : "To: ${DateFormat('dd/MM/yyyy').format(_toDate!)}",
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<PointSummary?>(
              future: _fetchBehavior(client),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasData && snapshot.data != null) {
                  final summary = snapshot.data!;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(child: BehaviorPieChart(summary: summary)),
                      const SizedBox(height: 16),
                      Text(
                        "Total Positive Points: ${summary.totalPositive}",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }
                return const Center(child: Text("No behavior data available."));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class PointSummary {
  final int totalPositive;
  final int totalNegative;
  final Map<String, int> positiveReasons;
  final Map<String, int> negativeReasons;

  PointSummary({
    required this.totalPositive,
    required this.totalNegative,
    required this.positiveReasons,
    required this.negativeReasons,
  });

  factory PointSummary.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final timeline = data['timeline'] as List<dynamic>;
    int totalPositive = 0;
    int totalNegative = 0;
    for (final month in timeline) {
      totalPositive += month['positive'] as int;
      totalNegative += month['negative'] as int;
    }

    final positiveReasons = Map<String, int>.from(
      (data['positive_reasons'] ?? {}) as Map<String, dynamic>,
    );
    final negativeReasons = Map<String, int>.from(
      (data['negative_reasons'] ?? {}) as Map<String, dynamic>,
    );

    return PointSummary(
      totalPositive: totalPositive,
      totalNegative: totalNegative,
      positiveReasons: positiveReasons,
      negativeReasons: negativeReasons,
    );
  }
}
