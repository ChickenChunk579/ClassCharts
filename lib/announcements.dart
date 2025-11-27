import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';
import 'package:intl/intl.dart';
import 'package:flutter_html/flutter_html.dart';

class Announcement {
  final String title;
  final String content;
  final DateTime date;
  final String teacherName;
  final String schoolName;
  final String? schoolLogo;
  final List<Attachment> attachments;

  Announcement({
    required this.title,
    required this.content,
    required this.date,
    required this.teacherName,
    required this.schoolName,
    this.schoolLogo,
    this.attachments = const [],
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      title: json['title'] ?? "No title",
      content: json['description'] ?? "",
      date: DateTime.parse(
        json['timestamp'] ?? DateTime.now().toIso8601String(),
      ),
      teacherName: json['teacher_name'] ?? "",
      schoolName: json['school_name'] ?? "",
      schoolLogo: json['school_logo'],
      attachments:
          (json['attachments'] as List<dynamic>?)
              ?.map((a) => Attachment.fromJson(a))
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
    return Attachment(filename: json['filename'] ?? "", url: json['url'] ?? "");
  }
}

class AnnouncementsTab extends StatefulWidget {
  const AnnouncementsTab({super.key});

  @override
  State<AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<AnnouncementsTab> {
  late Future<List<Announcement>> _announcementsFuture;

  Future<List<Announcement>> _fetchAnnouncements(StudentClient client) async {
    try {
      final data = await client.getAnnouncements();
      return (data['data'] as List<dynamic>)
          .map((item) => Announcement.fromJson(item))
          .toList();
    } catch (e) {
      print("Error fetching announcements: $e");
      return [];
    }
  }

  @override
  void initState() {
    super.initState();
    final client = Provider.of<StudentClient?>(context, listen: false);
    if (client != null) {
      _announcementsFuture = _fetchAnnouncements(client);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = Provider.of<StudentClient?>(context);
    if (client == null) return const Center(child: CircularProgressIndicator());

    return FutureBuilder<List<Announcement>>(
      future: _announcementsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final announcements = snapshot.data ?? [];
        if (announcements.isEmpty) {
          return const Center(child: Text("No announcements available."));
        }

        return ListView.builder(
          itemCount: announcements.length,
          itemBuilder: (context, index) {
            final ann = announcements[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: title + date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            ann.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(ann.date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "By ${ann.teacherName} • ${ann.schoolName}",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    // Render HTML content
                    Html(
                      data: ann.content,
                      style: {
                        "p": Style(margin: Margins.all(4)),
                        "span": Style(fontSize: FontSize(14)),
                        "h1": Style(fontSize: FontSize(32)),
                        "h2": Style(fontSize: FontSize(24)),
                        "h3": Style(fontSize: FontSize(16)),
                        "h4": Style(fontSize: FontSize(8)),
                      },
                    ),
                    const SizedBox(height: 8),
                    // Attachments
                    if (ann.attachments.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: ann.attachments.map((a) {
                          return TextButton.icon(
                            onPressed: () {
                              // open attachment link
                              // e.g., using url_launcher
                            },
                            icon: const Icon(Icons.attachment),
                            label: Text(a.filename),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
