class Task {
String? id;
final String title;
final String subject;
final String priority;
final double hours;
bool isDone;
DateTime? dueDate;

Task({
this.id,
required this.title,
required this.subject,
required this.priority,
required this.hours,
this.isDone = false,
this.dueDate,
});

Map<String, dynamic> toJson() => {
'title': title,
'subject': subject,
'priority': priority,
'hours': hours,
'isDone': isDone,
'dueDate': dueDate?.toIso8601String(),
};

factory Task.fromJson(Map<String, dynamic> json, String id) {
return Task(
id: id,
title: json['title'] ?? '',
subject: json['subject'] ?? '',
priority: json['priority'] ?? '',
hours: (json['hours'] ?? 1).toDouble(),
isDone: json['isDone'] ?? false,
dueDate: json['dueDate'] != null
? DateTime.parse(json['dueDate'])
: null,
);
}
}

