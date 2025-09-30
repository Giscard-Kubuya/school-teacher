import 'package:flutter/material.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';

class StudentFiltersDialog extends StatefulWidget {
  final List<Faculty> faculties;
  final List<Department> departments;
  final List<Course> courses;
  final String? selectedFacultyId;
  final String? selectedDepartmentId;
  final String? selectedCourseId;
  final AcademicLevel? selectedLevel;
  final AcademicStatus? selectedStatus;
  final int? selectedYear;
  final Function(Map<String, dynamic>) onFiltersChanged;

  const StudentFiltersDialog({
    Key? key,
    required this.faculties,
    required this.departments,
    required this.courses,
    this.selectedFacultyId,
    this.selectedDepartmentId,
    this.selectedCourseId,
    this.selectedLevel,
    this.selectedStatus,
    this.selectedYear,
    required this.onFiltersChanged,
  }) : super(key: key);

  @override
  State<StudentFiltersDialog> createState() => _StudentFiltersDialogState();
}

class _StudentFiltersDialogState extends State<StudentFiltersDialog> {
  String? _facultyId;
  String? _departmentId;
  String? _courseId;
  AcademicLevel? _level;
  AcademicStatus? _status;
  int? _year;

  @override
  void initState() {
    super.initState();
    _facultyId = widget.selectedFacultyId;
    _departmentId = widget.selectedDepartmentId;
    _courseId = widget.selectedCourseId;
    _level = widget.selectedLevel;
    _status = widget.selectedStatus;
    _year = widget.selectedYear;
  }

  void _applyFilters() {
    widget.onFiltersChanged({
      'facultyId': _facultyId,
      'departmentId': _departmentId,
      'courseId': _courseId,
      'level': _level,
      'status': _status,
      'yearOfStudy': _year,
    });
    Navigator.of(context).pop();
  }

  void _clearFilters() {
    setState(() {
      _facultyId = null;
      _departmentId = null;
      _courseId = null;
      _level = null;
      _status = null;
      _year = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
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
                  const Icon(Icons.tune, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Filtrer Étudiants',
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
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Faculty filter
                  DropdownButtonFormField<String>(
                    value: _facultyId,
                    decoration: const InputDecoration(
                      labelText: 'Faculté',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.school),
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Toutes Facultés'),
                      ),
                      ...widget.faculties.map((faculty) => DropdownMenuItem<String>(
                        value: faculty.id,
                        child: Text(faculty.name),
                      )),
                    ],
                    onChanged: (value) => setState(() => _facultyId = value),
                  ),
                  const SizedBox(height: 16),

                  // Department filter
                  DropdownButtonFormField<String>(
                    value: _departmentId,
                    decoration: const InputDecoration(
                      labelText: 'Département',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.business),
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Tous Départements'),
                      ),
                      ...widget.departments
                          .where((dept) => _facultyId == null || dept.facultyId == _facultyId)
                          .map((dept) => DropdownMenuItem<String>(
                            value: dept.id,
                            child: Text(dept.name),
                          )),
                    ],
                    onChanged: (value) => setState(() => _departmentId = value),
                  ),
                  const SizedBox(height: 16),

                  // Course filter
                  DropdownButtonFormField<String>(
                    value: _courseId,
                    decoration: const InputDecoration(
                      labelText: 'Cours',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.book),
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Tous Cours'),
                      ),
                      ...widget.courses.map((course) => DropdownMenuItem<String>(
                        value: course.id,
                        child: Text('${course.courseCode} - ${course.courseName}'),
                      )),
                    ],
                    onChanged: (value) => setState(() => _courseId = value),
                  ),
                  const SizedBox(height: 16),

                  // Academic level filter
                  DropdownButtonFormField<AcademicLevel>(
                    value: _level,
                    decoration: const InputDecoration(
                      labelText: 'Niveau Académique',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.grade),
                    ),
                    items: [
                      const DropdownMenuItem<AcademicLevel>(
                        value: null,
                        child: Text('Tous Niveaux'),
                      ),
                      ...AcademicLevel.values.map((level) => DropdownMenuItem<AcademicLevel>(
                        value: level,
                        child: Text(level.displayName),
                      )),
                    ],
                    onChanged: (value) => setState(() => _level = value),
                  ),
                  const SizedBox(height: 16),

                  // Academic status filter
                  DropdownButtonFormField<AcademicStatus>(
                    value: _status,
                    decoration: const InputDecoration(
                      labelText: 'Statut Académique',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    items: [
                      const DropdownMenuItem<AcademicStatus>(
                        value: null,
                        child: Text('Tous Statuts'),
                      ),
                      ...AcademicStatus.values.map((status) => DropdownMenuItem<AcademicStatus>(
                        value: status,
                        child: Text(status.displayName),
                      )),
                    ],
                    onChanged: (value) => setState(() => _status = value),
                  ),
                  const SizedBox(height: 16),

                  // Year of study filter
                  DropdownButtonFormField<int>(
                    value: _year,
                    decoration: const InputDecoration(
                      labelText: 'Year of Study',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('Toutes Années'),
                      ),
                      ...List.generate(6, (index) => index + 1).map((year) => DropdownMenuItem<int>(
                        value: year,
                        child: Text('Année $year'),
                      )),
                    ],
                    onChanged: (value) => setState(() => _year = value),
                  ),
                ],
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Tout Effacer'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _applyFilters,
                    child: const Text('Appliquer Filtres'),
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