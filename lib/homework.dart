import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';
import 'package:intl/intl.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:url_launcher/url_launcher.dart';

class Homework {
  final int id;
  final String lesson;
  final String subject;
  final String teacher;
  final String homeworkType;
  final String title;
  final String description;
  final DateTime issueDate;
  final DateTime dueDate;
  bool isCompleted; // made mutable
  final List<Attachment> attachments;
  final List<ValidatedLink> links;

  Homework({
    required this.id,
    required this.lesson,
    required this.subject,
    required this.teacher,
    required this.homeworkType,
    required this.title,
    required this.description,
    required this.issueDate,
    required this.dueDate,
    required this.isCompleted,
    this.attachments = const [],
    this.links = const [],
  });

  factory Homework.fromJson(Map<String, dynamic> json) {
    return Homework(
      id: json['status']['id'] ?? 0,
      lesson: json['lesson'] ?? "",
      subject: json['subject'] ?? "",
      teacher: json['teacher'] ?? "",
      homeworkType: json['homework_type'] ?? "",
      title: json['title'] ?? "",
      description: json['description'] ?? "",
      issueDate: DateTime.parse(
        json['issue_date'] ?? DateTime.now().toIso8601String(),
      ),
      dueDate: DateTime.parse(
        json['due_date'] ?? DateTime.now().toIso8601String(),
      ),
      isCompleted: json['status']?['ticked'] == "yes",
      attachments:
          (json['validated_attachments'] as List<dynamic>?)
              ?.map((a) => Attachment.fromJson(a))
              .toList() ??
          [],
      links:
          (json['validated_links'] as List<dynamic>?)
              ?.map((l) => ValidatedLink.fromJson(l))
              .toList() ??
          [],
    );
  }
}

class Attachment {
  final String filename;
  final String url;

  Attachment({required this.filename, required this.url});

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      filename: json['filename'] ?? "",
      url: json['validated_file'] ?? json['file'] ?? "",
    );
  }
}

class ValidatedLink {
  final String link;
  final String validatedLink;

  ValidatedLink({required this.link, required this.validatedLink});

  factory ValidatedLink.fromJson(Map<String, dynamic> json) {
    return ValidatedLink(
      link: json['link'] ?? "",
      validatedLink: json['validated_link'] ?? "",
    );
  }
}

class HomeworkTab extends StatefulWidget {
  const HomeworkTab({super.key});

  @override
  State<HomeworkTab> createState() => _HomeworkTabState();
}

class _HomeworkTabState extends State<HomeworkTab> {
  late Future<List<Homework>> _homeworkFuture;
  List<Homework> _homeworkList = [];

  Future<List<Homework>> _fetchHomework(StudentClient client) async {
    try {
      final data = await client.getHomeworks(); // API call
      _homeworkList = (data['data'] as List<dynamic>)
          .map((item) => Homework.fromJson(item))
          .toList();
      return _homeworkList;
    } catch (e) {
      print("Error fetching homework: $e");
      return [];
    }
  }

  void _toggleHomework(Homework hw, StudentClient client) async {
    final response = await client.toggleHomework(hw.id);
    if (response['success'] == 1) {
      setState(() {
        hw.isCompleted = !hw.isCompleted;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to update homework")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final client = Provider.of<StudentClient?>(context, listen: false);
    if (client != null) {
      _homeworkFuture = _fetchHomework(client);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = Provider.of<StudentClient?>(context);
    if (client == null) return const Center(child: CircularProgressIndicator());

    return FutureBuilder<List<Homework>>(
      future: _homeworkFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final homeworkList = snapshot.data ?? [];
        if (homeworkList.isEmpty) {
          return const Center(child: Text("No homework available."));
        }

        // Separate into ToDo and Completed
        final toDoList = homeworkList.where((h) => !h.isCompleted).toList();
        final completedList = homeworkList.where((h) => h.isCompleted).toList();

        return ListView(
          children: [
            _buildCategoryTile("To Do", toDoList, client),
            _buildCategoryTile("Completed", completedList, client),
          ],
        );
      },
    );
  }

  Widget _buildCategoryTile(
    String category,
    List<Homework> list,
    StudentClient client,
  ) {
    return ExpansionTile(
      title: Text(
        "$category (${list.length})",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      initiallyExpanded: category == "To Do",
      children: list.map((hw) => _buildHomeworkItem(hw, client)).toList(),
    );
  }

  Widget _buildHomeworkItem(Homework hw, StudentClient client) {
    return ListTile(
      leading: Checkbox(
        value: hw.isCompleted,
        onChanged: (_) => _toggleHomework(hw, client),
      ),
      title: Text(hw.title),
      subtitle: Text(hw.teacher),
      onTap: () => _showHomeworkDetails(hw, client),
    );
  }

  void _showHomeworkDetails(Homework hw, StudentClient client) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStatePopup) {
          return AlertDialog(
            title: Row(
              children: [
                Expanded(child: Text(hw.title)),
                Checkbox(
                  value: hw.isCompleted,
                  onChanged: (_) async {
                    final response = await client.toggleHomework(hw.id);
                    if (response['success'] == 1) {
                      setState(() {
                        hw.isCompleted = !hw.isCompleted;
                      });
                      setStatePopup(() {
                        hw.isCompleted = !hw.isCompleted;
                      });
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Failed to update homework"),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Lesson: ${hw.lesson}"),
                  Text("Teacher: ${hw.teacher}"),
                  Text("Type: ${hw.homeworkType}"),
                  Text(
                    "Issue Date: ${DateFormat('dd/MM/yyyy').format(hw.issueDate)}",
                  ),
                  Text(
                    "Due Date: ${DateFormat('dd/MM/yyyy').format(hw.dueDate)}",
                  ),
                  const SizedBox(height: 8),
                  Html(data: hw.description),
                  const SizedBox(height: 8),
                  if (hw.attachments.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: hw.attachments.map((a) {
                        return TextButton.icon(
                          onPressed: () => _launchURL(a.url),
                          icon: const Icon(Icons.attachment),
                          label: Text(a.filename),
                        );
                      }).toList(),
                    ),
                  if (hw.links.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: hw.links.map((l) {
                        return TextButton.icon(
                          onPressed: () => _launchURL(l.validatedLink),
                          icon: const Icon(Icons.link),
                          label: Text(l.link),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Could not launch URL")));
    }
  }
}
