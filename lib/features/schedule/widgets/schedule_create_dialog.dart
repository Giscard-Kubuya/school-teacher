import 'package:flutter/material.dart';
import '../../../core/models/schedule.dart';

class ScheduleCreateDialog extends StatefulWidget {
  final String teacherId;
  final Schedule? schedule;
  final DateTime? initialDate;
  final Function(Schedule) onScheduleCreated;

  const ScheduleCreateDialog({
    Key? key,
    required this.teacherId,
    this.schedule,
    this.initialDate,
    required this.onScheduleCreated,
  }) : super(key: key);

  @override
  State<ScheduleCreateDialog> createState() => _ScheduleCreateDialogState();
}

class _ScheduleCreateDialogState extends State<ScheduleCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form controllers
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  late TextEditingController _courseNameController;
  late TextEditingController _maxParticipantsController;
  late TextEditingController _meetingUrlController;
  late TextEditingController _notesController;

  // Form values
  ScheduleType _selectedType = ScheduleType.lecture;
  ScheduleStatus _selectedStatus = ScheduleStatus.scheduled;
  SchedulePriority _selectedPriority = SchedulePriority.medium;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 30);
  bool _isRecurring = false;
  RecurrenceType _recurrenceType = RecurrenceType.weekly;
  int _recurrenceInterval = 1;
  DateTime? _recurrenceEndDate;
  int? _recurrenceOccurrences;
  String? _selectedColor;

  final List<String> _colorOptions = [
    '#2196F3', '#4CAF50', '#FF9800', '#F44336', '#9C27B0',
    '#3F51B5', '#009688', '#795548', '#607D8B', '#E91E63',
  ];

  @override
  void initState() {
    super.initState();
    final schedule = widget.schedule;

    _titleController = TextEditingController(text: schedule?.title ?? '');
    _descriptionController = TextEditingController(text: schedule?.description ?? '');
    _locationController = TextEditingController(text: schedule?.location ?? '');
    _courseNameController = TextEditingController(text: schedule?.courseName ?? '');
    _maxParticipantsController = TextEditingController(
      text: schedule?.maxParticipants?.toString() ?? '',
    );
    _meetingUrlController = TextEditingController(text: schedule?.meetingUrl ?? '');
    _notesController = TextEditingController(text: schedule?.notes ?? '');

    if (schedule != null) {
      _selectedType = schedule.type;
      _selectedStatus = schedule.status;
      _selectedPriority = schedule.priority;
      _selectedDate = DateTime(
        schedule.startTime.year,
        schedule.startTime.month,
        schedule.startTime.day,
      );
      _startTime = TimeOfDay.fromDateTime(schedule.startTime);
      _endTime = TimeOfDay.fromDateTime(schedule.endTime);
      _isRecurring = schedule.isRecurring;
      _selectedColor = schedule.color;

      if (schedule.recurrencePattern != null) {
        _recurrenceType = schedule.recurrencePattern!.type;
        _recurrenceInterval = schedule.recurrencePattern!.interval;
        _recurrenceEndDate = schedule.recurrencePattern!.endDate;
        _recurrenceOccurrences = schedule.recurrencePattern!.occurrences;
      }
    } else if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _courseNameController.dispose();
    _maxParticipantsController.dispose();
    _meetingUrlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Dialog(
      child: Container(
        width: size.width * 0.9,
        height: size.height * 0.9,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.event,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.schedule == null ? 'Créer un Planning' : 'Modifier le Planning',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Basic Information
                      _buildSectionTitle('Informations de Base'),
                      _buildTextField(
                        controller: _titleController,
                        label: 'Titre',
                        icon: Icons.title,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Le titre est requis';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        icon: Icons.description,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(child: _buildTypeDropdown()),
                          const SizedBox(width: 16),
                          Expanded(child: _buildStatusDropdown()),
                        ],
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(child: _buildPriorityDropdown()),
                          const SizedBox(width: 16),
                          Expanded(child: _buildColorPicker()),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Date and Time
                      _buildSectionTitle('Date et Heure'),
                      Row(
                        children: [
                          Expanded(child: _buildDatePicker()),
                          const SizedBox(width: 16),
                          Expanded(child: _buildTimePickers()),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Location and Course
                      _buildSectionTitle('Lieu et Cours'),
                      _buildTextField(
                        controller: _locationController,
                        label: 'Lieu',
                        icon: Icons.location_on,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _courseNameController,
                        label: 'Nom du Cours',
                        icon: Icons.school,
                      ),
                      const SizedBox(height: 24),

                      // Participants and Meeting
                      _buildSectionTitle('Participants et Réunion'),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _maxParticipantsController,
                              label: 'Nombre Max de Participants',
                              icon: Icons.people,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _meetingUrlController,
                              label: 'URL de la Réunion',
                              icon: Icons.video_call,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Recurrence
                      _buildSectionTitle('Récurrence'),
                      _buildRecurrenceSection(),
                      const SizedBox(height: 24),

                      // Notes
                      _buildSectionTitle('Notes'),
                      _buildTextField(
                        controller: _notesController,
                        label: 'Notes Additionnelles',
                        icon: Icons.note,
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Action buttons
            const SizedBox(height: 24),
            Row(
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
                    onPressed: _isLoading ? null : _saveSchedule,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.schedule == null ? 'Créer' : 'Mettre à Jour'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int? maxLines,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines ?? 1,
      enabled: !_isLoading,
    );
  }

  Widget _buildTypeDropdown() {
    return DropdownButtonFormField<ScheduleType>(
      decoration: const InputDecoration(
        labelText: 'Type',
        prefixIcon: Icon(Icons.category),
        border: OutlineInputBorder(),
      ),
      value: _selectedType,
      items: ScheduleType.values.map((type) {
        return DropdownMenuItem(
          value: type,
          child: Text(_getTypeDisplayName(type)),
        );
      }).toList(),
      onChanged: _isLoading ? null : (value) {
        setState(() => _selectedType = value!);
      },
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<ScheduleStatus>(
      decoration: const InputDecoration(
        labelText: 'Statut',
        prefixIcon: Icon(Icons.flag),
        border: OutlineInputBorder(),
      ),
      value: _selectedStatus,
      items: ScheduleStatus.values.map((status) {
        return DropdownMenuItem(
          value: status,
          child: Text(_getStatusDisplayName(status)),
        );
      }).toList(),
      onChanged: _isLoading ? null : (value) {
        setState(() => _selectedStatus = value!);
      },
    );
  }

  Widget _buildPriorityDropdown() {
    return DropdownButtonFormField<SchedulePriority>(
      decoration: const InputDecoration(
        labelText: 'Priorité',
        prefixIcon: Icon(Icons.priority_high),
        border: OutlineInputBorder(),
      ),
      value: _selectedPriority,
      items: SchedulePriority.values.map((priority) {
        return DropdownMenuItem(
          value: priority,
          child: Text(_getPriorityDisplayName(priority)),
        );
      }).toList(),
      onChanged: _isLoading ? null : (value) {
        setState(() => _selectedPriority = value!);
      },
    );
  }

  Widget _buildColorPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Couleur'),
        const SizedBox(height: 8),
        Container(
          height: 56,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: _colorOptions.map((colorHex) {
              final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
              final isSelected = _selectedColor == colorHex;

              return GestureDetector(
                onTap: () => setState(() => _selectedColor = colorHex),
                child: Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected ? Border.all(color: Colors.black, width: 3) : null,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: _isLoading ? null : _selectDate,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date',
          prefixIcon: Icon(Icons.calendar_today),
          border: OutlineInputBorder(),
        ),
        child: Text(_formatDate(_selectedDate)),
      ),
    );
  }

  Widget _buildTimePickers() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _isLoading ? null : _selectStartTime,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Heure de Début',
                    prefixIcon: Icon(Icons.access_time),
                    border: OutlineInputBorder(),
                  ),
                  child: Text(_startTime.format(context)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: _isLoading ? null : _selectEndTime,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Heure de Fin',
                    prefixIcon: Icon(Icons.access_time_filled),
                    border: OutlineInputBorder(),
                  ),
                  child: Text(_endTime.format(context)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecurrenceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: const Text('Événement Récurrent'),
          value: _isRecurring,
          onChanged: _isLoading ? null : (value) {
            setState(() => _isRecurring = value ?? false);
          },
        ),
        if (_isRecurring) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<RecurrenceType>(
                  decoration: const InputDecoration(
                    labelText: 'Répéter',
                    border: OutlineInputBorder(),
                  ),
                  value: _recurrenceType,
                  items: RecurrenceType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getRecurrenceDisplayName(type)),
                    );
                  }).toList(),
                  onChanged: _isLoading ? null : (value) {
                    setState(() => _recurrenceType = value!);
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Chaque',
                    border: OutlineInputBorder(),
                  ),
                  initialValue: _recurrenceInterval.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _recurrenceInterval = int.tryParse(value) ?? 1;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _isLoading ? null : _selectRecurrenceEndDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date de Fin (Optionnel)',
                prefixIcon: Icon(Icons.event_busy),
                border: OutlineInputBorder(),
              ),
              child: Text(_recurrenceEndDate != null
                  ? _formatDate(_recurrenceEndDate!)
                  : 'Pas de date de fin'),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _selectStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (time != null) {
      setState(() {
        _startTime = time;
        // Auto-adjust end time if it's before start time
        if (_endTime.hour < time.hour ||
            (_endTime.hour == time.hour && _endTime.minute <= time.minute)) {
          _endTime = TimeOfDay(
            hour: (time.hour + 1) % 24,
            minute: time.minute,
          );
        }
      });
    }
  }

  Future<void> _selectEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (time != null) {
      setState(() => _endTime = time);
    }
  }

  Future<void> _selectRecurrenceEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _recurrenceEndDate ?? _selectedDate.add(const Duration(days: 30)),
      firstDate: _selectedDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date != null) {
      setState(() => _recurrenceEndDate = date);
    }
  }

  Future<void> _saveSchedule() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final startDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _startTime.hour,
        _startTime.minute,
      );

      final endDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _endTime.hour,
        _endTime.minute,
      );

      final schedule = Schedule(
        id: widget.schedule?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        teacherId: widget.teacherId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        type: _selectedType,
        startTime: startDateTime,
        endTime: endDateTime,
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        courseName: _courseNameController.text.trim().isEmpty
            ? null
            : _courseNameController.text.trim(),
        isRecurring: _isRecurring,
        recurrencePattern: _isRecurring
            ? RecurrencePattern(
                type: _recurrenceType,
                interval: _recurrenceInterval,
                endDate: _recurrenceEndDate,
                occurrences: _recurrenceOccurrences,
              )
            : null,
        status: _selectedStatus,
        maxParticipants: _maxParticipantsController.text.trim().isEmpty
            ? null
            : int.tryParse(_maxParticipantsController.text.trim()),
        meetingUrl: _meetingUrlController.text.trim().isEmpty
            ? null
            : _meetingUrlController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        priority: _selectedPriority,
        color: _selectedColor,
        createdAt: widget.schedule?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      Navigator.of(context).pop();
      widget.onScheduleCreated(schedule);
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la sauvegarde du planning: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getTypeDisplayName(ScheduleType type) {
    switch (type) {
      case ScheduleType.lecture:
        return 'Cours Magistral';
      case ScheduleType.lab:
        return 'Séance de Travaux Pratiques';
      case ScheduleType.tutorial:
        return 'Tutorat';
      case ScheduleType.exam:
        return 'Examen';
      case ScheduleType.meeting:
        return 'Réunion';
      case ScheduleType.seminar:
        return 'Séminaire';
      case ScheduleType.consultation:
        return 'Consultation';
      case ScheduleType.conference:
        return 'Conférence';
      case ScheduleType.workshop:
        return 'Atelier';
      case ScheduleType.break_time:
        return 'Pause';
      case ScheduleType.office_hours:
        return 'Heures de Bureau';
      case ScheduleType.other:
        return 'Autre';
    }
  }

  String _getStatusDisplayName(ScheduleStatus status) {
    switch (status) {
      case ScheduleStatus.scheduled:
        return 'Planifié';
      case ScheduleStatus.inProgress:
        return 'En Cours';
      case ScheduleStatus.completed:
        return 'Terminé';
      case ScheduleStatus.cancelled:
        return 'Annulé';
      case ScheduleStatus.postponed:
        return 'Reporté';
    }
  }

  String _getPriorityDisplayName(SchedulePriority priority) {
    switch (priority) {
      case SchedulePriority.low:
        return 'Faible';
      case SchedulePriority.medium:
        return 'Moyen';
      case SchedulePriority.high:
        return 'Élevé';
      case SchedulePriority.urgent:
        return 'Urgent';
    }
  }

  String _getRecurrenceDisplayName(RecurrenceType type) {
    switch (type) {
      case RecurrenceType.daily:
        return 'Quotidien';
      case RecurrenceType.weekly:
        return 'Hebdomadaire';
      case RecurrenceType.monthly:
        return 'Mensuel';
      case RecurrenceType.yearly:
        return 'Annuel';
    }
  }
}