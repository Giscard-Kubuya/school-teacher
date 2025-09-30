import 'package:flutter/material.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/course_service.dart';
import '../widgets/student_list_view.dart';
import '../widgets/student_stats_card.dart';
import '../widgets/student_filters_dialog.dart';
import '../widgets/student_profile_view.dart';

class StudentsScreen extends StatefulWidget {
  final String teacherId;

  const StudentsScreen({
    Key? key,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> with SingleTickerProviderStateMixin {
  final StudentService _studentService = StudentService.instance;
  final CourseService _courseService = CourseService.instance;

  late TabController _tabController;

  List<Student> _students = [];
  List<Student> _filteredStudents = [];
  List<Course> _courses = [];
  List<Faculty> _faculties = [];
  List<Department> _departments = [];
  Map<String, dynamic> _stats = {};

  // Filter states
  String? _selectedFacultyId;
  String? _selectedDepartmentId;
  String? _selectedCourseId;
  AcademicLevel? _selectedLevel;
  AcademicStatus? _selectedStatus;
  int? _selectedYear;
  String _searchQuery = '';

  bool _isLoading = true;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final students = await _studentService.getStudentsByTeacher(widget.teacherId);
      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);
      final faculties = await _studentService.getTeacherFaculties(widget.teacherId);
      final departments = await _studentService.getTeacherDepartments(widget.teacherId);
      final stats = await _studentService.getStudentStats(widget.teacherId);

      if (mounted) {
        setState(() {
          _students = students;
          _filteredStudents = students;
          _courses = courses;
          _faculties = faculties;
          _departments = departments;
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des étudiants: $e')),
        );
      }
    }
  }

  Future<void> _createSampleData() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Création des données d\'exemple...'),
          ],
        ),
      ),
    );

    try {
      final success = await _studentService.forceCreateSampleData();

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Données d\'exemple créées avec succès!')),
          );
          await _loadData(); // Reload data
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Échec de la création des données d\'exemple')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création des données d\'exemple: $e')),
        );
      }
    }
  }

  Future<void> _debugDatabase() async {
    try {
      final debugInfo = await _studentService.debugDatabaseState();
      final rawStudents = await _studentService.debugGetStudentsByTeacherRaw(widget.teacherId);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Informations de Débogage Base de Données'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ID Enseignant: ${widget.teacherId}'),
                  const SizedBox(height: 16),
                  const Text('Comptages Tables:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Étudiants: ${debugInfo['counts']?['students'] ?? 'Inconnu'}'),
                  Text('Inscriptions: ${debugInfo['counts']?['enrollments'] ?? 'Inconnu'}'),
                  Text('Faculties: ${debugInfo['counts']?['faculties'] ?? 'Unknown'}'),
                  Text('Departments: ${debugInfo['counts']?['departments'] ?? 'Unknown'}'),
                  const SizedBox(height: 16),
                  Text('Students for Teacher: ${rawStudents.length}'),
                  if (rawStudents.isNotEmpty) ...[
                    const Text('Sample Students:', style: TextStyle(fontWeight: FontWeight.bold)),
                    for (final student in rawStudents.take(3))
                      Text('${student['student_id']}: ${student['first_name']} ${student['last_name']}'),
                  ],
                  if (debugInfo['error'] != null) ...[
                    const SizedBox(height: 16),
                    Text('Error: ${debugInfo['error']}', style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Debug error: $e')),
        );
      }
    }
  }

  Future<void> _applyFilters() async {
    setState(() => _isLoading = true);

    try {
      final filteredStudents = await _studentService.getFilteredStudents(
        teacherId: widget.teacherId,
        facultyId: _selectedFacultyId,
        departmentId: _selectedDepartmentId,
        courseId: _selectedCourseId,
        level: _selectedLevel,
        status: _selectedStatus,
        yearOfStudy: _selectedYear,
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      );

      if (mounted) {
        setState(() {
          _filteredStudents = filteredStudents;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error filtering students: $e')),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedFacultyId = null;
      _selectedDepartmentId = null;
      _selectedCourseId = null;
      _selectedLevel = null;
      _selectedStatus = null;
      _selectedYear = null;
      _searchQuery = '';
      _filteredStudents = _students;
    });
  }

  void _showFiltersDialog() {
    showDialog(
      context: context,
      builder: (context) => StudentFiltersDialog(
        faculties: _faculties,
        departments: _departments,
        courses: _courses,
        selectedFacultyId: _selectedFacultyId,
        selectedDepartmentId: _selectedDepartmentId,
        selectedCourseId: _selectedCourseId,
        selectedLevel: _selectedLevel,
        selectedStatus: _selectedStatus,
        selectedYear: _selectedYear,
        onFiltersChanged: (filters) {
          setState(() {
            _selectedFacultyId = filters['facultyId'];
            _selectedDepartmentId = filters['departmentId'];
            _selectedCourseId = filters['courseId'];
            _selectedLevel = filters['level'];
            _selectedStatus = filters['status'];
            _selectedYear = filters['yearOfStudy'];
          });
          _applyFilters();
        },
      ),
    );
  }

  void _showStudentProfile(Student student) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StudentProfileView(
          student: student,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'All Students'),
            Tab(icon: Icon(Icons.school), text: 'By Faculty'),
            Tab(icon: Icon(Icons.business), text: 'By Department'),
            Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: Icon(_showFilters ? Icons.filter_list : Icons.filter_list_outlined),
            onPressed: () {
              setState(() => _showFilters = !_showFilters);
            },
            tooltip: 'Toggle Filters',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'sample_data':
                  _createSampleData();
                  break;
                case 'debug':
                  _debugDatabase();
                  break;
                case 'filters':
                  _showFiltersDialog();
                  break;
                case 'clear':
                  _clearFilters();
                  break;
                case 'export':
                  // TODO: Implement export functionality
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sample_data',
                child: ListTile(
                  leading: Icon(Icons.add_circle, color: Colors.green),
                  title: Text('Create Sample Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'debug',
                child: ListTile(
                  leading: Icon(Icons.bug_report, color: Colors.orange),
                  title: Text('Debug Database'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'filters',
                child: ListTile(
                  leading: Icon(Icons.tune),
                  title: Text('Advanced Filters'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.clear),
                  title: Text('Clear Filters'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick stats
          StudentStatsCard(stats: _stats),

          // Search and quick filters
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search bar
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search students...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                    _applyFilters();
                  },
                ),

                // Quick filters (if enabled)
                if (_showFilters) ...[
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Faculty filter
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: DropdownButton<String>(
                            hint: const Text('Faculty'),
                            value: _selectedFacultyId,
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('All Faculties'),
                              ),
                              ..._faculties.map((faculty) => DropdownMenuItem<String>(
                                value: faculty.id,
                                child: Text(faculty.name),
                              )),
                            ],
                            onChanged: (value) {
                              setState(() => _selectedFacultyId = value);
                              _applyFilters();
                            },
                          ),
                        ),

                        // Level filter
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: DropdownButton<AcademicLevel>(
                            hint: const Text('Level'),
                            value: _selectedLevel,
                            items: [
                              const DropdownMenuItem<AcademicLevel>(
                                value: null,
                                child: Text('All Levels'),
                              ),
                              ...AcademicLevel.values.map((level) => DropdownMenuItem<AcademicLevel>(
                                value: level,
                                child: Text(level.displayName),
                              )),
                            ],
                            onChanged: (value) {
                              setState(() => _selectedLevel = value);
                              _applyFilters();
                            },
                          ),
                        ),

                        // Year filter
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: DropdownButton<int>(
                            hint: const Text('Year'),
                            value: _selectedYear,
                            items: [
                              const DropdownMenuItem<int>(
                                value: null,
                                child: Text('All Years'),
                              ),
                              ...List.generate(6, (index) => index + 1).map((year) => DropdownMenuItem<int>(
                                value: year,
                                child: Text('Year $year'),
                              )),
                            ],
                            onChanged: (value) {
                              setState(() => _selectedYear = value);
                              _applyFilters();
                            },
                          ),
                        ),

                        // Clear filters button
                        if (_hasActiveFilters())
                          ElevatedButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(Icons.clear, size: 16),
                            label: const Text('Clear'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[200],
                              foregroundColor: Colors.grey[700],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // All Students tab
                _buildStudentsView(),

                // By Faculty tab
                _buildFacultyView(),

                // By Department tab
                _buildDepartmentView(),

                // Analytics tab
                _buildAnalyticsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentsView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: StudentListView(
        students: _filteredStudents,
        courses: _courses,
        faculties: _faculties,
        departments: _departments,
        onStudentTap: _showStudentProfile,
        showGroupHeaders: false,
      ),
    );
  }

  Widget _buildFacultyView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Group students by faculty
    final studentsByFaculty = <String, List<Student>>{};
    for (final student in _filteredStudents) {
      final facultyName = student.facultyName;
      studentsByFaculty.putIfAbsent(facultyName, () => []).add(student);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        itemCount: studentsByFaculty.keys.length,
        itemBuilder: (context, index) {
          final facultyName = studentsByFaculty.keys.elementAt(index);
          final students = studentsByFaculty[facultyName]!;

          return ExpansionTile(
            title: Text(
              facultyName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${students.length} students'),
            children: [
              StudentListView(
                students: students,
                courses: _courses,
                faculties: _faculties,
                departments: _departments,
                onStudentTap: _showStudentProfile,
                showGroupHeaders: false,
                isCompact: true,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDepartmentView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Group students by department
    final studentsByDepartment = <String, List<Student>>{};
    for (final student in _filteredStudents) {
      final departmentName = student.departmentName;
      studentsByDepartment.putIfAbsent(departmentName, () => []).add(student);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        itemCount: studentsByDepartment.keys.length,
        itemBuilder: (context, index) {
          final departmentName = studentsByDepartment.keys.elementAt(index);
          final students = studentsByDepartment[departmentName]!;

          return ExpansionTile(
            title: Text(
              departmentName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${students.length} students'),
            children: [
              StudentListView(
                students: students,
                courses: _courses,
                faculties: _faculties,
                departments: _departments,
                onStudentTap: _showStudentProfile,
                showGroupHeaders: false,
                isCompact: true,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAnalyticsView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Student Distribution',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                FutureBuilder<Map<String, int>>(
                  future: _studentService.getStudentsByLevel(widget.teacherId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const CircularProgressIndicator();
                    }

                    return Column(
                      children: snapshot.data!.entries.map((entry) {
                        return ListTile(
                          title: Text(entry.key.toUpperCase()),
                          trailing: Text('${entry.value} students'),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Department Distribution',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                FutureBuilder<Map<String, int>>(
                  future: _studentService.getStudentsByDepartmentStats(widget.teacherId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const CircularProgressIndicator();
                    }

                    return Column(
                      children: snapshot.data!.entries.map((entry) {
                        return ListTile(
                          title: Text(entry.key),
                          trailing: Text('${entry.value} students'),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _hasActiveFilters() {
    return _selectedFacultyId != null ||
        _selectedDepartmentId != null ||
        _selectedCourseId != null ||
        _selectedLevel != null ||
        _selectedStatus != null ||
        _selectedYear != null ||
        _searchQuery.isNotEmpty;
  }
}