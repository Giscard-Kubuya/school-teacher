import 'package:flutter/material.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';

class StudentListView extends StatelessWidget {
  final List<Student> students;
  final List<Course> courses;
  final List<Faculty> faculties;
  final List<Department> departments;
  final Function(Student) onStudentTap;
  final bool showGroupHeaders;
  final bool isCompact;

  const StudentListView({
    Key? key,
    required this.students,
    required this.courses,
    required this.faculties,
    required this.departments,
    required this.onStudentTap,
    this.showGroupHeaders = true,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No students found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Students will appear here when they enroll in your courses',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: isCompact,
      physics: isCompact ? const NeverScrollableScrollPhysics() : null,
      itemCount: students.length,
      itemBuilder: (context, index) {
        final student = students[index];
        return StudentCard(
          student: student,
          courses: courses,
          onTap: () => onStudentTap(student),
          isCompact: isCompact,
        );
      },
    );
  }
}

class StudentCard extends StatelessWidget {
  final Student student;
  final List<Course> courses;
  final VoidCallback onTap;
  final bool isCompact;

  const StudentCard({
    Key? key,
    required this.student,
    required this.courses,
    required this.onTap,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 16,
        vertical: isCompact ? 4 : 8,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Profile picture placeholder
                  CircleAvatar(
                    radius: isCompact ? 20 : 24,
                    backgroundColor: _getAvatarColor(student.firstName),
                    child: Text(
                      student.firstName[0].toUpperCase(),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isCompact ? 16 : 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: isCompact ? 14 : 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'ID: ${student.studentId}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: isCompact ? 12 : 14,
                          ),
                        ),
                        if (!isCompact)
                          Text(
                            student.email,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildStatusChip(student.academicStatus),
                      if (!isCompact) ...[
                        const SizedBox(height: 4),
                        _buildLevelChip(student.level),
                      ],
                    ],
                  ),
                ],
              ),
              if (!isCompact) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.school, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        student.departmentInfo,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.grade, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      student.gpaDisplay,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      student.academicInfo,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    if (student.age > 0) ...[
                      Icon(Icons.cake, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${student.age} years',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelChip(AcademicLevel level) {
    Color color;
    switch (level) {
      case AcademicLevel.undergraduate:
        color = Colors.blue;
        break;
      case AcademicLevel.graduate:
        color = Colors.green;
        break;
      case AcademicLevel.masters:
        color = Colors.orange;
        break;
      case AcademicLevel.phd:
        color = Colors.purple;
        break;
      case AcademicLevel.postdoc:
        color = Colors.red;
        break;
      case AcademicLevel.certificate:
        color = Colors.teal;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        level.displayName,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}