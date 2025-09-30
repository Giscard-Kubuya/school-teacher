import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/services/document_service.dart';

class FolderCreateDialog extends StatefulWidget {
  final String teacherId;
  final String? parentFolderId;
  final VoidCallback onFolderCreated;

  const FolderCreateDialog({
    super.key,
    required this.teacherId,
    this.parentFolderId,
    required this.onFolderCreated,
  });

  @override
  State<FolderCreateDialog> createState() => _FolderCreateDialogState();
}

class _FolderCreateDialogState extends State<FolderCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final DocumentService _documentService = DocumentService.instance;

  FolderColor _selectedColor = FolderColor.blue;
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createFolder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isCreating = true);

    try {
      final folder = DocumentFolder(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        teacherId: widget.teacherId,
        parentFolderId: widget.parentFolderId,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        color: _selectedColor,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _documentService.createFolder(folder);

      if (mounted) {
        Navigator.of(context).pop();
        widget.onFolderCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Folder created successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating folder: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.create_new_folder, color: Colors.blue),
          SizedBox(width: 8),
          Text('Create Folder'),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Folder name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Folder Name *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.folder),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a folder name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              // Color selection
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Folder Color',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                children: FolderColor.values.map((color) {
                  final isSelected = color == _selectedColor;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getFolderColor(color),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.grey[300]!,
                          width: isSelected ? 3 : 1,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, color: Colors.white, size: 20)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: !_isCreating ? _createFolder : null,
          icon: _isCreating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.create_new_folder),
          label: Text(_isCreating ? 'Creating...' : 'Create'),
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