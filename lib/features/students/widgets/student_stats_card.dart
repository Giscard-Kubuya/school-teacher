import 'package:flutter/material.dart';

class StudentStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const StudentStatsCard({
    Key? key,
    required this.stats,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildStatItem(
                icon: Icons.people,
                title: 'Total Étudiants',
                value: '${stats['totalStudents'] ?? 0}',
                color: Colors.blue,
              ),
              const SizedBox(width: 16),
              _buildStatItem(
                icon: Icons.school,
                title: 'Inscriptions Actives',
                value: '${stats['activeEnrollments'] ?? 0}',
                color: Colors.green,
              ),
              const SizedBox(width: 16),
              _buildStatItem(
                icon: Icons.grade,
                title: 'Note Moyenne',
                value: '${(stats['averageGrade'] ?? 0.0).toStringAsFixed(1)}',
                color: Colors.orange,
              ),
              const SizedBox(width: 16),
              _buildStatItem(
                icon: Icons.business,
                title: 'Facultés',
                value: '${stats['facultyCount'] ?? 0}',
                color: Colors.purple,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String title,
    required String value,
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
              fontSize: 20,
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
}