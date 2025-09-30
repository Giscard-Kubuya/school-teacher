import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/assignment.dart';
import '../../../core/services/assignment_service.dart';

class GradingDashboard extends StatefulWidget {
  final Assignment assignment;
  final String teacherId;

  const GradingDashboard({
    super.key,
    required this.assignment,
    required this.teacherId,
  });

  @override
  State<GradingDashboard> createState() => _GradingDashboardState();
}

class _GradingDashboardState extends State<GradingDashboard>
    with TickerProviderStateMixin {
  final AssignmentService _assignmentService = AssignmentService.instance;
  late TabController _tabController;

  List<AssignmentSubmission> _submissions = [];
  List<AssignmentSubmission> _filteredSubmissions = [];
  AssignmentStatistics? _statistics;

  bool _isLoading = true;
  SubmissionStatus? _selectedStatus;
  String _searchQuery = '';

  final _gradeController = TextEditingController();
  final _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _gradeController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final submissions = await _assignmentService.getSubmissionsByAssignment(widget.assignment.id);
      final statistics = await _assignmentService.getAssignmentStatistics(widget.assignment.id);

      if (mounted) {
        setState(() {
          _submissions = submissions;
          _filteredSubmissions = submissions;
          _statistics = statistics;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des soumissions : $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      List<AssignmentSubmission> filtered = List.from(_submissions);

      if (_selectedStatus != null) {
        filtered = filtered.where((s) => s.status == _selectedStatus).toList();
      }

      if (_searchQuery.isNotEmpty) {
        filtered = filtered.where((s) =>
          (s.studentName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          s.studentId.toLowerCase().contains(_searchQuery.toLowerCase())
        ).toList();
      }

      _filteredSubmissions = filtered;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notation : ${widget.assignment.title}'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Soumissions'),
            Tab(icon: Icon(Icons.analytics), text: 'Statistiques'),
            Tab(icon: Icon(Icons.grade), text: 'Carnet de Notes'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualiser',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'auto_grade':
                  _autoGradeAll();
                  break;
                case 'export':
                  _exportGrades();
                  break;
                case 'bulk_feedback':
                  _showBulkFeedbackDialog();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'auto_grade',
                child: ListTile(
                  leading: Icon(Icons.auto_awesome),
                  title: Text('Notation Automatique pour Tous'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Exporter les Notes'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'bulk_feedback',
                child: ListTile(
                  leading: Icon(Icons.message),
                  title: Text('Commentaires en Lot'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSubmissionsTab(),
          _buildStatisticsTab(),
          _buildGradeBookTab(),
        ],
      ),
    );
  }

  Widget _buildSubmissionsTab() {
    return Column(
      children: [
        _buildSubmissionFilters(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildSubmissionsList(),
        ),
      ],
    );
  }

  Widget _buildSubmissionFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Rechercher par nom d\'étudiant ou ID...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 16),
              DropdownButton<SubmissionStatus?>(
                value: _selectedStatus,
                hint: const Text('Tous les Statuts'),
                items: [
                  const DropdownMenuItem<SubmissionStatus?>(
                    value: null,
                    child: Text('Tous les Statuts'),
                  ),
                  ...SubmissionStatus.values.map((status) {
                    return DropdownMenuItem<SubmissionStatus?>(
                      value: status,
                      child: Text(_getStatusDisplayName(status)),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() => _selectedStatus = value);
                  _applyFilters();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildSubmissionSummary(),
        ],
      ),
    );
  }

  Widget _buildSubmissionSummary() {
    final total = _submissions.length;
    final submitted = _submissions.where((s) => s.status != SubmissionStatus.draft).length;
    final graded = _submissions.where((s) => s.grade != null).length;
    final late = _submissions.where((s) => s.isLate).length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildSummaryItem('Total', total.toString(), Icons.people),
        _buildSummaryItem('Soumis', submitted.toString(), Icons.upload_file),
        _buildSummaryItem('Notés', graded.toString(), Icons.grade),
        _buildSummaryItem('En Retard', late.toString(), Icons.schedule),
      ],
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildSubmissionsList() {
    if (_filteredSubmissions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_turned_in, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Aucune soumission trouvée',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredSubmissions.length,
      itemBuilder: (context, index) {
        final submission = _filteredSubmissions[index];
        return _buildSubmissionCard(submission);
      },
    );
  }

  Widget _buildSubmissionCard(AssignmentSubmission submission) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSubmissionHeader(submission),
            const SizedBox(height: 12),
            _buildSubmissionContent(submission),
            const SizedBox(height: 12),
            _buildSubmissionActions(submission),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionHeader(AssignmentSubmission submission) {
    return Row(
      children: [
        CircleAvatar(
          child: Text(
            (submission.studentName?.isNotEmpty == true
                ? submission.studentName![0].toUpperCase()
                : submission.studentId[0].toUpperCase()),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                submission.studentName ?? submission.studentId,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                'Soumis : ${_formatDateTime(submission.submittedAt)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        _buildStatusChip(submission.status),
        if (submission.isLate) ...[
          const SizedBox(width: 8),
          Chip(
            label: const Text('RETARD'),
            backgroundColor: Colors.red.withOpacity(0.1),
            labelStyle: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmissionContent(AssignmentSubmission submission) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (submission.submissionText != null) ...[
          Text(
            'Texte de Soumission :',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              submission.submissionText!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (submission.attachments.isNotEmpty) ...[
          Text(
            'Pièces Jointes :',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: submission.attachments.map((attachment) {
              return Chip(
                avatar: const Icon(Icons.attachment, size: 16),
                label: Text(attachment),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],
        if (submission.grade != null) ...[
          Row(
            children: [
              Text(
                'Note : ',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                '${submission.grade!.toStringAsFixed(1)}/${widget.assignment.maxPoints.toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: _getGradeColor(submission.grade!),
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],
        if (submission.feedback != null) ...[
          Text(
            'Commentaires :',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            submission.feedback!,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }

  Widget _buildSubmissionActions(AssignmentSubmission submission) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton.icon(
          onPressed: () => _showGradingDialog(submission),
          icon: const Icon(Icons.grade, size: 16),
          label: Text(submission.grade != null ? 'Modifier la Note' : 'Noter'),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: () => _showSubmissionDetails(submission),
          icon: const Icon(Icons.visibility, size: 16),
          label: const Text('Voir'),
        ),
      ],
    );
  }

  Widget _buildStatisticsTab() {
    if (_statistics == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOverallStats(),
          const SizedBox(height: 24),
          _buildGradeDistribution(),
          const SizedBox(height: 24),
          _buildSubmissionMetrics(),
        ],
      ),
    );
  }

  Widget _buildGradeBookTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Carnet de Notes',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildGradeTable(),
        ],
      ),
    );
  }

  Widget _buildOverallStats() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques Générales',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 2,
              children: [
                _buildStatCard(
                  'Taux de Soumission',
                  '${_statistics!.submissionRate.toStringAsFixed(1)}%',
                  Icons.upload_file,
                  Colors.blue,
                ),
                _buildStatCard(
                  'Note Moyenne',
                  '${_statistics!.averageGrade.toStringAsFixed(1)}',
                  Icons.bar_chart,
                  Colors.green,
                ),
                _buildStatCard(
                  'Soumissions en Retard',
                  '${_statistics!.lateSubmissionRate.toStringAsFixed(1)}%',
                  Icons.schedule,
                  Colors.orange,
                ),
                _buildStatCard(
                  'Progrès de Notation',
                  '${_statistics!.gradingProgress.toStringAsFixed(1)}%',
                  Icons.trending_up,
                  Colors.purple,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildGradeDistribution() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Répartition des Notes',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            ..._statistics!.gradeDistribution.entries.map((entry) {
              final percentage = _statistics!.submittedCount > 0
                  ? (entry.value / _statistics!.submittedCount * 100).round()
                  : 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _getLetterGradeColor(entry.key),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('${entry.value} étudiants ($percentage%)'),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionMetrics() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Métriques de Soumission',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricItem(
                    'Total Étudiants',
                    _statistics!.totalStudents.toString(),
                    Icons.people,
                  ),
                ),
                Expanded(
                  child: _buildMetricItem(
                    'Soumis',
                    _statistics!.submittedCount.toString(),
                    Icons.upload_file,
                  ),
                ),
                Expanded(
                  child: _buildMetricItem(
                    'Notés',
                    _statistics!.gradedCount.toString(),
                    Icons.grade,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildGradeTable() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              ),
              child: Row(
                children: [
                  const Expanded(flex: 2, child: Text('Étudiant')),
                  const Expanded(child: Text('Statut')),
                  const Expanded(child: Text('Note')),
                  const Expanded(child: Text('Soumis')),
                  const SizedBox(width: 80),
                ],
              ),
            ),
            // Rows
            ..._submissions.map((submission) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(submission.studentName ?? submission.studentId),
                    ),
                    Expanded(
                      child: _buildStatusChip(submission.status),
                    ),
                    Expanded(
                      child: Text(
                        submission.grade != null
                            ? '${submission.grade!.toStringAsFixed(1)}/${widget.assignment.maxPoints.toStringAsFixed(1)}'
                            : 'Non noté',
                      ),
                    ),
                    Expanded(
                      child: Text(_formatDate(submission.submittedAt)),
                    ),
                    SizedBox(
                      width: 80,
                      child: IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showGradingDialog(submission),
                        tooltip: 'Noter',
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(SubmissionStatus status) {
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case SubmissionStatus.draft:
        backgroundColor = Colors.grey.withOpacity(0.2);
        textColor = Colors.grey.shade700;
        break;
      case SubmissionStatus.submitted:
        backgroundColor = Colors.blue.withOpacity(0.2);
        textColor = Colors.blue.shade700;
        break;
      case SubmissionStatus.grading:
        backgroundColor = Colors.orange.withOpacity(0.2);
        textColor = Colors.orange.shade700;
        break;
      case SubmissionStatus.graded:
        backgroundColor = Colors.green.withOpacity(0.2);
        textColor = Colors.green.shade700;
        break;
      case SubmissionStatus.returned:
        backgroundColor = Colors.purple.withOpacity(0.2);
        textColor = Colors.purple.shade700;
        break;
      case SubmissionStatus.resubmitted:
        backgroundColor = Colors.teal.withOpacity(0.2);
        textColor = Colors.teal.shade700;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _getStatusDisplayName(status),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  void _showGradingDialog(AssignmentSubmission submission) {
    _gradeController.text = submission.grade?.toString() ?? '';
    _feedbackController.text = submission.feedback ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Noter la Soumission - ${submission.studentName ?? submission.studentId}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _gradeController,
              decoration: InputDecoration(
                labelText: 'Note (sur ${widget.assignment.maxPoints})',
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _feedbackController,
              decoration: const InputDecoration(
                labelText: 'Commentaires',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => _saveGrade(submission),
            child: const Text('Enregistrer la Note'),
          ),
        ],
      ),
    );
  }

  void _showSubmissionDetails(AssignmentSubmission submission) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 600,
          height: 500,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Détails de la Soumission',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: _buildSubmissionContent(submission),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fermer'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _showGradingDialog(submission);
                    },
                    child: const Text('Noter'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBulkFeedbackDialog() {
    final feedbackController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Commentaires en Lot'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ces commentaires seront ajoutés à toutes les soumissions.'),
            const SizedBox(height: 16),
            TextFormField(
              controller: feedbackController,
              decoration: const InputDecoration(
                labelText: 'Commentaires',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _applyBulkFeedback(feedbackController.text);
            },
            child: const Text('Appliquer à Tous'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveGrade(AssignmentSubmission submission) async {
    final gradeText = _gradeController.text.trim();
    final feedback = _feedbackController.text.trim();

    if (gradeText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir une note')),
      );
      return;
    }

    final grade = double.tryParse(gradeText);
    if (grade == null || grade < 0 || grade > widget.assignment.maxPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('La note doit être entre 0 et ${widget.assignment.maxPoints}'),
        ),
      );
      return;
    }

    try {
      await _assignmentService.gradeSubmission(
        submission.id,
        grade,
        feedback.isEmpty ? null : feedback,
        null,
      );

      Navigator.of(context).pop();
      _loadData();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note enregistrée avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'enregistrement de la note : $e')),
      );
    }
  }

  Future<void> _autoGradeAll() async {
    if (!widget.assignment.autoGrade) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La notation automatique n\'est pas activée pour ce devoir'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Notation automatique des soumissions...'),
          ],
        ),
      ),
    );

    try {
      for (final submission in _submissions) {
        if (submission.grade == null) {
          await _assignmentService.autoGradeSubmission(submission.id);
        }
      }

      Navigator.of(context).pop();
      _loadData();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notation automatique terminée')),
      );
    } catch (e) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la notation automatique : $e')),
      );
    }
  }

  Future<void> _applyBulkFeedback(String feedback) async {
    if (feedback.trim().isEmpty) return;

    try {
      for (final submission in _submissions) {
        final updatedSubmission = AssignmentSubmission(
          id: submission.id,
          assignmentId: submission.assignmentId,
          studentId: submission.studentId,
          studentName: submission.studentName,
          submittedAt: submission.submittedAt,
          lastModifiedAt: DateTime.now(),
          status: submission.status,
          submissionText: submission.submissionText,
          attachments: submission.attachments,
          grade: submission.grade,
          feedback: feedback,
          rubricScores: submission.rubricScores,
          isLate: submission.isLate,
          attemptNumber: submission.attemptNumber,
          timeSpent: submission.timeSpent,
          answers: submission.answers,
          plagiarismScore: submission.plagiarismScore,
          gradedAt: submission.gradedAt,
          gradedBy: submission.gradedBy,
        );

        await _assignmentService.updateSubmission(updatedSubmission);
      }

      _loadData();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commentaires en lot appliqués avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'application des commentaires en lot : $e')),
      );
    }
  }

  void _exportGrades() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité d\'exportation pas encore implémentée')),
    );
  }

  Color _getGradeColor(double grade) {
    final percentage = (grade / widget.assignment.maxPoints) * 100;
    if (percentage >= 90) return Colors.green;
    if (percentage >= 80) return Colors.lightGreen;
    if (percentage >= 70) return Colors.orange;
    if (percentage >= 60) return Colors.deepOrange;
    return Colors.red;
  }

  Color _getLetterGradeColor(String letterGrade) {
    switch (letterGrade) {
      case 'A':
        return Colors.green;
      case 'B':
        return Colors.lightGreen;
      case 'C':
        return Colors.orange;
      case 'D':
        return Colors.deepOrange;
      case 'F':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusDisplayName(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.draft:
        return 'Brouillon';
      case SubmissionStatus.submitted:
        return 'Soumis';
      case SubmissionStatus.grading:
        return 'Notation';
      case SubmissionStatus.graded:
        return 'Noté';
      case SubmissionStatus.returned:
        return 'Retourné';
      case SubmissionStatus.resubmitted:
        return 'Resoumis';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}