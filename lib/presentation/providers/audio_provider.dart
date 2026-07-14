import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/audio_note_datasource.dart';
import 'package:nomadledger/data/models/audio_note_model.dart';

final audioDatasourceProvider = Provider<AudioNoteDatasource>(
  (_) => AudioNoteDatasource(),
);

final audioNotesProvider =
    FutureProvider.autoDispose<List<AudioNoteModel>>((ref) {
  return ref.read(audioDatasourceProvider).getAll();
});
