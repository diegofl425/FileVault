import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../core/utils/mime_utils.dart';
import '../../domain/entities/file_item.dart';
import '../../data/database/app_database.dart';

// ─── Estado ─────────────────────────────────────────────────────────────────

class RecentFilesState extends Equatable {
  const RecentFilesState({this.recentFiles = const []});
  final List<FileItem> recentFiles;

  RecentFilesState copyWith({List<FileItem>? recentFiles}) =>
      RecentFilesState(recentFiles: recentFiles ?? this.recentFiles);

  @override
  List<Object?> get props => [recentFiles];
}

// ─── Cubit ──────────────────────────────────────────────────────────────────

class RecentFilesCubit extends Cubit<RecentFilesState> {
  RecentFilesCubit() : super(const RecentFilesState()) {
    loadRecents();
  }

  final _db = AppDatabase.instance;

  Future<void> loadRecents() async {
    final recentsData = await _db.getRecentFiles(limit: 5);
    final recents = recentsData.map((row) {
      return FileItem(
        name: row['name'] as String,
        path: row['path'] as String,
        isDirectory: false,
        size: row['size'] as int,
        modifiedAt: DateTime.fromMillisecondsSinceEpoch(row['accessed_at'] as int),
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['accessed_at'] as int),
        extension: row['extension'] as String,
        mimeType: MimeUtils.mimeFromExtension(row['extension'] as String),
      );
    }).toList();
    emit(state.copyWith(recentFiles: recents));
  }
}
