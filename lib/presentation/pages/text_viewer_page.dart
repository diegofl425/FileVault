import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../domain/entities/file_item.dart';
import 'file_operations.dart';

class TextViewerPage extends StatefulWidget {
  final FileItem file;

  const TextViewerPage({super.key, required this.file});

  @override
  State<TextViewerPage> createState() => _TextViewerPageState();
}

class _TextViewerPageState extends State<TextViewerPage> {
  String _content = '';
  bool _isLoading = true;
  String _errorMessage = '';
  double _fontSize = 16.0;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  Future<void> _loadFile() async {
    try {
      final file = File(widget.file.path);
      // Try to read as UTF-8 first
      String text;
      try {
        text = await file.readAsString();
      } catch (_) {
        // Fallback to Latin-1 if UTF-8 fails
        final bytes = await file.readAsBytes();
        text = latin1.decode(bytes, allowInvalid: true);
      }
      
      setState(() {
        _content = text;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'No se pudo leer el archivo de texto.\n$e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.file.name,
              style: theme.textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.file.path,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.remove),
            tooltip: 'Reducir texto',
            onPressed: () {
              setState(() {
                if (_fontSize > 8.0) _fontSize -= 2.0;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Aumentar texto',
            onPressed: () {
              setState(() {
                if (_fontSize < 48.0) _fontSize += 2.0;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'Propiedades',
            onPressed: () {
              FileOperations.showProperties(context, widget.file);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      _errorMessage,
                      style: TextStyle(color: theme.colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: SelectableText(
                    _content,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: _fontSize,
                      height: 1.5,
                    ),
                  ),
                ),
    );
  }
}
