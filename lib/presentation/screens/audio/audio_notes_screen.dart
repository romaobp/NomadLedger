import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/data/datasources/local/audio_note_datasource.dart';
import 'package:nomadledger/data/models/audio_note_model.dart';
import 'package:nomadledger/presentation/providers/audio_provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

class AudioNotesScreen extends ConsumerStatefulWidget {
  const AudioNotesScreen({super.key});

  @override
  ConsumerState<AudioNotesScreen> createState() => _AudioNotesScreenState();
}

class _AudioNotesScreenState extends ConsumerState<AudioNotesScreen> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  bool _isRecording = false;
  bool _isPlaying = false;
  int _recordingSeconds = 0;
  Timer? _timer;
  int? _playingId;
  String? _currentRecordPath;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se necesita permiso de micrófono')),
        );
      }
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/audio_${const Uuid().v4()}.m4a';
    _currentRecordPath = path;

    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    _recordingSeconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _recordingSeconds++);
    });
    setState(() => _isRecording = true);
  }

  Future<void> _stopRecording() async {
    _timer?.cancel();
    await _recorder.stop();
    setState(() => _isRecording = false);

    if (_currentRecordPath != null) {
      final path = _currentRecordPath!;
      final duration = _recordingSeconds;
      // Ask for a title
      if (mounted) {
        final title = await _askTitle();
        final note = AudioNoteModel(
          filePath: path,
          duration: duration,
          title: title?.isNotEmpty == true ? title : 'Nota ${DateFormat('dd/MM HH:mm').format(DateTime.now())}',
        );
        await AudioNoteDatasource().insert(note);
        ref.invalidate(audioNotesProvider);
      }
    }
  }

  Future<String?> _askTitle() async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Título de la nota'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Ej: Cambio de moneda en aeropuerto'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Omitir')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
  }

  Future<void> _playNote(AudioNoteModel note) async {
    if (_isPlaying && _playingId == note.id) {
      await _player.stop();
      setState(() { _isPlaying = false; _playingId = null; });
      return;
    }
    await _player.stop();
    await _player.play(DeviceFileSource(note.filePath));
    setState(() { _isPlaying = true; _playingId = note.id; });
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() { _isPlaying = false; _playingId = null; });
    });
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(audioNotesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notas de Voz')),
      body: Column(
        children: [
          // Recording control
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _isRecording
                  ? Colors.red.withValues(alpha: 0.1)
                  : theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isRecording ? Colors.red : theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isRecording) ...[
                  const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    _formatDuration(_recordingSeconds),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                  const SizedBox(width: 24),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: _stopRecording,
                    icon: const Icon(Icons.stop),
                    label: const Text('Detener'),
                  ),
                ] else ...[
                  Icon(Icons.mic_none, color: theme.colorScheme.primary, size: 28),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _startRecording,
                    icon: const Icon(Icons.fiber_manual_record),
                    label: const Text('Grabar nota de voz'),
                  ),
                ],
              ],
            ),
          ),
          // Notes list
          Expanded(
            child: notesAsync.when(
              data: (notes) {
                if (notes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mic_none, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                        const SizedBox(height: 12),
                        const Text('Sin notas de voz aún'),
                        const SizedBox(height: 8),
                        const Text('Graba una nota para recordar\nun movimiento, compra o dato importante.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: notes.length,
                  itemBuilder: (_, i) => _AudioNoteCard(
                    note: notes[i],
                    isPlaying: _isPlaying && _playingId == notes[i].id,
                    onPlay: () => _playNote(notes[i]),
                    onDelete: () async {
                      // Also delete the file
                      try { await File(notes[i].filePath).delete(); } catch (_) {}
                      await AudioNoteDatasource().delete(notes[i].id!);
                      ref.invalidate(audioNotesProvider);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _AudioNoteCard extends StatelessWidget {
  final AudioNoteModel note;
  final bool isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  const _AudioNoteCard({required this.note, required this.isPlaying, required this.onPlay, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateStr = DateFormat('dd/MM/yy HH:mm').format(note.createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: GestureDetector(
          onTap: onPlay,
          child: CircleAvatar(
            backgroundColor: isPlaying ? Colors.red.withValues(alpha: 0.15) : theme.colorScheme.primaryContainer,
            child: Icon(
              isPlaying ? Icons.stop : Icons.play_arrow,
              color: isPlaying ? Colors.red : theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(note.title ?? 'Nota de voz', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$dateStr · ${note.durationLabel}', style: theme.textTheme.bodySmall),
            if (note.transcription != null)
              Text(note.transcription!, style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic), maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        isThreeLine: note.transcription != null,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
