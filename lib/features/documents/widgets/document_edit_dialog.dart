import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/models/currency.dart';
import '../../../core/services/document_service.dart';

class DocumentEditDialog extends StatefulWidget {
  final Document document;
  final List<Course> courses;
  final List<DocumentFolder> folders;
  final VoidCallback onDocumentUpdated;

  const DocumentEditDialog({
    super.key,
    required this.document,
    required this.courses,
    required this.folders,
    required this.onDocumentUpdated,
  });

  @override
  State<DocumentEditDialog> createState() => _DocumentEditDialogState();
}

class _DocumentEditDialogState extends State<DocumentEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _paymentController = TextEditingController();
  final DocumentService _documentService = DocumentService.instance;

  String? _selectedCourseId;
  String? _selectedFolderId;
  DocumentType _documentType = DocumentType.general;
  DocumentCategory _documentCategory = DocumentCategory.general;
  AccessLevel _accessLevel = AccessLevel.public;
  PublicationStatus _publicationStatus = PublicationStatus.draft;
  List<DocumentPermission> _permissions = [DocumentPermission.read];
  bool _hasPayment = false;
  String _selectedCurrency = 'USD';
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    _titleController.text = widget.document.title;
    _descriptionController.text = widget.document.description ?? '';
    _selectedCourseId = widget.document.courseId;
    _selectedFolderId = widget.document.folderId;
    _documentType = widget.document.type;
    _documentCategory = widget.document.category;
    _accessLevel = widget.document.accessLevel;
    _publicationStatus = widget.document.publicationStatus;
    _permissions = List.from(widget.document.permissions);
    _hasPayment = widget.document.hasPayment;
    _selectedCurrency = widget.document.paymentCurrency ?? 'USD';

    if (_hasPayment && widget.document.paymentAmount != null) {
      _paymentController.text = widget.document.paymentAmount.toString();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _paymentController.dispose();
    super.dispose();
  }

  Future<void> _updateDocument() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isUpdating = true);

    try {
      final updatedDocument = widget.document.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        courseId: _selectedCourseId,
        folderId: _selectedFolderId,
        type: _documentType,
        category: _documentCategory,
        accessLevel: _accessLevel,
        permissions: _permissions,
        paymentAmount: _hasPayment && _paymentController.text.isNotEmpty
            ? double.tryParse(_paymentController.text)
            : null,
        paymentCurrency: _hasPayment ? _selectedCurrency : null,
        publicationStatus: _publicationStatus,
        updatedAt: DateTime.now(),
      );

      await _documentService.updateDocumentWithSync(updatedDocument);

      // Move document to different folder if needed
      if (_selectedFolderId != widget.document.folderId) {
        await _documentService.moveDocumentToFolder(widget.document.id, _selectedFolderId);
      }

      if (mounted) {
        Navigator.of(context).pop();
        widget.onDocumentUpdated();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating document: $e')),
        );
      }
    }
  }

  void _togglePermission(DocumentPermission permission) {
    setState(() {
      if (_permissions.contains(permission)) {
        _permissions.remove(permission);
      } else {
        _permissions.add(permission);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = CommonCurrencies.findByCode(_selectedCurrency) ?? CommonCurrencies.usd;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Edit Document',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Document Title *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Course and Folder selection
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCourseId,
                            decoration: const InputDecoration(
                              labelText: 'Course (Optional)',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('No Course (Standalone)'),
                              ),
                              ...widget.courses.map((course) => DropdownMenuItem<String>(
                                value: course.id,
                                child: Text('${course.courseCode} - ${course.courseName}'),
                              )),
                            ],
                            onChanged: (value) => setState(() => _selectedCourseId = value),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedFolderId,
                            decoration: const InputDecoration(
                              labelText: 'Folder (Optional)',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('No Folder (Root)'),
                              ),
                              ...widget.folders.map((folder) => DropdownMenuItem<String>(
                                value: folder.id,
                                child: Text(folder.name),
                              )),
                            ],
                            onChanged: (value) => setState(() => _selectedFolderId = value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Document type and category
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<DocumentType>(
                            value: _documentType,
                            decoration: const InputDecoration(
                              labelText: 'Document Type',
                              border: OutlineInputBorder(),
                            ),
                            items: DocumentType.values.map((type) => DropdownMenuItem(
                              value: type,
                              child: Text(type.name.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _documentType = value!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<DocumentCategory>(
                            value: _documentCategory,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder(),
                            ),
                            items: DocumentCategory.values.map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(category.name.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _documentCategory = value!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Access level and publication status
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<AccessLevel>(
                            value: _accessLevel,
                            decoration: const InputDecoration(
                              labelText: 'Access Level',
                              border: OutlineInputBorder(),
                            ),
                            items: AccessLevel.values.map((level) => DropdownMenuItem(
                              value: level,
                              child: Text(level.name.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _accessLevel = value!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<PublicationStatus>(
                            value: _publicationStatus,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            items: PublicationStatus.values.map((status) => DropdownMenuItem(
                              value: status,
                              child: Text(status.name.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _publicationStatus = value!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Permissions
                    const Text(
                      'Permissions',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: DocumentPermission.values.map((permission) {
                        final isSelected = _permissions.contains(permission);
                        return FilterChip(
                          label: Text(permission.name.toUpperCase()),
                          selected: isSelected,
                          onSelected: (_) => _togglePermission(permission),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Payment settings
                    CheckboxListTile(
                      title: const Text('Require Payment'),
                      value: _hasPayment,
                      onChanged: (value) => setState(() => _hasPayment = value ?? false),
                    ),
                    if (_hasPayment) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _paymentController,
                              decoration: InputDecoration(
                                labelText: 'Payment Amount',
                                border: const OutlineInputBorder(),
                                prefixText: '${selectedCurrency.symbol} ',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (_hasPayment && (value == null || value.trim().isEmpty)) {
                                  return 'Please enter payment amount';
                                }
                                if (_hasPayment && double.tryParse(value!) == null) {
                                  return 'Please enter a valid amount';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCurrency,
                              decoration: const InputDecoration(
                                labelText: 'Currency',
                                border: OutlineInputBorder(),
                              ),
                              items: CommonCurrencies.all.map((currency) => DropdownMenuItem(
                                value: currency.code,
                                child: Text('${currency.symbol} ${currency.code}'),
                              )).toList(),
                              onChanged: (value) => setState(() => _selectedCurrency = value!),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Document info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Document Information',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text('Views: ${widget.document.viewCount}'),
                          Text('Downloads: ${widget.document.downloadCount}'),
                          Text('Created: ${_formatDate(widget.document.createdAt)}'),
                          Text('Updated: ${_formatDate(widget.document.updatedAt)}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: !_isUpdating ? _updateDocument : null,
                    icon: _isUpdating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isUpdating ? 'Updating...' : 'Update'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}