import 'package:flutter/material.dart';
import '../../../core/models/message.dart';
import '../../../core/models/student.dart';
import '../../../core/models/course.dart';
import '../../../core/services/message_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/course_service.dart';

class CreateChatDialog extends StatefulWidget {
  final String teacherId;
  final Function(Chat) onChatCreated;

  const CreateChatDialog({
    super.key,
    required this.teacherId,
    required this.onChatCreated,
  });

  @override
  State<CreateChatDialog> createState() => _CreateChatDialogState();
}

class _CreateChatDialogState extends State<CreateChatDialog> with TickerProviderStateMixin {
  late TabController _tabController;
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  final MessageService _messageService = MessageService.instance;
  final StudentService _studentService = StudentService.instance;
  final CourseService _courseService = CourseService.instance;

  List<Student> _allStudents = [];
  List<Student> _selectedStudents = [];
  List<Course> _courses = [];
  Course? _selectedCourse;
  ChatType _selectedChatType = ChatType.direct;
  bool _isLoading = false;
  String _searchQuery = '';

  // Chat settings
  bool _allowStudentMessages = true;
  bool _allowFileSharing = true;
  bool _allowPolls = false;
  bool _requireModeration = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final students = await _studentService.getStudentsByTeacher(widget.teacherId);
      final courses = await _courseService.getCoursesByTeacher(widget.teacherId);

      if (mounted) {
        setState(() {
          _allStudents = students;
          _courses = courses;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> _createChat() async {
    if (_selectedChatType == ChatType.direct && _selectedStudents.length != 1) {
      _showError('Veuillez sélectionner exactement un étudiant pour une discussion directe');
      return;
    }

    if (_selectedChatType != ChatType.direct && _nameController.text.trim().isEmpty) {
      _showError('Veuillez entrer un nom de discussion');
      return;
    }

    if (_selectedStudents.isEmpty) {
      _showError('Veuillez sélectionner au moins un participant');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final chatName = _selectedChatType == ChatType.direct
          ? 'Direct Chat'
          : _nameController.text.trim();

      final participants = [widget.teacherId, ..._selectedStudents.map((s) => s.id)];

      Chat chat;
      if (_selectedChatType == ChatType.direct) {
        chat = await _messageService.createDirectChat(widget.teacherId, _selectedStudents.first.id);
      } else {
        chat = await _messageService.createChat(
          name: chatName,
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          type: _selectedChatType,
          courseId: _selectedCourse?.id,
          participants: participants,
          createdBy: widget.teacherId,
          allowStudentMessages: _allowStudentMessages,
          allowFileSharing: _allowFileSharing,
          allowPolls: _allowPolls,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        widget.onChatCreated(chat);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Erreur lors de la création de la discussion: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      child: Container(
        width: 600,
        height: 700,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'Créer Nouvelle Discussion',
                  style: theme.textTheme.headlineSmall,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: theme.colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.person), text: 'Directe'),
                Tab(icon: Icon(Icons.school), text: 'Cours'),
                Tab(icon: Icon(Icons.group), text: 'Groupe'),
                Tab(icon: Icon(Icons.campaign), text: 'Canal'),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDirectChatTab(),
                  _buildCourseChannelTab(),
                  _buildGroupChatTab(),
                  _buildAnnouncementChannelTab(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _createChat,
                  child: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Créer Discussion'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectChatTab() {
    _selectedChatType = ChatType.direct;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sélectionnez un étudiant pour démarrer une conversation directe',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Expanded(
          child: _buildStudentsList(singleSelection: true),
        ),
      ],
    );
  }

  Widget _buildCourseChannelTab() {
    _selectedChatType = ChatType.course_channel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Nom du Canal',
            hintText: 'ex: CS101 - Discussion Générale',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'Description (Optionnelle)',
            hintText: 'Décrivez à quoi sert ce canal...',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<Course>(
          decoration: const InputDecoration(
            labelText: 'Cours',
            border: OutlineInputBorder(),
          ),
          value: _selectedCourse,
          items: _courses.map((course) {
            return DropdownMenuItem(
              value: course,
              child: Text('${course.courseCode} - ${course.courseName}'),
            );
          }).toList(),
          onChanged: (course) => setState(() => _selectedCourse = course),
        ),
        const SizedBox(height: 16),
        _buildChatSettings(),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Expanded(
          child: _buildStudentsList(),
        ),
      ],
    );
  }

  Widget _buildGroupChatTab() {
    _selectedChatType = ChatType.study_group;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Nom du Groupe',
            hintText: 'ex: Groupe d\'\u00c9tude pour Examen',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'Description (Optional)',
            hintText: 'À quoi sert ce groupe?',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        _buildChatSettings(),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Expanded(
          child: _buildStudentsList(),
        ),
      ],
    );
  }

  Widget _buildAnnouncementChannelTab() {
    _selectedChatType = ChatType.announcement_channel;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Channel Name',
            hintText: 'ex: Annonces de Cours',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'Description (Optional)',
            hintText: 'Annonces importantes et mises à jour',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Les canaux d\'annonces sont en lecture seule pour les étudiants. Seuls les enseignants peuvent publier des messages.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Expanded(
          child: _buildStudentsList(),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      decoration: const InputDecoration(
        hintText: 'Rechercher des étudiants...',
        prefixIcon: Icon(Icons.search),
        border: OutlineInputBorder(),
      ),
      onChanged: (value) => setState(() => _searchQuery = value),
    );
  }

  Widget _buildStudentsList({bool singleSelection = false}) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filteredStudents = _allStudents.where((student) {
      if (_searchQuery.isEmpty) return true;
      return student.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             student.email.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    if (filteredStudents.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty ? 'Aucun étudiant trouvé' : 'Aucun étudiant ne correspond à votre recherche',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredStudents.length,
      itemBuilder: (context, index) {
        final student = filteredStudents[index];
        final isSelected = _selectedStudents.contains(student);

        return CheckboxListTile(
          title: Text(student.fullName),
          subtitle: Text(student.email),
          secondary: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Text(
              student.fullName.isNotEmpty ? student.fullName[0].toUpperCase() : '?',
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
          value: isSelected,
          onChanged: (bool? value) {
            setState(() {
              if (singleSelection) {
                _selectedStudents.clear();
                if (value == true) {
                  _selectedStudents.add(student);
                }
              } else {
                if (value == true) {
                  _selectedStudents.add(student);
                } else {
                  _selectedStudents.remove(student);
                }
              }
            });
          },
        );
      },
    );
  }

  Widget _buildChatSettings() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paramètres de Discussion',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          title: const Text('Autoriser les messages d\'\u00e9tudiants'),
          subtitle: const Text('Les étudiants peuvent envoyer des messages dans cette discussion'),
          value: _allowStudentMessages,
          onChanged: _selectedChatType != ChatType.announcement_channel
              ? (value) => setState(() => _allowStudentMessages = value ?? true)
              : null,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          title: const Text('Autoriser le partage de fichiers'),
          subtitle: const Text('Les membres peuvent partager des fichiers et images'),
          value: _allowFileSharing,
          onChanged: (value) => setState(() => _allowFileSharing = value ?? true),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          title: const Text('Autoriser les sondages'),
          subtitle: const Text('Les membres peuvent créer des sondages et enquêtes'),
          value: _allowPolls,
          onChanged: (value) => setState(() => _allowPolls = value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}