import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';
import '../../../core/services/grade_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/course_service.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';

class GradeEntryDialog extends StatefulWidget {
  final String teacherId;
  final Grade? grade;
  final Function(Grade) onGradeSaved;

  const GradeEntryDialog({
    super.key,
    required this.teacherId,
    this.grade,
    required this.onGradeSaved,
  });

  @override
  State<GradeEntryDialog> createState() => _GradeEntryDialogState();
}

class _GradeEntryDialogState extends State<GradeEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _gradeService = GradeService.instance;
  final _studentService = StudentService.instance;
  final _courseService = CourseService.instance;

  bool _isLoading = false;
  bool _isLoadingData = true;

  List<Student> _students = [];
  List<Course> _courses = [];

  late TextEditingController _assignmentNameController;
  late TextEditingController _numericValueController;
  late TextEditingController _maxPointsController;
  late TextEditingController _feedbackController;
  late TextEditingController _weightController;

  String? _selectedStudentId;
  String? _selectedCourseId;
  GradeType _selectedType = GradeType.assignment;
  GradeStatus _selectedStatus = GradeStatus.draft;
  GradingScale _selectedScale = GradingScale.percentage;
  String? _selectedCategory;
  bool _isLate = false;
  bool _isExtraCredit = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadData();
  }

  void _initializeControllers() {
    final grade = widget.grade;
    _assignmentNameController = TextEditingController(text: grade?.assignmentName ?? '');
    _numericValueController = TextEditingController(text: grade?.numericValue?.toString() ?? '');
    _maxPointsController = TextEditingController(text: grade?.maxPoints.toString() ?? '100');
    _feedbackController = TextEditingController(text: grade?.feedback ?? '');
    _weightController = TextEditingController(text: grade?.weight?.toString() ?? '1.0');

    if (grade != null) {
      _selectedStudentId = grade.studentId;
      _selectedCourseId = grade.courseId;
      _selectedType = grade.type;
      _selectedStatus = grade.status;
      _selectedScale = grade.scale;
      _selectedCategory = grade.category;
      _isLate = grade.isLate;
      _isExtraCredit = grade.isExtraCredit;
    }
  }

  @override
  void dispose() {
    _assignmentNameController.dispose();
    _numericValueController.dispose();
    _maxPointsController.dispose();
    _feedbackController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final students = await _studentService.getStudentsByTeacher(widget.teacherId);
      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);

      if (mounted) {
        setState(() {
          _students = students;
          _courses = courses;
          _isLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingData = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des données: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Dialog(
      child: Container(
        width: size.width > 600 ? 600 : size.width * 0.9,
        height: size.height * 0.85,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildHeader(theme),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoadingData
                  ? const Center(child: CircularProgressIndicator())
                  : _buildForm(),
            ),
            const SizedBox(height: 24),
            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.grade,
            color: theme.colorScheme.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            widget.grade == null ? 'Ajouter une Nouvelle Note' : 'Modifier la Note',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBasicInfo(),
            const SizedBox(height: 24),
            _buildGradeDetails(),
            const SizedBox(height: 24),
            _buildAdditionalOptions(),
            const SizedBox(height: 24),
            _buildFeedbackSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfo() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Informations de Base',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            labelText: 'Étudiant',
            prefixIcon: Icon(Icons.person),
            border: OutlineInputBorder(),
          ),
          value: _selectedStudentId,
          items: _students.map((student) {
            return DropdownMenuItem(
              value: student.id,
              child: Text('${student.firstName} ${student.lastName}'),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedStudentId = value),
          validator: (value) => value == null ? 'Veuillez sélectionner un étudiant' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            labelText: 'Cours',
            prefixIcon: Icon(Icons.school),
            border: OutlineInputBorder(),
          ),
          value: _selectedCourseId,
          items: _courses.map((course) {
            return DropdownMenuItem(
              value: course.id,
              child: Text('${course.courseCode} - ${course.courseName}'),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedCourseId = value),
          validator: (value) => value == null ? 'Veuillez sélectionner un cours' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _assignmentNameController,
          decoration: const InputDecoration(
            labelText: 'Nom du Devoir',
            prefixIcon: Icon(Icons.assignment),
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Le nom du devoir est requis';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildGradeDetails() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Détails de la Note',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<GradeType>(
                decoration: const InputDecoration(
                  labelText: 'Type',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                value: _selectedType,
                items: GradeType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.displayName),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedType = value!),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: DropdownButtonFormField<GradeStatus>(
                decoration: const InputDecoration(
                  labelText: 'Statut',
                  prefixIcon: Icon(Icons.flag),
                  border: OutlineInputBorder(),
                ),
                value: _selectedStatus,
                items: GradeStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(status.displayName),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedStatus = value!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<GradingScale>(
          decoration: const InputDecoration(
            labelText: 'Échelle de Notation',
            prefixIcon: Icon(Icons.scale),
            border: OutlineInputBorder(),
          ),
          value: _selectedScale,
          items: GradingScale.values.map((scale) {
            return DropdownMenuItem(
              value: scale,
              child: Text(scale.displayName),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedScale = value!),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _numericValueController,
                decoration: const InputDecoration(
                  labelText: 'Points Obtenus',
                  prefixIcon: Icon(Icons.star),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Les points obtenus sont requis';
                  }
                  final points = double.tryParse(value);
                  if (points == null || points < 0) {
                    return 'Entrez des points valides';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _maxPointsController,
                decoration: const InputDecoration(
                  labelText: 'Points Maximum',
                  prefixIcon: Icon(Icons.star_border),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Les points maximum sont requis';
                  }
                  final maxPoints = double.tryParse(value);
                  if (maxPoints == null || maxPoints <= 0) {
                    return 'Entrez des points maximum valides';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdditionalOptions() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Options Supplémentaires',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _weightController,
                decoration: const InputDecoration(
                  labelText: 'Poids',
                  prefixIcon: Icon(Icons.balance),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Catégorie',
                  prefixIcon: Icon(Icons.folder),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => _selectedCategory = value.isEmpty ? null : value,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                title: const Text('Soumission en Retard'),
                value: _isLate,
                onChanged: (value) => setState(() => _isLate = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            Expanded(
              child: CheckboxListTile(
                title: const Text('Crédit Supplémentaire'),
                value: _isExtraCredit,
                onChanged: (value) => setState(() => _isExtraCredit = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeedbackSection() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Retour',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _feedbackController,
          decoration: const InputDecoration(
            labelText: 'Retour (optionnel)',
            prefixIcon: Icon(Icons.comment),
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveGrade,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.grade == null ? 'Ajouter une Note' : 'Mettre à Jour la Note'),
          ),
        ),
      ],
    );
  }

  Future<void> _saveGrade() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final numericValue = double.parse(_numericValueController.text);
      final maxPoints = double.parse(_maxPointsController.text);
      final weight = _weightController.text.isEmpty ? null : double.parse(_weightController.text);

      final grade = Grade(
        id: widget.grade?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        studentId: _selectedStudentId!,
        studentName: _students.firstWhere((s) => s.id == _selectedStudentId).fullName,
        courseId: _selectedCourseId!,
        courseName: _courses.firstWhere((c) => c.id == _selectedCourseId).courseName,
        teacherId: widget.teacherId,
        assignmentName: _assignmentNameController.text.trim(),
        type: _selectedType,
        status: _selectedStatus,
        scale: _selectedScale,
        numericValue: numericValue,
        maxPoints: maxPoints,
        weight: weight,
        category: _selectedCategory,
        feedback: _feedbackController.text.trim().isEmpty ? null : _feedbackController.text.trim(),
        isLate: _isLate,
        isExtraCredit: _isExtraCredit,
        attachments: widget.grade?.attachments ?? [],
        rubricScores: widget.grade?.rubricScores ?? {},
        createdAt: widget.grade?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        gradedAt: _selectedStatus == GradeStatus.published ? DateTime.now() : widget.grade?.gradedAt,
      );

      bool success;
      if (widget.grade == null) {
        success = await _gradeService.createGrade(grade);
      } else {
        success = await _gradeService.updateGrade(grade);
      }

      if (mounted) {
        if (success) {
          Navigator.of(context).pop();
          widget.onGradeSaved(grade);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.grade == null
                  ? 'Note ajoutée avec succès'
                  : 'Note mise à jour avec succès'),
            ),
          );
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Échec de la sauvegarde de la note'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sauvegarde de la note: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}