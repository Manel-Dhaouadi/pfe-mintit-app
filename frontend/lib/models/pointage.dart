enum TaskType { PICKING, SCANNING }

class Pointage {
  String? id;
  String employeeId;
  TaskType taskType;
  DateTime startTime;
  DateTime? endTime;
  int? duration; // In seconds

  Pointage({
    this.id,
    required this.employeeId,
    required this.taskType,
    required this.startTime,
    this.endTime,
    this.duration,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'employeeId': employeeId,
    'taskType': taskType.toString().split('.').last,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'duration': duration,
  };

  factory Pointage.fromJson(Map<String, dynamic> json) => Pointage(
    id: json['id'],
    employeeId: json['employeeId'],
    taskType: TaskType.values.firstWhere(
      (e) => e.toString().split('.').last == json['taskType'],
    ),
    startTime: DateTime.parse(json['startTime']),
    endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
    duration: json['duration'],
  );
}
