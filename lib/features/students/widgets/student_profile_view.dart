import 'package:flutter/material.dart';
import '../../../core/models/student.dart';
import '../../../core/services/student_service.dart';

class StudentProfileView extends StatefulWidget {
  final Student student;
  final String teacherId;

  const StudentProfileView({
    Key? key,
    required this.student,
    required this.teacherId,
  }) : super(key: key);

  @override
  State<StudentProfileView> createState() => _StudentProfileViewState();
}

class _StudentProfileViewState extends State<StudentProfileView> with SingleTickerProviderStateMixin {
  final StudentService _studentService = StudentService.instance;
  late TabController _tabController;

  List<CourseEnrollment> _enrollments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEnrollments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadEnrollments() async {
    setState(() => _isLoading = true);

    try {
      final enrollments = await _studentService.getStudentEnrollments(widget.student.id);
      if (mounted) {
        setState(() {
          _enrollments = enrollments;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading enrollments: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.student.fullName),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'Profile'),
            Tab(icon: Icon(Icons.school), text: 'Enrollments'),
            Tab(icon: Icon(Icons.analytics), text: 'Performance'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProfileTab(),
          _buildEnrollmentsTab(),
          _buildPerformanceTab(),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Profile header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: _getAvatarColor(widget.student.firstName),
                  child: Text(
                    widget.student.firstName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.student.fullName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ID: ${widget.student.studentId}',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildStatusChip(widget.student.academicStatus),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Contact information
        _buildInfoCard(
          title: 'Contact Information',
          icon: Icons.contact_mail,
          children: [
            _buildInfoRow('Email', widget.student.email, Icons.email),
            if (widget.student.phone != null)
              _buildInfoRow('Phone', widget.student.phone!, Icons.phone),
            if (widget.student.address != null)
              _buildInfoRow('Address', widget.student.address!, Icons.location_on),
          ],
        ),
        const SizedBox(height: 16),

        // Academic information
        _buildInfoCard(
          title: 'Academic Information',
          icon: Icons.school,
          children: [
            _buildInfoRow('Faculty', widget.student.facultyName, Icons.business),
            _buildInfoRow('Department', widget.student.departmentName, Icons.apartment),
            if (widget.student.program != null)
              _buildInfoRow('Program', widget.student.program!, Icons.book),
            _buildInfoRow('Level', widget.student.level.displayName, Icons.grade),
            _buildInfoRow('Year of Study', 'Year ${widget.student.yearOfStudy}', Icons.calendar_today),
            if (widget.student.gpa != null)
              _buildInfoRow('GPA', widget.student.gpaDisplay, Icons.star),
            _buildInfoRow('Enrollment Date', _formatDate(widget.student.enrollmentDate), Icons.date_range),
          ],
        ),
        const SizedBox(height: 16),

        // Personal information
        if (widget.student.dateOfBirth != null || widget.student.gender != null || widget.student.nationality != null)
          _buildInfoCard(
            title: 'Personal Information',
            icon: Icons.person,
            children: [
              if (widget.student.dateOfBirth != null)
                _buildInfoRow('Date of Birth', _formatDate(widget.student.dateOfBirth!), Icons.cake),
              if (widget.student.age > 0)
                _buildInfoRow('Age', '${widget.student.age} years', Icons.access_time),
              if (widget.student.gender != null)
                _buildInfoRow('Gender', widget.student.gender!.displayName, Icons.person_outline),
              if (widget.student.nationality != null)
                _buildInfoRow('Nationality', widget.student.nationality!, Icons.flag),
            ],
          ),
        const SizedBox(height: 16),

        // Emergency contact
        if (widget.student.emergencyContact != null || widget.student.emergencyPhone != null)
          _buildInfoCard(
            title: 'Emergency Contact',
            icon: Icons.emergency,
            children: [
              if (widget.student.emergencyContact != null)
                _buildInfoRow('Contact Name', widget.student.emergencyContact!, Icons.person),
              if (widget.student.emergencyPhone != null)
                _buildInfoRow('Contact Phone', widget.student.emergencyPhone!, Icons.phone),
            ],
          ),
      ],
    );
  }

  Widget _buildEnrollmentsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_enrollments.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No enrollments found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'This student is not enrolled in any of your courses',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _enrollments.length,
      itemBuilder: (context, index) {
        final enrollment = _enrollments[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getEnrollmentStatusColor(enrollment.status),
              child: Icon(
                _getEnrollmentStatusIcon(enrollment.status),
                color: Colors.white,
              ),
            ),
            title: Text(
              '${enrollment.courseCode} - ${enrollment.courseName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enrolled: ${_formatDate(enrollment.enrolledAt)}'),
                if (enrollment.finalGrade != null)
                  Text('Grade: ${enrollment.gradeDisplay}'),
                Text('Attendance: ${enrollment.attendanceDisplay}'),
              ],
            ),
            trailing: _buildEnrollmentStatusChip(enrollment.status),
          ),
        );
      },
    );
  }

  Widget _buildPerformanceTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final completedEnrollments = _enrollments.where((e) => e.finalGrade != null).toList();
    final averageGrade = completedEnrollments.isEmpty
        ? 0.0
        : completedEnrollments.map((e) => e.finalGrade!).reduce((a, b) => a + b) / completedEnrollments.length;

    final totalAttendance = _enrollments.isEmpty
        ? 0.0
        : _enrollments.map((e) => e.attendancePercentage).reduce((a, b) => a + b) / _enrollments.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Performance summary
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Performance Summary',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildPerformanceMetric(
                      title: 'Overall GPA',
                      value: widget.student.gpaDisplay,
                      icon: Icons.star,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 16),
                    _buildPerformanceMetric(
                      title: 'Course Average',
                      value: averageGrade.toStringAsFixed(1),
                      icon: Icons.grade,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 16),
                    _buildPerformanceMetric(
                      title: 'Attendance',
                      value: '${totalAttendance.toStringAsFixed(1)}%',
                      icon: Icons.check_circle,
                      color: Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Course performance
        if (completedEnrollments.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Course Grades',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...completedEnrollments.map((enrollment) => ListTile(
                    title: Text(enrollment.courseName),
                    subtitle: Text(enrollment.courseCode),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getGradeColor(enrollment.finalGrade!),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        enrollment.gradeDisplay,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(AcademicStatus status) {
    Color color;
    IconData icon;
    String label;

    switch (status) {
      case AcademicStatus.active:
        color = Colors.green;
        icon = Icons.check_circle;
        label = 'Active';
        break;
      case AcademicStatus.inactive:
        color = Colors.grey;
        icon = Icons.pause_circle;
        label = 'Inactive';
        break;
      case AcademicStatus.graduated:
        color = Colors.blue;
        icon = Icons.school;
        label = 'Graduated';
        break;
      case AcademicStatus.dropped:
        color = Colors.red;
        icon = Icons.cancel;
        label = 'Dropped';
        break;
      case AcademicStatus.suspended:
        color = Colors.orange;
        icon = Icons.warning;
        label = 'Suspended';
        break;
      case AcademicStatus.transfer:
        color = Colors.purple;
        icon = Icons.swap_horiz;
        label = 'Transfer';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnrollmentStatusChip(EnrollmentStatus status) {
    Color color;
    switch (status) {
      case EnrollmentStatus.active:
        color = Colors.green;
        break;
      case EnrollmentStatus.completed:
        color = Colors.blue;
        break;
      case EnrollmentStatus.dropped:
        color = Colors.red;
        break;
      case EnrollmentStatus.failed:
        color = Colors.orange;
        break;
      case EnrollmentStatus.withdrawn:
        color = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildPerformanceMetric({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getAvatarColor(String name) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    final hash = name.hashCode;
    return colors[hash.abs() % colors.length];
  }

  Color _getEnrollmentStatusColor(EnrollmentStatus status) {
    switch (status) {
      case EnrollmentStatus.active:
        return Colors.green;
      case EnrollmentStatus.completed:
        return Colors.blue;
      case EnrollmentStatus.dropped:
        return Colors.red;
      case EnrollmentStatus.failed:
        return Colors.orange;
      case EnrollmentStatus.withdrawn:
        return Colors.grey;
    }
  }

  IconData _getEnrollmentStatusIcon(EnrollmentStatus status) {
    switch (status) {
      case EnrollmentStatus.active:
        return Icons.play_arrow;
      case EnrollmentStatus.completed:
        return Icons.check;
      case EnrollmentStatus.dropped:
        return Icons.close;
      case EnrollmentStatus.failed:
        return Icons.warning;
      case EnrollmentStatus.withdrawn:
        return Icons.remove;
    }
  }

  Color _getGradeColor(double grade) {
    if (grade >= 90) return Colors.green;
    if (grade >= 80) return Colors.lightGreen;
    if (grade >= 70) return Colors.orange;
    if (grade >= 60) return Colors.deepOrange;
    return Colors.red;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}