class AudioNoteModel {
  final int? id;
  final String filePath;
  final int duration; // seconds
  final String? transcription;
  final int? linkedTransactionId;
  final int? linkedWithdrawalId;
  final String? title;
  final DateTime createdAt;

  AudioNoteModel({
    this.id,
    required this.filePath,
    this.duration = 0,
    this.transcription,
    this.linkedTransactionId,
    this.linkedWithdrawalId,
    this.title,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get durationLabel {
    final m = duration ~/ 60;
    final s = duration % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'filePath': filePath,
        'duration': duration,
        'transcription': transcription,
        'linkedTransactionId': linkedTransactionId,
        'linkedWithdrawalId': linkedWithdrawalId,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AudioNoteModel.fromMap(Map<String, dynamic> map) => AudioNoteModel(
        id: map['id'] as int?,
        filePath: map['filePath'] as String,
        duration: map['duration'] as int? ?? 0,
        transcription: map['transcription'] as String?,
        linkedTransactionId: map['linkedTransactionId'] as int?,
        linkedWithdrawalId: map['linkedWithdrawalId'] as int?,
        title: map['title'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  AudioNoteModel copyWith({String? transcription, String? title, int? duration}) =>
      AudioNoteModel(
        id: id,
        filePath: filePath,
        duration: duration ?? this.duration,
        transcription: transcription ?? this.transcription,
        linkedTransactionId: linkedTransactionId,
        linkedWithdrawalId: linkedWithdrawalId,
        title: title ?? this.title,
        createdAt: createdAt,
      );
}
