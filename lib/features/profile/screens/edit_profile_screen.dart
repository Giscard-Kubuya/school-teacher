import 'package:flutter/material.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/services/profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  final TeacherProfile profile;
  final ValueChanged<TeacherProfile> onProfileUpdated;

  const EditProfileScreen({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TabController _tabController;

  bool _isSaving = false;

  // Controllers for form fields
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _middleNameController;
  late TextEditingController _preferredNameController;
  late TextEditingController _displayNameController;
  late TextEditingController _personalStatementController;
  late TextEditingController _researchInterestsController;
  late TextEditingController _officeLocationController;
  late TextEditingController _officeHoursController;
  late TextEditingController _nationalityController;
  late TextEditingController _languagesSpokenController;
  late TextEditingController _employeeIdController;

  // Contact controllers
  late TextEditingController _workEmailController;
  late TextEditingController _personalEmailController;
  late TextEditingController _workPhoneController;
  late TextEditingController _primaryPhoneController;
  late TextEditingController _secondaryPhoneController;
  late TextEditingController _linkedinController;
  late TextEditingController _academicProfileController;
  late TextEditingController _researchGateController;
  late TextEditingController _orcidController;

  // Selected values
  TeacherTitle? _selectedTitle;
  EmploymentStatus _selectedEmploymentStatus = EmploymentStatus.fullTime;
  TeacherLevel? _selectedTeachingLevel;
  List<TeacherSpecialization> _selectedSpecializations = [];
  List<String> _teachingSubjects = [];
  List<String> _certifications = [];
  List<String> _awards = [];
  List<String> _publications = [];
  DateTime? _dateOfBirth;
  DateTime? _hireDate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeControllers();
    _loadProfileData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _disposeControllers();
    super.dispose();
  }

  void _initializeControllers() {
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _middleNameController = TextEditingController();
    _preferredNameController = TextEditingController();
    _displayNameController = TextEditingController();
    _personalStatementController = TextEditingController();
    _researchInterestsController = TextEditingController();
    _officeLocationController = TextEditingController();
    _officeHoursController = TextEditingController();
    _nationalityController = TextEditingController();
    _languagesSpokenController = TextEditingController();
    _employeeIdController = TextEditingController();

    _workEmailController = TextEditingController();
    _personalEmailController = TextEditingController();
    _workPhoneController = TextEditingController();
    _primaryPhoneController = TextEditingController();
    _secondaryPhoneController = TextEditingController();
    _linkedinController = TextEditingController();
    _academicProfileController = TextEditingController();
    _researchGateController = TextEditingController();
    _orcidController = TextEditingController();
  }

  void _disposeControllers() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _preferredNameController.dispose();
    _displayNameController.dispose();
    _personalStatementController.dispose();
    _researchInterestsController.dispose();
    _officeLocationController.dispose();
    _officeHoursController.dispose();
    _nationalityController.dispose();
    _languagesSpokenController.dispose();
    _employeeIdController.dispose();

    _workEmailController.dispose();
    _personalEmailController.dispose();
    _workPhoneController.dispose();
    _primaryPhoneController.dispose();
    _secondaryPhoneController.dispose();
    _linkedinController.dispose();
    _academicProfileController.dispose();
    _researchGateController.dispose();
    _orcidController.dispose();
  }

  void _loadProfileData() {
    final profile = widget.profile;

    _firstNameController.text = profile.firstName ?? '';
    _lastNameController.text = profile.lastName ?? '';
    _middleNameController.text = profile.middleName ?? '';
    _preferredNameController.text = profile.preferredName ?? '';
    _displayNameController.text = profile.displayName ?? '';
    _personalStatementController.text = profile.personalStatement ?? '';
    _researchInterestsController.text = profile.researchInterests ?? '';
    _officeLocationController.text = profile.officeLocation ?? '';
    _officeHoursController.text = profile.officeHours ?? '';
    _nationalityController.text = profile.nationality ?? '';
    _languagesSpokenController.text = profile.languagesSpoken ?? '';
    _employeeIdController.text = profile.employeeId ?? '';

    _workEmailController.text = profile.contact.workEmail ?? '';
    _personalEmailController.text = profile.contact.personalEmail ?? '';
    _workPhoneController.text = profile.contact.workPhone ?? '';
    _primaryPhoneController.text = profile.contact.primaryPhone ?? '';
    _secondaryPhoneController.text = profile.contact.secondaryPhone ?? '';
    _linkedinController.text = profile.contact.linkedinProfile ?? '';
    _academicProfileController.text = profile.contact.academicProfile ?? '';
    _researchGateController.text = profile.contact.researchGateProfile ?? '';
    _orcidController.text = profile.contact.orcidId ?? '';

    _selectedTitle = profile.title;
    _selectedEmploymentStatus = profile.employmentStatus;
    _selectedTeachingLevel = profile.teachingLevel;
    _selectedSpecializations = List.from(profile.specializations);
    _teachingSubjects = List.from(profile.teachingSubjects);
    _certifications = List.from(profile.certifications);
    _awards = List.from(profile.awards);
    _publications = List.from(profile.publications);
    _dateOfBirth = profile.dateOfBirth;
    _hireDate = profile.hireDate;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final contact = Contact(
        workEmail: _workEmailController.text.trim().isEmpty
            ? null
            : _workEmailController.text.trim(),
        personalEmail: _personalEmailController.text.trim().isEmpty
            ? null
            : _personalEmailController.text.trim(),
        workPhone: _workPhoneController.text.trim().isEmpty
            ? null
            : _workPhoneController.text.trim(),
        primaryPhone: _primaryPhoneController.text.trim().isEmpty
            ? null
            : _primaryPhoneController.text.trim(),
        secondaryPhone: _secondaryPhoneController.text.trim().isEmpty
            ? null
            : _secondaryPhoneController.text.trim(),
        linkedinProfile: _linkedinController.text.trim().isEmpty
            ? null
            : _linkedinController.text.trim(),
        academicProfile: _academicProfileController.text.trim().isEmpty
            ? null
            : _academicProfileController.text.trim(),
        researchGateProfile: _researchGateController.text.trim().isEmpty
            ? null
            : _researchGateController.text.trim(),
        orcidId: _orcidController.text.trim().isEmpty
            ? null
            : _orcidController.text.trim(),
      );

      final updatedProfile = widget.profile.copyWith(
        title: _selectedTitle,
        firstName: _firstNameController.text.trim().isEmpty
            ? null
            : _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim().isEmpty
            ? null
            : _lastNameController.text.trim(),
        middleName: _middleNameController.text.trim().isEmpty
            ? null
            : _middleNameController.text.trim(),
        preferredName: _preferredNameController.text.trim().isEmpty
            ? null
            : _preferredNameController.text.trim(),
        displayName: _displayNameController.text.trim().isEmpty
            ? null
            : _displayNameController.text.trim(),
        dateOfBirth: _dateOfBirth,
        nationality: _nationalityController.text.trim().isEmpty
            ? null
            : _nationalityController.text.trim(),
        languagesSpoken: _languagesSpokenController.text.trim().isEmpty
            ? null
            : _languagesSpokenController.text.trim(),
        personalStatement: _personalStatementController.text.trim().isEmpty
            ? null
            : _personalStatementController.text.trim(),
        researchInterests: _researchInterestsController.text.trim().isEmpty
            ? null
            : _researchInterestsController.text.trim(),
        teachingSubjects: _teachingSubjects,
        specializations: _selectedSpecializations,
        teachingLevel: _selectedTeachingLevel,
        employmentStatus: _selectedEmploymentStatus,
        employeeId: _employeeIdController.text.trim().isEmpty
            ? null
            : _employeeIdController.text.trim(),
        hireDate: _hireDate,
        officeLocation: _officeLocationController.text.trim().isEmpty
            ? null
            : _officeLocationController.text.trim(),
        officeHours: _officeHoursController.text.trim().isEmpty
            ? null
            : _officeHoursController.text.trim(),
        contact: contact,
        certifications: _certifications,
        awards: _awards,
        publications: _publications,
        updatedAt: DateTime.now(),
      );

      final success = await ProfileService.instance.updateProfile(updatedProfile);

      if (success && mounted) {
        widget.onProfileUpdated(updatedProfile);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil mis à jour avec succès')),
        );
        Navigator.of(context).pop();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la mise à jour'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le profil'),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sauvegarder'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Personnel', icon: Icon(Icons.person)),
            Tab(text: 'Contact', icon: Icon(Icons.contact_page)),
            Tab(text: 'Professionnel', icon: Icon(Icons.work)),
            Tab(text: 'Détails', icon: Icon(Icons.info)),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildPersonalTab(),
            _buildContactTab(),
            _buildProfessionalTab(),
            _buildDetailsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Informations personnelles'),
          const SizedBox(height: 16),

          _buildDropdownField(
            'Titre',
            _selectedTitle,
            TeacherTitle.values.map((title) => DropdownMenuItem(
              value: title,
              child: Text(_getTitleText(title)),
            )).toList(),
            (value) => setState(() => _selectedTitle = value),
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _firstNameController,
            label: 'Prénom *',
            validator: (value) =>
                value?.isEmpty == true ? 'Le prénom est requis' : null,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _lastNameController,
            label: 'Nom *',
            validator: (value) =>
                value?.isEmpty == true ? 'Le nom est requis' : null,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _middleNameController,
            label: 'Deuxième prénom',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _preferredNameController,
            label: 'Nom préféré',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _displayNameController,
            label: 'Nom d\'affichage',
          ),
          const SizedBox(height: 16),

          _buildDateField(
            'Date de naissance',
            _dateOfBirth,
            (date) => setState(() => _dateOfBirth = date),
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _nationalityController,
            label: 'Nationalité',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _languagesSpokenController,
            label: 'Langues parlées',
            helperText: 'Séparez par des virgules',
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('À propos de moi'),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _personalStatementController,
            label: 'Déclaration personnelle',
            maxLines: 4,
            helperText: 'Décrivez brièvement votre philosophie d\'enseignement',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _researchInterestsController,
            label: 'Intérêts de recherche',
            maxLines: 3,
            helperText: 'Vos domaines de recherche et d\'intérêt',
          ),
        ],
      ),
    );
  }

  Widget _buildContactTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Emails'),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _workEmailController,
            label: 'Email professionnel *',
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value?.isEmpty == true) {
                return 'L\'email professionnel est requis';
              }
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value!)) {
                return 'Format d\'email invalide';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _personalEmailController,
            label: 'Email personnel',
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value?.isNotEmpty == true &&
                  !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value!)) {
                return 'Format d\'email invalide';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Téléphones'),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _workPhoneController,
            label: 'Téléphone professionnel',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _primaryPhoneController,
            label: 'Téléphone principal',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _secondaryPhoneController,
            label: 'Téléphone secondaire',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Profils professionnels'),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _linkedinController,
            label: 'LinkedIn',
            keyboardType: TextInputType.url,
            helperText: 'URL de votre profil LinkedIn',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _academicProfileController,
            label: 'Profil académique',
            keyboardType: TextInputType.url,
            helperText: 'Google Scholar, Academia.edu, etc.',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _researchGateController,
            label: 'ResearchGate',
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _orcidController,
            label: 'ORCID ID',
            helperText: '0000-0000-0000-0000',
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Informations professionnelles'),
          const SizedBox(height: 16),

          _buildDropdownField(
            'Statut d\'emploi',
            _selectedEmploymentStatus,
            EmploymentStatus.values.map((status) => DropdownMenuItem(
              value: status,
              child: Text(_getEmploymentStatusText(status)),
            )).toList(),
            (value) => setState(() => _selectedEmploymentStatus = value!),
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _employeeIdController,
            label: 'Numéro d\'employé',
          ),
          const SizedBox(height: 16),

          _buildDateField(
            'Date d\'embauche',
            _hireDate,
            (date) => setState(() => _hireDate = date),
          ),
          const SizedBox(height: 16),

          _buildDropdownField(
            'Niveau d\'enseignement',
            _selectedTeachingLevel,
            TeacherLevel.values.map((level) => DropdownMenuItem(
              value: level,
              child: Text(_getTeachingLevelText(level)),
            )).toList(),
            (value) => setState(() => _selectedTeachingLevel = value),
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _officeLocationController,
            label: 'Localisation du bureau',
            helperText: 'Bâtiment, étage, numéro de bureau',
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _officeHoursController,
            label: 'Heures de bureau',
            maxLines: 2,
            helperText: 'Heures où vous êtes disponible pour les étudiants',
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Spécialisations'),
          const SizedBox(height: 16),
          _buildSpecializationsSelector(),
          const SizedBox(height: 24),

          _buildSectionHeader('Matières enseignées'),
          const SizedBox(height: 16),
          _buildTeachingSubjectsSelector(),
        ],
      ),
    );
  }

  Widget _buildDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Certifications'),
          const SizedBox(height: 16),
          _buildListEditor(
            'Certifications',
            _certifications,
            'Ajouter une certification',
            Icons.verified,
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Récompenses et distinctions'),
          const SizedBox(height: 16),
          _buildListEditor(
            'Récompenses',
            _awards,
            'Ajouter une récompense',
            Icons.emoji_events,
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Publications'),
          const SizedBox(height: 16),
          _buildListEditor(
            'Publications',
            _publications,
            'Ajouter une publication',
            Icons.article,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int? maxLines,
    String? helperText,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        border: const OutlineInputBorder(),
      ),
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines ?? 1,
    );
  }

  Widget _buildDropdownField<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) {
    return DropdownButtonFormField<T>(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      value: value,
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildDateField(String label, DateTime? value, ValueChanged<DateTime?> onChanged) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(1950),
          lastDate: DateTime.now(),
        );
        if (date != null) {
          onChanged(date);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: Text(
          value != null ? '${value.day}/${value.month}/${value.year}' : '',
        ),
      ),
    );
  }

  Widget _buildSpecializationsSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TeacherSpecialization.values.map((spec) {
            final isSelected = _selectedSpecializations.contains(spec);
            return FilterChip(
              label: Text(_getSpecializationText(spec)),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedSpecializations.add(spec);
                  } else {
                    _selectedSpecializations.remove(spec);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTeachingSubjectsSelector() {
    return Column(
      children: [
        ..._teachingSubjects.map((subject) => _buildEditableListItem(
              subject,
              () {
                setState(() {
                  _teachingSubjects.remove(subject);
                });
              },
            )),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _addTeachingSubject,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une matière'),
        ),
      ],
    );
  }

  Widget _buildListEditor(String title, List<String> items, String addText, IconData icon) {
    return Column(
      children: [
        ...items.map((item) => _buildEditableListItem(
              item,
              () {
                setState(() {
                  items.remove(item);
                });
              },
            )),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => _addListItem(items, addText),
          icon: Icon(icon),
          label: Text(addText),
        ),
      ],
    );
  }

  Widget _buildEditableListItem(String text, VoidCallback onDelete) {
    return Card(
      child: ListTile(
        title: Text(text),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          onPressed: onDelete,
        ),
      ),
    );
  }

  void _addTeachingSubject() {
    _showTextInputDialog(
      'Ajouter une matière',
      'Nom de la matière',
      (value) {
        if (value.isNotEmpty && !_teachingSubjects.contains(value)) {
          setState(() {
            _teachingSubjects.add(value);
          });
        }
      },
    );
  }

  void _addListItem(List<String> list, String title) {
    _showTextInputDialog(
      title,
      'Saisir le texte',
      (value) {
        if (value.isNotEmpty && !list.contains(value)) {
          setState(() {
            list.add(value);
          });
        }
      },
    );
  }

  void _showTextInputDialog(String title, String hint, ValueChanged<String> onSubmit) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: hint),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              onSubmit(controller.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  String _getTitleText(TeacherTitle title) {
    switch (title) {
      case TeacherTitle.mr:
        return 'M.';
      case TeacherTitle.mrs:
        return 'Mme';
      case TeacherTitle.ms:
        return 'Mlle';
      case TeacherTitle.dr:
        return 'Dr';
      case TeacherTitle.prof:
        return 'Prof.';
      case TeacherTitle.assistant:
        return 'Prof. Assistant';
      case TeacherTitle.associate:
        return 'Prof. Associé';
      case TeacherTitle.lecturer:
        return 'Maître de Conférences';
      case TeacherTitle.instructor:
        return 'Instructeur';
    }
  }

  String _getEmploymentStatusText(EmploymentStatus status) {
    switch (status) {
      case EmploymentStatus.fullTime:
        return 'Temps plein';
      case EmploymentStatus.partTime:
        return 'Temps partiel';
      case EmploymentStatus.contract:
        return 'Contractuel';
      case EmploymentStatus.visiting:
        return 'Professeur invité';
      case EmploymentStatus.emeritus:
        return 'Professeur émérite';
      case EmploymentStatus.sabbatical:
        return 'Sabbatique';
      case EmploymentStatus.retired:
        return 'Retraité';
    }
  }

  String _getTeachingLevelText(TeacherLevel level) {
    switch (level) {
      case TeacherLevel.primary:
        return 'Primaire';
      case TeacherLevel.secondary:
        return 'Secondaire';
      case TeacherLevel.highSchool:
        return 'Lycée';
      case TeacherLevel.undergraduate:
        return 'Licence';
      case TeacherLevel.graduate:
        return 'Master';
      case TeacherLevel.postgraduate:
        return 'Doctorat';
      case TeacherLevel.research:
        return 'Recherche';
    }
  }

  String _getSpecializationText(TeacherSpecialization spec) {
    switch (spec) {
      case TeacherSpecialization.mathematics:
        return 'Mathématiques';
      case TeacherSpecialization.physics:
        return 'Physique';
      case TeacherSpecialization.chemistry:
        return 'Chimie';
      case TeacherSpecialization.biology:
        return 'Biologie';
      case TeacherSpecialization.computerScience:
        return 'Informatique';
      case TeacherSpecialization.engineering:
        return 'Ingénierie';
      case TeacherSpecialization.literature:
        return 'Littérature';
      case TeacherSpecialization.history:
        return 'Histoire';
      case TeacherSpecialization.geography:
        return 'Géographie';
      case TeacherSpecialization.economics:
        return 'Économie';
      case TeacherSpecialization.business:
        return 'Commerce';
      case TeacherSpecialization.psychology:
        return 'Psychologie';
      case TeacherSpecialization.sociology:
        return 'Sociologie';
      case TeacherSpecialization.philosophy:
        return 'Philosophie';
      case TeacherSpecialization.arts:
        return 'Arts';
      case TeacherSpecialization.music:
        return 'Musique';
      case TeacherSpecialization.physicalEducation:
        return 'Éducation physique';
      case TeacherSpecialization.languages:
        return 'Langues';
      case TeacherSpecialization.other:
        return 'Autre';
    }
  }
}