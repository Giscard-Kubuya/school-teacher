import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/models/currency.dart';
import '../../../core/services/document_service.dart';

class DocumentUploadDialog extends StatefulWidget {
  final String teacherId;
  final String? folderId;
  final List<Course> courses;
  final VoidCallback onDocumentUploaded;

  const DocumentUploadDialog({
    super.key,
    required this.teacherId,
    this.folderId,
    required this.courses,
    required this.onDocumentUploaded,
  });

  @override
  State<DocumentUploadDialog> createState() => _DocumentUploadDialogState();
}

class _DocumentUploadDialogState extends State<DocumentUploadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _paymentController = TextEditingController();
  final DocumentService _documentService = DocumentService.instance;

  String? _selectedFilePath;
  String? _selectedFileName;
  String? _selectedCourseId;
  DocumentType _documentType = DocumentType.general;
  DocumentCategory _documentCategory = DocumentCategory.general;
  AccessLevel _accessLevel = AccessLevel.public;
  PublicationStatus _publicationStatus = PublicationStatus.draft;
  List<DocumentPermission> _permissions = [DocumentPermission.read];
  bool _hasPayment = false;
  String _selectedCurrency = 'USD';
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _paymentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFilePath = result.files.single.path!;
          _selectedFileName = result.files.single.name;
          if (_titleController.text.isEmpty) {
            _titleController.text = result.files.single.name.split('.').first;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: $e')),
        );
      }
    }
  }

  Future<void> _uploadDocument() async {
    if (!_formKey.currentState!.validate() || _selectedFilePath == null) {
      return;
    }

    setState(() => _isUploading = true);

    try {
      final document = Document(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        teacherId: widget.teacherId,
        courseId: _selectedCourseId,
        folderId: widget.folderId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        type: _documentType,
        category: _documentCategory,
        filePath: _selectedFilePath!,
        originalFileName: _selectedFileName,
        fileSize: 0, // Will be calculated by service
        mimeType: 'application/octet-stream', // Will be detected by service
        isCreatedInApp: false,
        accessLevel: _accessLevel,
        permissions: _permissions,
        paymentAmount: _hasPayment && _paymentController.text.isNotEmpty
            ? double.tryParse(_paymentController.text)
            : null,
        paymentCurrency: _hasPayment ? _selectedCurrency : null,
        publicationStatus: _publicationStatus,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _documentService.createDocumentWithSync(document);

      if (mounted) {
        Navigator.of(context).pop();
        widget.onDocumentUploaded();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document uploaded successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading document: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  const Icon(Icons.upload, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Upload Document',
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
                    // File picker
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          if (_selectedFileName != null) ...[
                            Row(
                              children: [
                                const Icon(Icons.insert_drive_file),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _selectedFileName!,
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setState(() {
                                    _selectedFilePath = null;
                                    _selectedFileName = null;
                                  }),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),
                          ] else ...[
                            const Icon(Icons.cloud_upload, size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text('No file selected'),
                            const SizedBox(height: 8),
                          ],
                          ElevatedButton.icon(
                            onPressed: _pickFile,
                            icon: const Icon(Icons.folder_open),
                            label: Text(_selectedFileName != null ? 'Change File' : 'Select File'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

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

                    // Course selection
                    DropdownButtonFormField<String>(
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
                                prefixText: '${CommonCurrencies.findByCode(_selectedCurrency)?.symbol ?? '\$'} ',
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
                    onPressed: _selectedFilePath != null && !_isUploading
                        ? _uploadDocument
                        : null,
                    icon: _isUploading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload),
                    label: Text(_isUploading ? 'Uploading...' : 'Upload'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}