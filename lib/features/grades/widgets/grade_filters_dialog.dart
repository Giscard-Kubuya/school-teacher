import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';
import '../../../core/services/course_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/models/course.dart';
import '../../../core/models/student.dart';

class GradeFiltersDialog extends StatefulWidget {
  final GradeType? selectedType;
  final GradeStatus? selectedStatus;
  final String? selectedCourse;
  final String? selectedStudent;
  final Function(Map<String, dynamic>) onFiltersChanged;

  const GradeFiltersDialog({
    super.key,
    this.selectedType,
    this.selectedStatus,
    this.selectedCourse,
    this.selectedStudent,
    required this.onFiltersChanged,
  });

  @override
  State<GradeFiltersDialog> createState() => _GradeFiltersDialogState();
}

class _GradeFiltersDialogState extends State<GradeFiltersDialog> {
  final _courseService = CourseService.instance;
  final _studentService = StudentService.instance;

  bool _isLoading = true;
  List<Course> _courses = [];
  List<Student> _students = [];

  GradeType? _selectedType;
  GradeStatus? _selectedStatus;
  String? _selectedCourse;
  String? _selectedStudent;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.selectedType;
    _selectedStatus = widget.selectedStatus;
    _selectedCourse = widget.selectedCourse;
    _selectedStudent = widget.selectedStudent;
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final courses = await _courseService.getCoursesByTeacher('default_teacher');
      final students = await _studentService.getStudentsByTeacher('default_teacher');

      if (mounted) {
        setState(() {
          _courses = courses;
          _students = students;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Dialog(
      child: Container(
        width: size.width > 600 ? 500 : size.width * 0.9,
        height: size.height * 0.7,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildHeader(theme),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildFilters(),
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
            Icons.filter_list,
            color: theme.colorScheme.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            'Filtrer les Notes',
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

  Widget _buildFilters() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTypeFilter(),
          const SizedBox(height: 20),
          _buildStatusFilter(),
          const SizedBox(height: 20),
          _buildCourseFilter(),
          const SizedBox(height: 20),
          _buildStudentFilter(),
          const SizedBox(height: 20),
          _buildDateRangeFilter(),
        ],
      ),
    );
  }

  Widget _buildTypeFilter() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de Note',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<GradeType?>(
          decoration: const InputDecoration(
            labelText: 'Sélectionner le Type',
            prefixIcon: Icon(Icons.category),
            border: OutlineInputBorder(),
          ),
          value: _selectedType,
          items: [
            const DropdownMenuItem<GradeType?>(
              value: null,
              child: Text('Tous les Types'),
            ),
            ...GradeType.values.map((type) {
              return DropdownMenuItem<GradeType?>(
                value: type,
                child: Text(type.displayName),
              );
            }),
          ],
          onChanged: (value) => setState(() => _selectedType = value),
        ),
      ],
    );
  }

  Widget _buildStatusFilter() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statut de la Note',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<GradeStatus?>(
          decoration: const InputDecoration(
            labelText: 'Sélectionner le Statut',
            prefixIcon: Icon(Icons.flag),
            border: OutlineInputBorder(),
          ),
          value: _selectedStatus,
          items: [
            const DropdownMenuItem<GradeStatus?>(
              value: null,
              child: Text('Tous les Statuts'),
            ),
            ...GradeStatus.values.map((status) {
              return DropdownMenuItem<GradeStatus?>(
                value: status,
                child: Text(status.displayName),
              );
            }),
          ],
          onChanged: (value) => setState(() => _selectedStatus = value),
        ),
      ],
    );
  }

  Widget _buildCourseFilter() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cours',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          decoration: const InputDecoration(
            labelText: 'Sélectionner le Cours',
            prefixIcon: Icon(Icons.school),
            border: OutlineInputBorder(),
          ),
          value: _selectedCourse,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Tous les Cours'),
            ),
            ..._courses.map((course) {
              return DropdownMenuItem<String?>(
                value: course.id,
                child: Text('${course.courseCode} - ${course.courseName}'),
              );
            }),
          ],
          onChanged: (value) => setState(() => _selectedCourse = value),
        ),
      ],
    );
  }

  Widget _buildStudentFilter() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Étudiant',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          decoration: const InputDecoration(
            labelText: 'Sélectionner l\'\u00c9tudiant',
            prefixIcon: Icon(Icons.person),
            border: OutlineInputBorder(),
          ),
          value: _selectedStudent,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Tous les Étudiants'),
            ),
            ..._students.map((student) {
              return DropdownMenuItem<String?>(
                value: student.id,
                child: Text('${student.firstName} ${student.lastName}'),
              );
            }),
          ],
          onChanged: (value) => setState(() => _selectedStudent = value),
        ),
      ],
    );
  }

  Widget _buildDateRangeFilter() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plage de Dates',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _selectDateRange,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.date_range,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _selectedDateRange == null
                        ? 'Sélectionner la Plage de Dates'
                        : '${_formatDate(_selectedDateRange!.start)} - ${_formatDate(_selectedDateRange!.end)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _selectedDateRange == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (_selectedDateRange != null)
                  IconButton(
                    onPressed: () => setState(() => _selectedDateRange = null),
                    icon: const Icon(Icons.clear),
                    iconSize: 20,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _clearFilters,
            child: const Text('Tout Effacer'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: _applyFilters,
            child: const Text('Appliquer'),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDateRange() async {
    final dateRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
    );

    if (dateRange != null) {
      setState(() => _selectedDateRange = dateRange);
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedType = null;
      _selectedStatus = null;
      _selectedCourse = null;
      _selectedStudent = null;
      _selectedDateRange = null;
    });
  }

  void _applyFilters() {
    final filters = <String, dynamic>{
      'type': _selectedType,
      'status': _selectedStatus,
      'course': _selectedCourse,
      'student': _selectedStudent,
      'dateRange': _selectedDateRange,
    };

    Navigator.of(context).pop();
    widget.onFiltersChanged(filters);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}