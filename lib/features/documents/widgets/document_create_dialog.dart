import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/services/document_service.dart';

class DocumentCreateDialog extends StatefulWidget {
  final String teacherId;
  final String? folderId;
  final List<Course> courses;
  final VoidCallback onDocumentCreated;

  const DocumentCreateDialog({
    super.key,
    required this.teacherId,
    this.folderId,
    required this.courses,
    required this.onDocumentCreated,
  });

  @override
  State<DocumentCreateDialog> createState() => _DocumentCreateDialogState();
}

class _DocumentCreateDialogState extends State<DocumentCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contentController = TextEditingController();
  final _paymentController = TextEditingController();
  final DocumentService _documentService = DocumentService.instance;

  String? _selectedCourseId;
  DocumentType _documentType = DocumentType.general;
  DocumentCategory _documentCategory = DocumentCategory.general;
  AccessLevel _accessLevel = AccessLevel.public;
  PublicationStatus _publicationStatus = PublicationStatus.draft;
  List<DocumentPermission> _permissions = [DocumentPermission.read];
  bool _hasPayment = false;
  bool _isCreating = false;

  List<QuestionnaireQuestion> _questions = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    _paymentController.dispose();
    super.dispose();
  }

  Future<void> _createDocument() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isCreating = true);

    try {
      // Create content file
      final content = _contentController.text.trim();
      String filePath = '';

      if (content.isNotEmpty) {
        filePath = await _documentService.createDocumentFile(
          _titleController.text.trim(),
          content,
        );
      }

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
        filePath: filePath,
        fileSize: content.length,
        mimeType: 'text/plain',
        isCreatedInApp: true,
        accessLevel: _accessLevel,
        permissions: _permissions,
        paymentAmount: _hasPayment && _paymentController.text.isNotEmpty
            ? double.tryParse(_paymentController.text)
            : null,
        paymentCurrency: _hasPayment ? 'USD' : null,
        publicationStatus: _publicationStatus,
        questions: _documentType == DocumentType.questionnaire ? _questions : null,
        allowStudentSubmissions: _documentType == DocumentType.questionnaire,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _documentService.createDocumentWithSync(document);

      if (mounted) {
        Navigator.of(context).pop();
        widget.onDocumentCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document créé avec succès')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création du document: $e')),
        );
      }
    }
  }

  void _addQuestion() {
    setState(() {
      _questions.add(QuestionnaireQuestion(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        order: _questions.length + 1,
        type: QuestionType.text,
        question: '',
        required: false,
      ));
    });
  }

  void _removeQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
      // Update order for remaining questions
      for (int i = 0; i < _questions.length; i++) {
        _questions[i] = QuestionnaireQuestion(
          id: _questions[i].id,
          order: i + 1,
          type: _questions[i].type,
          question: _questions[i].question,
          options: _questions[i].options,
          required: _questions[i].required,
          correctAnswer: _questions[i].correctAnswer,
          points: _questions[i].points,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 900),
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
                  const Icon(Icons.add, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Créer Document',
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
                        labelText: 'Titre du Document *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir un titre';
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
                        labelText: 'Cours (Optionnel)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Aucun Cours (Autonome)'),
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
                              labelText: 'Type de Document',
                              border: OutlineInputBorder(),
                            ),
                            items: DocumentType.values.map((type) => DropdownMenuItem(
                              value: type,
                              child: Text(type.name.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() {
                              _documentType = value!;
                              if (_documentType != DocumentType.questionnaire) {
                                _questions.clear();
                              }
                            }),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<DocumentCategory>(
                            value: _documentCategory,
                            decoration: const InputDecoration(
                              labelText: 'Catégorie',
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
                              labelText: 'Niveau d\'Accès',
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
                              labelText: 'Statut',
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
                      title: const Text('Exiger un Paiement'),
                      value: _hasPayment,
                      onChanged: (value) => setState(() => _hasPayment = value ?? false),
                    ),
                    if (_hasPayment) ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _paymentController,
                        decoration: const InputDecoration(
                          labelText: 'Montant du Paiement (USD)',
                          border: OutlineInputBorder(),
                          prefixText: '\$ ',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (_hasPayment && (value == null || value.trim().isEmpty)) {
                            return 'Veuillez saisir le montant du paiement';
                          }
                          if (_hasPayment && double.tryParse(value!) == null) {
                            return 'Veuillez saisir un montant valide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Content editor
                    if (_documentType != DocumentType.questionnaire) ...[
                      TextFormField(
                        controller: _contentController,
                        decoration: const InputDecoration(
                          labelText: 'Contenu du Document',
                          border: OutlineInputBorder(),
                          hintText: 'Saisissez le contenu de votre document ici...',
                        ),
                        maxLines: 10,
                      ),
                    ],

                    // Questionnaire builder
                    if (_documentType == DocumentType.questionnaire) ...[
                      Row(
                        children: [
                          const Text(
                            'Questions',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: _addQuestion,
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter Question'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ..._questions.asMap().entries.map((entry) {
                        final index = entry.key;
                        final question = entry.value;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Question ${index + 1}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      onPressed: () => _removeQuestion(index),
                                      icon: const Icon(Icons.delete),
                                      color: Colors.red,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'Texte de la Question',
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (value) {
                                    // Update question text
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<QuestionType>(
                                        value: question.type,
                                        decoration: const InputDecoration(
                                          labelText: 'Type de Question',
                                          border: OutlineInputBorder(),
                                        ),
                                        items: QuestionType.values.map((type) => DropdownMenuItem(
                                          value: type,
                                          child: Text(type.name.toUpperCase()),
                                        )).toList(),
                                        onChanged: (value) {
                                          // Update question type
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: CheckboxListTile(
                                        title: const Text('Obligatoire'),
                                        value: question.required,
                                        onChanged: (value) {
                                          // Update required status
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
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
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: !_isCreating ? _createDocument : null,
                    icon: _isCreating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label: Text(_isCreating ? 'Création...' : 'Créer'),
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