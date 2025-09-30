import 'package:flutter/material.dart';
import '../../../core/models/grade.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';
import '../../../core/services/grade_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/course_service.dart';

class GradeBookView extends StatefulWidget {
  final String teacherId;

  const GradeBookView({
    super.key,
    required this.teacherId,
  });

  @override
  State<GradeBookView> createState() => _GradeBookViewState();
}

class _GradeBookViewState extends State<GradeBookView> {
  final _gradeService = GradeService.instance;
  final _studentService = StudentService.instance;
  final _courseService = CourseService.instance;

  List<Student> _students = [];
  List<Grade> _grades = [];
  List<Course> _courses = [];
  bool _isLoading = true;
  String? _selectedCourse;

  Map<String, List<Grade>> _gradesByStudent = {};
  List<String> _assignmentColumns = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final students = await _studentService.getStudentsByTeacher(widget.teacherId);
      final grades = await _gradeService.getGradesByTeacher(widget.teacherId);
      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);

      if (mounted) {
        setState(() {
          _students = students;
          _grades = grades;
          _courses = courses;
          _isLoading = false;
        });
        _processGradeData();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des données: $e')),
        );
      }
    }
  }

  void _processGradeData() {
    _gradesByStudent.clear();
    _assignmentColumns.clear();

    // Filter grades by selected course if any
    List<Grade> filteredGrades = _grades;
    if (_selectedCourse != null) {
      filteredGrades = _grades.where((g) => g.courseId == _selectedCourse).toList();
    }

    // Group grades by student
    for (final grade in filteredGrades) {
      if (!_gradesByStudent.containsKey(grade.studentId)) {
        _gradesByStudent[grade.studentId] = [];
      }
      _gradesByStudent[grade.studentId]!.add(grade);
    }

    // Get unique assignment names for column headers
    final assignmentNames = filteredGrades
        .where((g) => g.assignmentName != null)
        .map((g) => g.assignmentName!)
        .toSet()
        .toList();
    assignmentNames.sort();
    _assignmentColumns = assignmentNames;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carnet de Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'export':
                  _exportGradeBook();
                  break;
                case 'settings':
                  _showGradeBookSettings();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.file_download),
                  title: Text('Exporter'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings),
                  title: Text('Paramètres'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildGradeBook(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String?>(
              decoration: const InputDecoration(
                labelText: 'Cours',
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
              onChanged: (value) {
                setState(() => _selectedCourse = value);
                _processGradeData();
              },
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addNewAssignment,
            tooltip: 'Ajouter un Devoir',
          ),
        ],
      ),
    );
  }

  Widget _buildGradeBook() {
    if (_students.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Aucun étudiant trouvé',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columns: _buildColumns(),
          rows: _buildRows(),
          headingRowColor: WidgetStateProperty.all(
            Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
          border: TableBorder.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return [
      const DataColumn(
        label: Text(
          'Étudiant',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      ..._assignmentColumns.map((assignment) {
        return DataColumn(
          label: Text(
            assignment,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      }),
      const DataColumn(
        label: Text(
          'Moyenne',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    ];
  }

  List<DataRow> _buildRows() {
    return _students.map((student) {
      final studentGrades = _gradesByStudent[student.id] ?? [];
      final average = _calculateStudentAverage(studentGrades);

      return DataRow(
        cells: [
          DataCell(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  student.studentId,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ..._assignmentColumns.map((assignment) {
            final grade = studentGrades.firstWhere(
              (g) => g.assignmentName == assignment,
              orElse: () => Grade(
                id: '',
                studentId: student.id,
                studentName: student.fullName,
                teacherId: widget.teacherId,
                courseId: '',
                courseName: '',
                type: GradeType.assignment,
                status: GradeStatus.draft,
                scale: GradingScale.percentage,
                maxPoints: 100,
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ),
            );

            return DataCell(
              InkWell(
                onTap: () => _editGrade(student, assignment, grade),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: grade.numericValue != null
                      ? Text(
                          grade.displayValue,
                          style: TextStyle(
                            color: grade.gradeColor,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : const Text(
                          '-',
                          style: TextStyle(color: Colors.grey),
                        ),
                ),
              ),
            );
          }),
          DataCell(
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getAverageColor(average).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${average.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: _getAverageColor(average),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    }).toList();
  }

  double _calculateStudentAverage(List<Grade> grades) {
    if (grades.isEmpty) return 0.0;

    final validGrades = grades.where((g) => g.numericValue != null && g.isPublished).toList();
    if (validGrades.isEmpty) return 0.0;

    double totalPoints = 0;
    double maxPoints = 0;

    for (final grade in validGrades) {
      totalPoints += grade.numericValue!;
      maxPoints += grade.maxPoints;
    }

    return maxPoints > 0 ? (totalPoints / maxPoints) * 100 : 0.0;
  }

  Color _getAverageColor(double average) {
    if (average >= 90) return Colors.green;
    if (average >= 80) return Colors.lightGreen;
    if (average >= 70) return Colors.orange;
    if (average >= 60) return Colors.deepOrange;
    return Colors.red;
  }

  void _editGrade(Student student, String assignment, Grade grade) {
    // TODO: Show grade entry dialog
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Modifier la note de ${student.fullName} - $assignment')),
    );
  }

  void _addNewAssignment() {
    // TODO: Show new assignment dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité d\'ajout de nouveau devoir bientôt disponible')),
    );
  }

  void _exportGradeBook() {
    // TODO: Implement export functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité d\'exportation bientôt disponible')),
    );
  }

  void _showGradeBookSettings() {
    // TODO: Show grade book settings dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paramètres du carnet de notes bientôt disponibles')),
    );
  }
}