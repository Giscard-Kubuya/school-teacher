import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/assignment.dart';
import '../../../core/models/course.dart';
import '../../../core/services/course_service.dart';

class AssignmentCreateDialog extends StatefulWidget {
  final String teacherId;
  final Assignment? assignment;
  final Function(Assignment) onAssignmentCreated;

  const AssignmentCreateDialog({
    super.key,
    required this.teacherId,
    this.assignment,
    required this.onAssignmentCreated,
  });

  @override
  State<AssignmentCreateDialog> createState() => _AssignmentCreateDialogState();
}

class _AssignmentCreateDialogState extends State<AssignmentCreateDialog>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Basic Info Controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _maxPointsController = TextEditingController();
  final _passingGradeController = TextEditingController();
  final _estimatedMinutesController = TextEditingController();

  // Course selection
  final CourseService _courseService = CourseService.instance;
  List<Course> _availableCourses = [];
  Course? _selectedCourse;

  // Settings
  AssignmentType _selectedType = AssignmentType.homework;
  AssignmentStatus _selectedStatus = AssignmentStatus.draft;
  AssignmentPriority _selectedPriority = AssignmentPriority.medium;
  AssignmentVisibility _selectedVisibility = AssignmentVisibility.course;
  GradingMethod _selectedGradingMethod = GradingMethod.points;

  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  DateTime? _startDate;

  bool _allowLateSubmissions = true;
  bool _requiresSubmissionFile = false;
  bool _allowMultipleAttempts = false;
  bool _enablePeerReview = false;
  bool _enableDiscussion = false;
  bool _autoGrade = false;
  bool _isPublished = false;

  double? _latePenaltyPercentage;
  int? _maxAttempts;
  int? _peerReviewCount;
  int? _maxFileSize;

  List<String> _tags = [];
  List<String> _allowedFileTypes = [];
  final _tagController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadCourses();
    _initializeData();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);
      setState(() {
        _availableCourses = courses;
        // If editing, set the selected course
        if (widget.assignment != null) {
          _selectedCourse = courses.firstWhere(
            (c) => c.id == widget.assignment!.courseId,
            orElse: () => courses.isNotEmpty ? courses.first : courses.first,
          );
        } else if (courses.isNotEmpty) {
          _selectedCourse = courses.first;
        }
      });
    } catch (e) {
      debugPrint('Error loading courses: $e');
    }
  }

  void _initializeData() {
    if (widget.assignment != null) {
      final assignment = widget.assignment!;
      _titleController.text = assignment.title;
      _descriptionController.text = assignment.description ?? '';
      _instructionsController.text = assignment.instructions ?? '';
      _maxPointsController.text = assignment.maxPoints.toString();
      _passingGradeController.text = assignment.passingGrade.toString();
      _estimatedMinutesController.text = assignment.estimatedMinutes.toString();

      _selectedType = assignment.type;
      _selectedStatus = assignment.status;
      _selectedPriority = assignment.priority;
      _selectedVisibility = assignment.visibility;
      _selectedGradingMethod = assignment.gradingMethod;

      _dueDate = assignment.dueDate;
      _startDate = assignment.startDate;

      _allowLateSubmissions = assignment.allowLateSubmissions;
      _requiresSubmissionFile = assignment.requiresSubmissionFile;
      _allowMultipleAttempts = assignment.allowMultipleAttempts;
      _enablePeerReview = assignment.enablePeerReview;
      _enableDiscussion = assignment.enableDiscussion;
      _autoGrade = assignment.autoGrade;
      _isPublished = assignment.isPublished;

      _latePenaltyPercentage = assignment.latePenaltyPercentage;
      _maxAttempts = assignment.maxAttempts;
      _peerReviewCount = assignment.peerReviewCount;
      _maxFileSize = assignment.maxFileSize;

      _tags = List.from(assignment.tags);
      _allowedFileTypes = List.from(assignment.allowedFileTypes);
    } else {
      _maxPointsController.text = '100';
      _passingGradeController.text = '60';
      _estimatedMinutesController.text = '60';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    _maxPointsController.dispose();
    _passingGradeController.dispose();
    _estimatedMinutesController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 800,
        height: 700,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildTabBar(),
            const SizedBox(height: 16),
            Expanded(
              child: _buildTabContent(),
            ),
            const SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(
          Icons.assignment,
          size: 28,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Text(
          widget.assignment != null ? 'Modifier le Devoir' : 'Créer un Devoir',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const Spacer(),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      labelColor: Theme.of(context).colorScheme.primary,
      unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
      indicatorColor: Theme.of(context).colorScheme.primary,
      tabs: const [
        Tab(text: 'Informations de Base'),
        Tab(text: 'Paramètres'),
        Tab(text: 'Soumission'),
        Tab(text: 'Avancé'),
      ],
    );
  }

  Widget _buildTabContent() {
    return Form(
      key: _formKey,
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildBasicInfoTab(),
          _buildSettingsTab(),
          _buildSubmissionTab(),
          _buildAdvancedTab(),
        ],
      ),
    );
  }

  Widget _buildBasicInfoTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Titre du Devoir *',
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
          DropdownButtonFormField<Course>(
            value: _selectedCourse,
            decoration: const InputDecoration(
              labelText: 'Cours *',
              border: OutlineInputBorder(),
              helperText: 'Sélectionnez un cours existant',
            ),
            items: _availableCourses.map((course) {
              return DropdownMenuItem<Course>(
                value: course,
                child: Text(
                  '${course.courseName} (${course.courseCode})',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (Course? newValue) {
              setState(() {
                _selectedCourse = newValue;
              });
            },
            validator: (value) {
              if (value == null) {
                return 'Veuillez sélectionner un cours';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<AssignmentType>(
            value: _selectedType,
            decoration: const InputDecoration(
              labelText: 'Type de Devoir *',
              border: OutlineInputBorder(),
            ),
            items: AssignmentType.values.map((type) {
              return DropdownMenuItem(
                value: type,
                child: Text(_getTypeDisplayName(type)),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedType = value);
              }
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _instructionsController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Instructions',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _maxPointsController,
                  decoration: const InputDecoration(
                    labelText: 'Points Maximum *',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Requis';
                    }
                    final points = double.tryParse(value);
                    if (points == null || points <= 0) {
                      return 'Points invalides';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _passingGradeController,
                  decoration: const InputDecoration(
                    labelText: 'Note de Passage',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _estimatedMinutesController,
            decoration: const InputDecoration(
              labelText: 'Temps Estimé (minutes)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateSection(),
          const SizedBox(height: 24),
          _buildStatusSection(),
          const SizedBox(height: 24),
          _buildPrioritySection(),
          const SizedBox(height: 24),
          _buildVisibilitySection(),
          const SizedBox(height: 24),
          _buildGradingSection(),
        ],
      ),
    );
  }

  Widget _buildSubmissionTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubmissionSettings(),
          const SizedBox(height: 24),
          _buildFileSettings(),
          const SizedBox(height: 24),
          _buildAttemptSettings(),
        ],
      ),
    );
  }

  Widget _buildAdvancedTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTagsSection(),
          const SizedBox(height: 24),
          _buildPeerReviewSection(),
          const SizedBox(height: 24),
          _buildDiscussionSection(),
          const SizedBox(height: 24),
          _buildPublishingSection(),
        ],
      ),
    );
  }

  Widget _buildDateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dates',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.event),
          title: const Text('Date d\'Échéance'),
          subtitle: Text(_formatDateTime(_dueDate)),
          trailing: const Icon(Icons.edit),
          onTap: () => _selectDateTime(context, true),
          contentPadding: EdgeInsets.zero,
        ),
        ListTile(
          leading: const Icon(Icons.play_arrow),
          title: const Text('Date de Début (Optionnelle)'),
          subtitle: Text(_startDate != null ? _formatDateTime(_startDate!) : 'Non définie'),
          trailing: const Icon(Icons.edit),
          onTap: () => _selectDateTime(context, false),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildStatusSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statut et Priorité',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<AssignmentStatus>(
          value: _selectedStatus,
          decoration: const InputDecoration(
            labelText: 'Statut',
            border: OutlineInputBorder(),
          ),
          items: AssignmentStatus.values.map((status) {
            return DropdownMenuItem(
              value: status,
              child: Text(_getStatusDisplayName(status)),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedStatus = value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildPrioritySection() {
    return DropdownButtonFormField<AssignmentPriority>(
      value: _selectedPriority,
      decoration: const InputDecoration(
        labelText: 'Priorité',
        border: OutlineInputBorder(),
      ),
      items: AssignmentPriority.values.map((priority) {
        return DropdownMenuItem(
          value: priority,
          child: Text(_getPriorityDisplayName(priority)),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() => _selectedPriority = value);
        }
      },
    );
  }

  Widget _buildVisibilitySection() {
    return DropdownButtonFormField<AssignmentVisibility>(
      value: _selectedVisibility,
      decoration: const InputDecoration(
        labelText: 'Visibilité',
        border: OutlineInputBorder(),
      ),
      items: AssignmentVisibility.values.map((visibility) {
        return DropdownMenuItem(
          value: visibility,
          child: Text(_getVisibilityDisplayName(visibility)),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() => _selectedVisibility = value);
        }
      },
    );
  }

  Widget _buildGradingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<GradingMethod>(
          value: _selectedGradingMethod,
          decoration: const InputDecoration(
            labelText: 'Méthode de Notation',
            border: OutlineInputBorder(),
          ),
          items: GradingMethod.values.map((method) {
            return DropdownMenuItem(
              value: method,
              child: Text(_getGradingMethodDisplayName(method)),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedGradingMethod = value);
            }
          },
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Notation Automatique'),
          subtitle: const Text('Noter automatiquement les soumissions de quiz/examen'),
          value: _autoGrade,
          onChanged: (value) {
            setState(() => _autoGrade = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildSubmissionSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paramètres de Soumission',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Autoriser les Soumissions en Retard'),
          value: _allowLateSubmissions,
          onChanged: (value) {
            setState(() => _allowLateSubmissions = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        if (_allowLateSubmissions) ...[
          const SizedBox(height: 8),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Pourcentage de Pénalité pour Retard',
              border: OutlineInputBorder(),
              suffixText: '%',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (value) {
              _latePenaltyPercentage = double.tryParse(value);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildFileSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paramètres de Fichier',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Nécessite une Soumission de Fichier'),
          value: _requiresSubmissionFile,
          onChanged: (value) {
            setState(() => _requiresSubmissionFile = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        if (_requiresSubmissionFile) ...[
          const SizedBox(height: 8),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Taille Max du Fichier (Mo)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (value) {
              _maxFileSize = int.tryParse(value);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Types de Fichiers Autorisés (ex: .pdf,.doc,.docx)',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              _allowedFileTypes = value
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
            },
          ),
        ],
      ],
    );
  }

  Widget _buildAttemptSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paramètres de Tentative',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Autoriser Plusieurs Tentatives'),
          value: _allowMultipleAttempts,
          onChanged: (value) {
            setState(() => _allowMultipleAttempts = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        if (_allowMultipleAttempts) ...[
          const SizedBox(height: 8),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Tentatives Maximum',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (value) {
              _maxAttempts = int.tryParse(value);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Étiquettes',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _tagController,
                decoration: const InputDecoration(
                  labelText: 'Ajouter une Étiquette',
                  border: OutlineInputBorder(),
                ),
                onFieldSubmitted: _addTag,
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _addTag(_tagController.text),
              child: const Text('Ajouter'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _tags.map((tag) {
            return Chip(
              label: Text(tag),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removeTag(tag),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPeerReviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Évaluation par les Pairs',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Activer l\'Évaluation par les Pairs'),
          value: _enablePeerReview,
          onChanged: (value) {
            setState(() => _enablePeerReview = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
        if (_enablePeerReview) ...[
          const SizedBox(height: 8),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Nombre d\'Évaluations par les Pairs Requis',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (value) {
              _peerReviewCount = int.tryParse(value);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildDiscussionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Discussion',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Activer la Discussion'),
          value: _enableDiscussion,
          onChanged: (value) {
            setState(() => _enableDiscussion = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildPublishingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Publication',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          title: const Text('Publier Immédiatement'),
          subtitle: const Text('Rendre ce devoir visible aux étudiants'),
          value: _isPublished,
          onChanged: (value) {
            setState(() => _isPublished = value ?? false);
          },
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: _saveAssignment,
          child: Text(widget.assignment != null ? 'Mettre à Jour' : 'Créer'),
        ),
      ],
    );
  }

  Future<void> _selectDateTime(BuildContext context, bool isDueDate) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isDueDate ? _dueDate : (_startDate ?? DateTime.now()),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && context.mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          isDueDate ? _dueDate : (_startDate ?? DateTime.now()),
        ),
      );

      if (time != null) {
        final dateTime = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        setState(() {
          if (isDueDate) {
            _dueDate = dateTime;
          } else {
            _startDate = dateTime;
          }
        });
      }
    }
  }

  void _addTag(String tag) {
    final trimmedTag = tag.trim();
    if (trimmedTag.isNotEmpty && !_tags.contains(trimmedTag)) {
      setState(() {
        _tags.add(trimmedTag);
        _tagController.clear();
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  void _saveAssignment() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate course selection
    if (_selectedCourse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un cours'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final assignment = Assignment(
      id: widget.assignment?.id ?? 'assign_${DateTime.now().millisecondsSinceEpoch}',
      teacherId: widget.teacherId,
      courseId: _selectedCourse!.id,
      courseName: _selectedCourse!.courseName,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      instructions: _instructionsController.text.trim().isEmpty
          ? null
          : _instructionsController.text.trim(),
      type: _selectedType,
      status: _selectedStatus,
      createdAt: widget.assignment?.createdAt ?? DateTime.now(),
      dueDate: _dueDate,
      startDate: _startDate,
      updatedAt: DateTime.now(),
      maxPoints: double.tryParse(_maxPointsController.text) ?? 100.0,
      passingGrade: double.tryParse(_passingGradeController.text) ?? 60.0,
      estimatedMinutes: int.tryParse(_estimatedMinutesController.text) ?? 60,
      allowLateSubmissions: _allowLateSubmissions,
      latePenaltyPercentage: _latePenaltyPercentage,
      requiresSubmissionFile: _requiresSubmissionFile,
      allowMultipleAttempts: _allowMultipleAttempts,
      maxAttempts: _maxAttempts,
      priority: _selectedPriority,
      tags: _tags,
      isPublished: _isPublished,
      enablePeerReview: _enablePeerReview,
      peerReviewCount: _peerReviewCount,
      gradingMethod: _selectedGradingMethod,
      autoGrade: _autoGrade,
      visibility: _selectedVisibility,
      enableDiscussion: _enableDiscussion,
      allowedFileTypes: _allowedFileTypes,
      maxFileSize: _maxFileSize,
    );

    widget.onAssignmentCreated(assignment);
    Navigator.of(context).pop();
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _getTypeDisplayName(AssignmentType type) {
    switch (type) {
      case AssignmentType.essay:
        return 'Dissertation';
      case AssignmentType.quiz:
        return 'Quiz';
      case AssignmentType.exam:
        return 'Examen';
      case AssignmentType.project:
        return 'Projet';
      case AssignmentType.homework:
        return 'Devoir à la Maison';
      case AssignmentType.lab:
        return 'Travail de Laboratoire';
      case AssignmentType.presentation:
        return 'Présentation';
      case AssignmentType.discussion:
        return 'Discussion';
      case AssignmentType.group_work:
        return 'Travail de Groupe';
      case AssignmentType.research:
        return 'Recherche';
      case AssignmentType.coding:
        return 'Devoir de Programmation';
      case AssignmentType.other:
        return 'Autre';
    }
  }

  String _getStatusDisplayName(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.draft:
        return 'Brouillon';
      case AssignmentStatus.published:
        return 'Publié';
      case AssignmentStatus.active:
        return 'Actif';
      case AssignmentStatus.completed:
        return 'Terminé';
      case AssignmentStatus.grading:
        return 'Notation';
      case AssignmentStatus.graded:
        return 'Noté';
      case AssignmentStatus.archived:
        return 'Archivé';
    }
  }

  String _getPriorityDisplayName(AssignmentPriority priority) {
    switch (priority) {
      case AssignmentPriority.low:
        return 'Faible';
      case AssignmentPriority.medium:
        return 'Moyen';
      case AssignmentPriority.high:
        return 'Élevé';
      case AssignmentPriority.urgent:
        return 'Urgent';
    }
  }

  String _getVisibilityDisplayName(AssignmentVisibility visibility) {
    switch (visibility) {
      case AssignmentVisibility.course:
        return 'Cours';
      case AssignmentVisibility.group:
        return 'Groupe';
      case AssignmentVisibility.individual:
        return 'Individuel';
      case AssignmentVisibility.public:
        return 'Public';
    }
  }

  String _getGradingMethodDisplayName(GradingMethod method) {
    switch (method) {
      case GradingMethod.points:
        return 'Points';
      case GradingMethod.percentage:
        return 'Pourcentage';
      case GradingMethod.rubric:
        return 'Grille d\'Évaluation';
      case GradingMethod.pass_fail:
        return 'Réussite/Échec';
      case GradingMethod.letter_grade:
        return 'Note Alphabétique';
    }
  }
}