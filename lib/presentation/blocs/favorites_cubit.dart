import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/database/app_database.dart';

// ─── Estado ─────────────────────────────────────────────────────────────────

class FavoritesState extends Equatable {
  const FavoritesState({this.favorites = const []});
  final List<FavoriteItem> favorites;

  FavoritesState copyWith({List<FavoriteItem>? favorites}) =>
      FavoritesState(favorites: favorites ?? this.favorites);

  @override
  List<Object?> get props => [favorites];
}

class FavoriteItem extends Equatable {
  const FavoriteItem({required this.name, required this.path});
  final String name;
  final String path;

  @override
  List<Object?> get props => [path];
}

// ─── Cubit ──────────────────────────────────────────────────────────────────

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit() : super(const FavoritesState()) {
    load();
  }

  final _db = AppDatabase.instance;

  Future<void> load() async {
    final rows = await _db.getFavorites();
    final favorites = rows
        .map((r) => FavoriteItem(
              name: r['name'] as String,
              path: r['path'] as String,
            ))
        .toList();
    emit(state.copyWith(favorites: favorites));
  }

  Future<void> addFavorite(String name, String path) async {
    await _db.addFavorite(name: name, path: path);
    await load();
  }

  Future<void> removeFavorite(String path) async {
    await _db.removeFavorite(path);
    await load();
  }

  Future<bool> isFavorite(String path) => _db.isFavorite(path);

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = List<FavoriteItem>.from(state.favorites);
    if (newIndex > oldIndex) newIndex--;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    emit(state.copyWith(favorites: list));
    await _db.reorderFavorites(list.map((f) => f.path).toList());
  }
}
