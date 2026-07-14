import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/audio_note_model.dart';

class AudioNoteDatasource {
  final _db = DatabaseHelper();

  Future<int> insert(AudioNoteModel note) async {
    final db = await _db.database;
    return db.insert('audio_notes', note.toMap());
  }

  Future<List<AudioNoteModel>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('audio_notes', orderBy: 'createdAt DESC');
    return rows.map(AudioNoteModel.fromMap).toList();
  }

  Future<int> update(AudioNoteModel note) async {
    final db = await _db.database;
    return db.update('audio_notes', note.toMap(), where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('audio_notes', where: 'id = ?', whereArgs: [id]);
  }
}
