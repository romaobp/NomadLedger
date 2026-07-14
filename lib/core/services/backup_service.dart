import 'dart:convert';
import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';
import 'package:nomadledger/data/datasources/local/budget_datasource.dart';
import 'package:nomadledger/data/datasources/local/trip_datasource.dart';
import 'package:nomadledger/data/datasources/local/financial_goal_datasource.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();
  _AuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class BackupService {
  static const _lastBackupKey = 'last_backup_date';
  static const _backupFileName = 'nomadledger_backup.json';

  final _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveFileScope],
  );

  Future<bool> get isSignedIn async => _googleSignIn.isSignedIn();

  Future<GoogleSignInAccount?> signIn() async {
    try {
      return await _googleSignIn.signIn();
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async => _googleSignIn.signOut();

  Future<GoogleSignInAccount?> get currentUser async =>
      _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();

  Future<Map<String, dynamic>> _collectAllData() async {
    final txRepo = TransactionRepositoryImpl();
    final assetRepo = AssetRepositoryImpl();
    final liabilityRepo = LiabilityRepositoryImpl();

    final txs = await txRepo.getAll();
    final assets = await assetRepo.getAll();
    final liabilities = await liabilityRepo.getAll();
    final budgets = await BudgetDatasource().getAll();
    final trips = await TripDatasource().getAll();
    final goals = await FinancialGoalDatasource().getAll();

    return {
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'transactions': txs.map((t) => t.toMap()).toList(),
      'assets': assets.map((a) => a.toMap()).toList(),
      'liabilities': liabilities.map((l) => l.toMap()).toList(),
      'budgets': budgets.map((b) => b.toMap()).toList(),
      'trips': trips.map((t) => t.toMap()).toList(),
      'goals': goals.map((g) => g.toMap()).toList(),
    };
  }

  /// Export backup as JSON file locally, returns the file path.
  Future<String> exportLocalBackup() async {
    final data = await _collectAllData();
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .substring(0, 19);
    final file = File('${dir.path}/nomadledger_backup_$timestamp.json');
    await file.writeAsString(jsonEncode(data));
    return file.path;
  }

  /// Upload backup to Google Drive.
  Future<void> backupToDrive() async {
    final user = await currentUser;
    if (user == null) throw Exception('No hay sesión de Google activa');

    final auth = await user.authentication;
    final authClient = _AuthClient({'Authorization': 'Bearer ${auth.accessToken}'});
    final driveApi = drive.DriveApi(authClient);

    final data = await _collectAllData();
    final jsonBytes = utf8.encode(jsonEncode(data));
    final stream = Stream.fromIterable([jsonBytes]);

    // Check if file already exists to update it
    final existing = await driveApi.files.list(
      q: "name='$_backupFileName' and trashed=false",
      spaces: 'drive',
    );

    final media = drive.Media(stream, jsonBytes.length,
        contentType: 'application/json');

    if (existing.files != null && existing.files!.isNotEmpty) {
      final fileId = existing.files!.first.id!;
      await driveApi.files.update(drive.File(), fileId, uploadMedia: media);
    } else {
      final driveFile = drive.File()
        ..name = _backupFileName
        ..mimeType = 'application/json';
      await driveApi.files.create(driveFile, uploadMedia: media);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastBackupKey, DateTime.now().toIso8601String());
  }

  Future<DateTime?> getLastBackupDate() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_lastBackupKey);
    return str != null ? DateTime.parse(str) : null;
  }

  /// Download and parse backup from Drive.
  Future<Map<String, dynamic>?> downloadFromDrive() async {
    final user = await currentUser;
    if (user == null) return null;

    final auth = await user.authentication;
    final authClient =
        _AuthClient({'Authorization': 'Bearer ${auth.accessToken}'});
    final driveApi = drive.DriveApi(authClient);

    final existing = await driveApi.files.list(
      q: "name='$_backupFileName' and trashed=false",
      spaces: 'drive',
    );

    if (existing.files == null || existing.files!.isEmpty) return null;

    final fileId = existing.files!.first.id!;
    final media = await driveApi.files.get(fileId,
        downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;

    final bytes = <int>[];
    await for (final chunk in media.stream) {
      bytes.addAll(chunk);
    }

    return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  }
}
