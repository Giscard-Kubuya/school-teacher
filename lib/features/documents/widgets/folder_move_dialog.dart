import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/services/document_service.dart';

class FolderMoveDialog extends StatefulWidget {
  final Document document;
  final List<DocumentFolder> folders;
  final VoidCallback onMoved;

  const FolderMoveDialog({
    super.key,
    required this.document,
    required this.folders,
    required this.onMoved,
  });

  @override
  State<FolderMoveDialog> createState() => _FolderMoveDialogState();
}

class _FolderMoveDialogState extends State<FolderMoveDialog> {
  String? _selectedFolderId;
  bool _isMoving = false;

  @override
  void initState() {
    super.initState();
    _selectedFolderId = widget.document.folderId;
  }

  Future<void> _moveDocument() async {
    if (_selectedFolderId == widget.document.folderId) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _isMoving = true);

    try {
      await DocumentService.instance.moveDocumentToFolder(
        widget.document.id,
        _selectedFolderId,
      );

      if (mounted) {
        Navigator.of(context).pop();
        widget.onMoved();

        final folderName = _selectedFolderId == null
            ? 'Root'
            : widget.folders.firstWhere((f) => f.id == _selectedFolderId).name;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document moved to $folderName')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isMoving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error moving document: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Move Document'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Move "${widget.document.title}" to:'),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Root folder option
                    RadioListTile<String?>(
                      title: const Row(
                        children: [
                          Icon(Icons.folder_open, color: Colors.grey),
                          SizedBox(width: 8),
                          Text('Root (No Folder)'),
                        ],
                      ),
                      value: null,
                      groupValue: _selectedFolderId,
                      onChanged: (value) => setState(() => _selectedFolderId = value),
                    ),
                    const Divider(),

                    // Available folders
                    ...widget.folders.map((folder) => RadioListTile<String?>(
                      title: Row(
                        children: [
                          Icon(
                            Icons.folder,
                            color: _getFolderColor(folder.color),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(folder.name)),
                          Text(
                            '${folder.documentCount} docs',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      subtitle: folder.description != null
                          ? Text(
                              folder.description!,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            )
                          : null,
                      value: folder.id,
                      groupValue: _selectedFolderId,
                      onChanged: (value) => setState(() => _selectedFolderId = value),
                    )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: !_isMoving ? _moveDocument : null,
          child: _isMoving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Move'),
        ),
      ],
    );
  }

  Color _getFolderColor(FolderColor color) {
    switch (color) {
      case FolderColor.blue:
        return Colors.blue;
      case FolderColor.green:
        return Colors.green;
      case FolderColor.orange:
        return Colors.orange;
      case FolderColor.red:
        return Colors.red;
      case FolderColor.purple:
        return Colors.purple;
      case FolderColor.gray:
        return Colors.grey;
    }
  }
}