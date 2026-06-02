import 'package:equatable/equatable.dart';
import 'file_item.dart';

/// Estado del portapapeles interno de la app
class ClipboardState extends Equatable {
  const ClipboardState({
    this.items = const [],
    this.isCut = false,
    this.sourcePath,
  });

  final List<FileItem> items;
  final bool isCut;       // true = cortar, false = copiar
  final String? sourcePath;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get count => items.length;

  ClipboardState copyWith({
    List<FileItem>? items,
    bool? isCut,
    String? sourcePath,
  }) {
    return ClipboardState(
      items: items ?? this.items,
      isCut: isCut ?? this.isCut,
      sourcePath: sourcePath ?? this.sourcePath,
    );
  }

  static const empty = ClipboardState();

  @override
  List<Object?> get props => [items, isCut, sourcePath];
}
