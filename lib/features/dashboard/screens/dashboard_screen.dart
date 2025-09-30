import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/models/teacher.dart';
import '../../../core/models/course.dart';
import '../../../core/models/finance.dart';
import '../../../core/models/schedule.dart';
import '../../../core/services/enhanced_course_service.dart';
import '../../../core/services/student_service.dart';
import '../../../core/services/finance_service.dart';
import '../../../core/services/document_service.dart';
import '../../../core/services/schedule_service.dart';
import '../../auth/screens/login_screen.dart';
import '../../documents/screens/documents_screen.dart';
import '../../students/screens/students_screen.dart';
import '../../schedule/screens/schedule_screen.dart';
import '../../assignments/screens/assignments_screen.dart';
import '../../grades/screens/grades_screen.dart';
import '../../messages/screens/messages_screen.dart';
import '../../finance/screens/finance_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../settings/services/theme_service.dart';
import '../../profile/widgets/profile_dashboard_view.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  Teacher? _currentTeacher;
  bool _isLoading = true;
  int _selectedIndex = 0;
  late TabController _tabController;

  // Course management state
  List<Course> _courses = [];
  bool _coursesLoading = false;
  String _courseSearchQuery = '';
  CourseStatus? _selectedStatus;
  CourseCategory? _selectedCategory;

  // Finance state
  Balance? _balance;
  bool _financeLoading = false;

  // Dashboard stats
  int _activeCourses = 0;
  int _totalDocuments = 0;
  int _totalStudents = 0;
  int _totalTransactions = 0;
  bool _statsLoading = false;

  // Schedule state
  List<Schedule> _upcomingSchedules = [];
  bool _schedulesLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadTeacherData();
    _initializeStudentData();
    _loadFinanceData();
    // Initialize sync system and defer course loading to avoid ScaffoldMessenger.of() issue
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeCourseSync();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTeacherData() async {
    try {
      final teacher = await AuthService.instance.getCurrentTeacher();
      setState(() {
        _currentTeacher = teacher;
        _isLoading = false;
      });

      // Load dashboard stats after teacher is loaded
      if (_currentTeacher != null) {
        await _loadDashboardStats();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      debugPrint('Error loading teacher data: $e');
    }
  }

  Future<void> _initializeStudentData() async {
    try {
      await StudentService.instance.createSampleData();
    } catch (e) {
      debugPrint('Error initializing student data: $e');
    }
  }

  Future<void> _initializeCourseSync() async {
    try {
      // Wait a bit to ensure teacher data is loaded
      await Future.delayed(const Duration(milliseconds: 100));

      // First create sample data with basic method
      if (_currentTeacher != null) {
        // TODO: Implement createSampleData in EnhancedCourseService
        // await EnhancedCourseService.instance.createSampleData(_currentTeacher!.id);
      }

      // Then initialize sync system
      await EnhancedCourseService.instance.initialize();

      _loadCourses();
    } catch (e) {
      debugPrint('Error initializing course sync: $e');
      // Still try to load courses even if sync init fails
      _loadCourses();
    }
  }

  Future<void> _loadFinanceData() async {
    if (_currentTeacher == null) return;

    setState(() => _financeLoading = true);

    try {
      final balance = await FinanceService.instance.getBalance(_currentTeacher!.id);
      setState(() {
        _balance = balance;
        _financeLoading = false;
      });
    } catch (e) {
      setState(() => _financeLoading = false);
      debugPrint('Error loading finance data: $e');
    }
  }

  Future<void> _toggleBalanceVisibility() async {
    if (_currentTeacher == null) return;

    try {
      await FinanceService.instance.toggleBalanceVisibility(_currentTeacher!.id);
      await _loadFinanceData();
    } catch (e) {
      debugPrint('Error toggling balance visibility: $e');
    }
  }

  Future<void> _loadDashboardStats() async {
    if (_currentTeacher == null) {
      debugPrint('⚠️ Dashboard: Cannot load stats - teacher not loaded yet');
      return;
    }

    debugPrint('📊 Dashboard: Loading stats for teacher ${_currentTeacher!.id}');
    setState(() => _statsLoading = true);

    try {
      // Load courses
      final courses = await EnhancedCourseService.instance
          .getCoursesByTeacher(_currentTeacher!.id);
      final activeCourses = courses.where((c) => c.status == CourseStatus.active).length;
      debugPrint('📚 Dashboard: Loaded ${courses.length} courses (${activeCourses} active)');

      // Load documents
      final documents = await DocumentService.instance
          .getDocumentsByTeacher(_currentTeacher!.id);
      debugPrint('📄 Dashboard: Loaded ${documents.length} documents');

      // Load students
      final students = await StudentService.instance
          .getStudentsByTeacher(_currentTeacher!.id);
      debugPrint('👥 Dashboard: Loaded ${students.length} students');

      // Load transactions
      final transactions = await FinanceService.instance
          .getTransactions(_currentTeacher!.id);
      debugPrint('💰 Dashboard: Loaded ${transactions.length} transactions');

      // Load upcoming schedules
      final upcomingSchedules = await ScheduleService.instance
          .getUpcomingSchedules(_currentTeacher!.id, limit: 5);
      debugPrint('📅 Dashboard: Loaded ${upcomingSchedules.length} upcoming schedules');

      setState(() {
        _activeCourses = activeCourses;
        _totalDocuments = documents.length;
        _totalStudents = students.length;
        _totalTransactions = transactions.length;
        _upcomingSchedules = upcomingSchedules;
        _statsLoading = false;
      });

      debugPrint('✅ Dashboard: Stats loaded successfully');
    } catch (e) {
      setState(() => _statsLoading = false);
      debugPrint('❌ Dashboard: Error loading stats: $e');
    }
  }

  void _showCourseFiltersDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtres de Cours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<CourseStatus>(
              decoration: const InputDecoration(labelText: 'Statut'),
              value: _selectedStatus,
              items: CourseStatus.values.map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Text(status.name),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<CourseCategory>(
              decoration: const InputDecoration(labelText: 'Catégorie'),
              value: _selectedCategory,
              items: CourseCategory.values.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category.name),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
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
              _loadCourses();
            },
            child: const Text('Appliquer'),
          ),
        ],
      ),
    );
  }

  void _clearCourseFilters() {
    setState(() {
      _selectedStatus = null;
      _selectedCategory = null;
      _courseSearchQuery = '';
    });
    _loadCourses();
  }

  Future<Map<String, dynamic>> _getCourseStats() async {
    final activeCourses = _courses.where((c) => c.status == CourseStatus.active).length;
    final totalStudents = _courses.fold<int>(0, (sum, course) => sum + course.maxStudents);

    return {
      'totalCourses': _courses.length,
      'activeCourses': activeCourses,
      'totalStudents': totalStudents,
    };
  }

  Widget _buildCourseStatCard(String title, String value, IconData icon, Color color) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.more_vert,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showProfile() {
    setState(() => _selectedIndex = 10);
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await AuthService.instance.logout();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Chargement du tableau de bord...',
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    if (_currentTeacher == null) {
      return const Scaffold(
        body: Center(
          child: Text('Erreur lors du chargement des données enseignant'),
        ),
      );
    }

    return Scaffold(
      body: isLargeScreen ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Left sidebar
        Container(
          width: 280,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              right: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
            ),
          ),
          child: _buildSidebar(),
        ),
        // Main content
        Expanded(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(child: _buildMainContent()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EduSync Enseignant'),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        actions: [
          Consumer<ThemeService>(
            builder: (context, themeService, child) {
              return IconButton(
                icon: Icon(
                  themeService.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                tooltip: themeService.isDarkMode
                    ? 'Passer en Mode Clair'
                    : 'Passer en Mode Sombre',
                onPressed: () {
                  themeService.toggleTheme();
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              } else if (value == 'profile') {
                _showProfile();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline),
                    SizedBox(width: 8),
                    Text('Profil'),
                  ],
                ),
              ),
              // const PopupMenuItem(
              //   value: 'settings',
              //   child: Row(
              //     children: [
              //       Icon(Icons.settings_outlined),
              //       SizedBox(width: 8),
              //       Text('Settings'),
              //     ],
              //   ),
              // ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Déconnexion', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Tableau de Bord'),
            Tab(icon: Icon(Icons.book_outlined), text: 'Cours'),
            Tab(icon: Icon(Icons.description_outlined), text: 'Documents'),
            Tab(icon: Icon(Icons.people_outlined), text: 'Étudiants'),
            Tab(icon: Icon(Icons.analytics_outlined), text: 'Analytiques'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboardTab(),
          _buildCoursesTab(),
          _buildDocumentsTab(),
          _buildStudentsTab(),
          _buildAnalyticsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showQuickActions(),
        icon: const Icon(Icons.add),
        label: const Text('Ajout Rapide'),
      ),
    );
  }

  Widget _buildSidebar() {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Profile section
        Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor:
                    theme.colorScheme.primary.withValues(alpha: 0.1),
                child: Text(
                  _currentTeacher!.fullName
                      .split(' ')
                      .map((n) => n[0])
                      .take(2)
                      .join(),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _currentTeacher!.fullName,
                style: theme.textTheme.titleLarge?.copyWith(),
              ),
              if (_currentTeacher!.university.isNotEmpty)
                Text(
                  _currentTeacher!.university,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Teacher',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Navigation menu
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              _buildNavItem(Icons.dashboard_outlined, 'Tableau de Bord', 0, 'Vue d\'ensemble des activités et statistiques'),
              _buildNavItem(Icons.book_outlined, 'Mes Cours', 1, 'Gestion et suivi de vos cours'),
              _buildNavItem(Icons.description_outlined, 'Documents', 2, 'Gestion des fichiers et ressources pédagogiques'),
              _buildNavItem(Icons.people_outlined, 'Étudiants', 3, 'Gestion des profils et informations étudiants'),
              _buildNavItem(Icons.analytics_outlined, 'Analytiques', 4, 'Statistiques et rapports de performance'),
              const SizedBox(height: 16),
              _buildNavItem(Icons.calendar_today_outlined, 'Planning', 5, 'Planification des cours et événements'),
              _buildNavItem(Icons.assignment_outlined, 'Devoirs', 6, 'Création et suivi des devoirs et projets'),
              _buildNavItem(Icons.grade_outlined, 'Notes', 7, 'Saisie et gestion des notes et évaluations'),
              _buildNavItem(Icons.forum_outlined, 'Messages', 8, 'Communication avec les étudiants et collègues'),
              _buildNavItem(Icons.account_balance_wallet_outlined, 'Finance', 9, 'Gestion financière et paiements'),
              const SizedBox(height: 16),
              _buildNavItem(Icons.person_outlined, 'Mon Profil', 10, 'Gérer votre profil et informations personnelles'),
              const SizedBox(height: 16),
              // _buildNavItem(Icons.settings_outlined, 'Settings', 9),
              // _buildNavItem(Icons.help_outline, 'Help & Support', 10),
            ],
          ),
        ),

        // Logout button
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('Déconnexion', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              minimumSize: const Size(double.infinity, 44),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(IconData icon, String title, int index, [String? tooltip]) {
    final theme = Theme.of(context);
    final isSelected = _selectedIndex == index;

    Widget listTile = ListTile(
      leading: Icon(
        icon,
        color: isSelected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface,
        ),
      ),
      selected: isSelected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: () => setState(() => _selectedIndex = index),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: tooltip != null
          ? Tooltip(
              message: tooltip,
              child: listTile,
            )
          : listTile,
    );
  }

  Widget _buildTopBar() {
    final theme = Theme.of(context);

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _getPageTitle(),
              style: theme.textTheme.headlineSmall?.copyWith(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          Consumer<ThemeService>(
            builder: (context, themeService, child) {
              return IconButton(
                icon: Icon(
                  themeService.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                tooltip: themeService.isDarkMode
                    ? 'Passer en Mode Clair'
                    : 'Passer en Mode Sombre',
                onPressed: () {
                  themeService.toggleTheme();
                },
              );
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            child: CircleAvatar(
              radius: 16,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Text(
                _currentTeacher!.fullName
                    .split(' ')
                    .map((n) => n[0])
                    .take(2)
                    .join(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              } else if (value == 'profile') {
                _showProfile();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline),
                    SizedBox(width: 8),
                    Text('Profil'),
                  ],
                ),
              ),
              // const PopupMenuItem(
              //   value: 'settings',
              //   child: Row(
              //     children: [
              //       Icon(Icons.settings_outlined),
              //       SizedBox(width: 8),
              //       Text('Settings'),
              //     ],
              //   ),
              // ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Déconnexion', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Tableau de Bord';
      case 1:
        return 'Mes Cours';
      case 2:
        return 'Gestion des Documents';
      case 3:
        return 'Étudiants';
      case 4:
        return 'Analytiques';
      case 5:
        return 'Planning';
      case 6:
        return 'Devoirs';
      case 7:
        return 'Notes';
      case 8:
        return 'Messages';
      case 9:
        return 'Gestion Financière';
      case 10:
        return 'Mon Profil';
      case 11:
        return 'Paramètres';
      case 12:
        return 'Aide & Support';
      default:
        return 'Tableau de Bord';
    }
  }

  Widget _buildMainContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardTab();
      case 1:
        return _buildCoursesTab();
      case 2:
        return _buildDocumentsTab();
      case 3:
        return _buildStudentsTab();
      case 4:
        return _buildAnalyticsTab();
      case 5:
        return _buildScheduleTab();
      case 6:
        return _buildAssignmentsTab();
      case 7:
        return _buildGradesTab();
      case 8:
        return _buildMessagesTab();
      case 9:
        return _buildFinanceTab();
      case 10:
        return _buildProfileTab();
      case 11:
        return _buildSettingsTab();
      default:
        return _buildDashboardTab();
    }
  }

  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome section
          _buildWelcomeCard(),
          const SizedBox(height: 24),

          // Balance card (hidden by default)
          if (_balance != null) ...[
            _buildBalanceCard(),
            const SizedBox(height: 24),
          ],

          // Stats overview
          _buildStatsGrid(),
          const SizedBox(height: 24),

          // Recent activity and upcoming
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildRecentActivity()),
              const SizedBox(width: 24),
              Expanded(child: _buildUpcomingEvents()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    if (_balance == null || !_balance!.isVisible) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Colors.green.shade600,
              Colors.green.shade700,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solde Actuel',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  Text(
                    _balance!.formattedAmount,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.visibility_off,
                color: Colors.white.withValues(alpha: 0.8),
                size: 20,
              ),
              onPressed: _toggleBalanceVisibility,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting,',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                Text(
                  _currentTeacher!.fullName,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ready to inspire minds today?',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.school,
              size: 48,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    if (_statsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          icon: Icons.book,
          title: 'Cours Actifs',
          value: _activeCourses.toString(),
          subtitle: _courses.length > _activeCourses
              ? '${_courses.length - _activeCourses} inactifs'
              : 'Tous les cours actifs',
          color: Colors.blue,
          trend: _activeCourses > 0 ? TrendType.up : TrendType.neutral,
        ),
        _buildStatCard(
          icon: Icons.description,
          title: 'Documents',
          value: _totalDocuments.toString(),
          subtitle: _totalDocuments > 0
              ? 'Ressources partagées'
              : 'Aucun document',
          color: Colors.green,
          trend: _totalDocuments > 0 ? TrendType.neutral : TrendType.neutral,
        ),
        _buildStatCard(
          icon: Icons.people,
          title: 'Étudiants',
          value: _totalStudents.toString(),
          subtitle: _totalStudents > 0
              ? 'Dans tous les cours'
              : 'Aucun étudiant',
          color: Colors.orange,
          trend: _totalStudents > 0 ? TrendType.up : TrendType.neutral,
        ),
        _buildStatCard(
          icon: Icons.account_balance_wallet,
          title: 'Transactions',
          value: _totalTransactions.toString(),
          subtitle: _totalTransactions > 0
              ? 'Enregistrements financiers'
              : 'Aucune transaction',
          color: Colors.purple,
          trend: _totalTransactions > 0 ? TrendType.up : TrendType.neutral,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required TrendType trend,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Icon(
                  trend == TrendType.up
                      ? Icons.trending_up
                      : trend == TrendType.down
                          ? Icons.trending_down
                          : Icons.trending_flat,
                  color: trend == TrendType.up
                      ? Colors.green
                      : trend == TrendType.down
                          ? Colors.red
                          : Colors.grey,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
              ),
            ),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildRecentActivity() {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activité Récente',
              style: theme.textTheme.titleLarge?.copyWith(),
            ),
            const SizedBox(height: 16),
            if (_totalDocuments > 0 || _totalStudents > 0 || _activeCourses > 0) ...[
              if (_totalDocuments > 0)
                _buildActivityItem(
                  icon: Icons.description,
                  title: 'Documents disponibles',
                  subtitle: '$_totalDocuments documents dans votre bibliothèque',
                  time: 'Actif',
                  color: Colors.green,
                ),
              if (_totalStudents > 0)
                _buildActivityItem(
                  icon: Icons.people,
                  title: 'Étudiants inscrits',
                  subtitle: '$_totalStudents étudiants dans vos cours',
                  time: 'Actif',
                  color: Colors.orange,
                ),
              if (_activeCourses > 0)
                _buildActivityItem(
                  icon: Icons.book,
                  title: 'Cours actifs',
                  subtitle: '$_activeCourses cours en cours',
                  time: 'Ce semestre',
                  color: Colors.blue,
                ),
            ] else ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Aucune activité récente',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Commencez par créer un cours',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required String time,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingEvents() {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Événements à Venir',
                    style: theme.textTheme.titleLarge?.copyWith(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today, size: 20),
                  onPressed: () => setState(() => _selectedIndex = 5),
                  tooltip: 'Voir le planning',
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_upcomingSchedules.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Aucun événement à venir',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Consultez le planning pour ajouter des événements',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => setState(() => _selectedIndex = 5),
                        icon: const Icon(Icons.add),
                        label: const Text('Aller au Planning'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: [
                  ..._upcomingSchedules.map((schedule) => _buildEventItem(
                        date: _formatDate(schedule.startTime),
                        time: _formatTimeRange(schedule.startTime, schedule.endTime),
                        title: schedule.title,
                        location: schedule.location ?? 'Aucun lieu',
                        color: schedule.color != null
                            ? Color(int.parse(schedule.color!.replaceFirst('#', '0xFF')))
                            : theme.colorScheme.primary,
                      )),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() => _selectedIndex = 5),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Voir le calendrier complet'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventItem({
    required String date,
    required String time,
    required String title,
    required String location,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(),
                ),
                Text(
                  '$date • $time • $location',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final scheduleDate = DateTime(date.year, date.month, date.day);

    if (scheduleDate == today) {
      return 'Aujourd\'hui';
    } else if (scheduleDate == tomorrow) {
      return 'Demain';
    } else {
      final months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun', 'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
      return '${months[date.month - 1]} ${date.day}';
    }
  }

  String _formatTimeRange(DateTime start, DateTime end) {
    return '${_formatTime(start)} - ${_formatTime(end)}';
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // Course Management Tab
  Widget _buildCoursesTab() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Cours'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCourses,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showCourseFiltersDialog(),
            tooltip: 'Filters',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'create':
                  _showCreateCourseDialog();
                  break;
                case 'clear_filters':
                  _clearCourseFilters();
                  break;
                case 'export':
                  // TODO: Implement export functionality
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'create',
                child: ListTile(
                  leading: Icon(Icons.add_circle, color: Colors.green),
                  title: Text('Nouveau Cours'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'clear_filters',
                child: ListTile(
                  leading: Icon(Icons.clear),
                  title: Text('Effacer Filtres'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Exporter Cours'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats overview
          FutureBuilder<Map<String, dynamic>>(
            future: _getCourseStats(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final stats = snapshot.data!;
                return Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildCourseStatCard(
                          'Total Courses',
                          '${stats['totalCourses']}',
                          Icons.school_outlined,
                          Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildCourseStatCard(
                          'Active Courses',
                          '${stats['activeCourses']}',
                          Icons.check_circle_outline,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildCourseStatCard(
                          'Total Students',
                          '${stats['totalStudents']}',
                          Icons.people_outline,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search courses by name, code, or department...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _courseSearchQuery = value;
                });
                _loadCourses();
              },
            ),
          ),

          // Main content
          Expanded(child: _buildCoursesList()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateCourseDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau Cours'),
      ),
    );
  }



  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        backgroundColor: theme.colorScheme.surface,
        selectedColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        checkmarkColor: theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildCoursesList() {
    if (_coursesLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_courses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No courses found',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first course to get started',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showCreateCourseDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Créer Cours'),
            ),
          ],
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;
    final crossAxisCount = isLargeScreen ? 3 : (size.width > 600 ? 2 : 1);

    return RefreshIndicator(
      onRefresh: _loadCourses,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: isLargeScreen ? 1.4 : 1.2,
          ),
          itemCount: _courses.length,
          itemBuilder: (context, index) {
            final course = _courses[index];
            return _buildCourseCard(course);
          },
        ),
      ),
    );
  }

  Widget _buildCourseCard(Course course) {
    final theme = Theme.of(context);

    Color statusColor;
    switch (course.status) {
      case CourseStatus.active:
        statusColor = Colors.green;
        break;
      case CourseStatus.draft:
        statusColor = Colors.orange;
        break;
      case CourseStatus.completed:
        statusColor = Colors.blue;
        break;
      case CourseStatus.cancelled:
        statusColor = Colors.red;
        break;
      case CourseStatus.archived:
        statusColor = Colors.grey;
        break;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showCourseDetails(course),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with course code and status
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      course.courseCode,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    course.statusDisplayName,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Course name
              Text(
                course.courseName,
                style: theme.textTheme.titleMedium?.copyWith(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // Department and semester
              Text(
                '${course.department} • ${course.semester} ${course.academicYear}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),

              // Enrollment progress
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Enrollment',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${course.enrolledStudents}/${course.maxStudents}',
                        style: theme.textTheme.bodySmall?.copyWith(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: course.enrollmentPercentage / 100,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      course.isFullyEnrolled
                          ? Colors.red
                          : theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showEditCourseDialog(course),
                      child: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _showCourseMenu(course),
                    icon: const Icon(Icons.more_vert),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentsTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return DocumentsScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildStudentsTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return StudentsScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildAnalyticsTab() {
    return const Center(child: Text('Tableau de Bord Analytique\nBientôt Disponible!'));
  }

  Widget _buildScheduleTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ScheduleScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildAssignmentsTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return AssignmentsScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildGradesTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return GradesScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildMessagesTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return MessagesScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildFinanceTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return FinanceScreen(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildProfileTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    debugPrint('Building profile tab with teacher ID: ${_currentTeacher!.id}');
    return ProfileDashboardView(
      teacherId: _currentTeacher!.id,
    );
  }

  Widget _buildSettingsTab() {
    if (_currentTeacher == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SettingsScreen(
      userId: _currentTeacher!.id,
    );
  }

  // Dialog methods
  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Créer Nouveau Cours'),
              onTap: () {
                Navigator.pop(context);
                _showCreateCourseDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text('Télécharger Programme'),
              onTap: () {
                Navigator.pop(context);
                _showUploadSyllabusDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('Créer Devoir'),
              onTap: () {
                Navigator.pop(context);
                _showCreateAssignmentDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateCourseDialog() {
    showDialog(
      context: context,
      builder: (context) => _CourseDialog(
        onSave: (course) async {
          try {
            await EnhancedCourseService.instance.createCourse(course);
            if (mounted) {
              _loadCourses();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        'Course "${course.courseName}" created successfully')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la création du cours: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
        teacherId: _currentTeacher?.id ?? 'default_teacher',
      ),
    );
  }

  void _showUploadSyllabusDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Upload Syllabus feature coming soon!')),
    );
  }

  void _showCreateAssignmentDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Create Assignment feature coming soon!')),
    );
  }

  void _showScheduleClassDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule Class feature coming soon!')),
    );
  }

  void _showSendMessageDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Send Message feature coming soon!')),
    );
  }

  // Course Management Methods
  Future<void> _loadCourses() async {
    if (!mounted) return;

    setState(() => _coursesLoading = true);

    try {
      final teacherId = _currentTeacher?.id ?? 'default_teacher';
      List<Course> courses;

      // For now, always get all courses - search/filter functionality can be added later
      courses = await EnhancedCourseService.instance.getCoursesByTeacher(teacherId);

      // Apply client-side filtering for now
      if (_courseSearchQuery.isNotEmpty) {
        courses = courses.where((course) {
          return course.courseName.toLowerCase().contains(_courseSearchQuery.toLowerCase()) ||
                 course.courseCode.toLowerCase().contains(_courseSearchQuery.toLowerCase()) ||
                 (course.description?.toLowerCase().contains(_courseSearchQuery.toLowerCase()) ?? false);
        }).toList();
      }

      if (_selectedStatus != null) {
        courses = courses.where((course) => course.status == _selectedStatus).toList();
      }

      if (_selectedCategory != null) {
        courses = courses.where((course) => course.category == _selectedCategory).toList();
      }

      if (mounted) {
        setState(() {
          _courses = courses;
          _coursesLoading = false;
        });

        // Reload dashboard stats to update course count
        await _loadDashboardStats();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _coursesLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading courses: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


  void _showEditCourseDialog(Course course) {
    showDialog(
      context: context,
      builder: (context) => _CourseDialog(
        course: course,
        onSave: (updatedCourse) async {
          try {
            await EnhancedCourseService.instance.updateCourse(updatedCourse);
            if (mounted) {
              _loadCourses();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        'Course "${updatedCourse.courseName}" updated successfully')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating course: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
        teacherId: _currentTeacher?.id ?? 'default_teacher',
      ),
    );
  }

  void _showCourseDetails(Course course) {
    showDialog(
      context: context,
      builder: (context) => _CourseDetailsDialog(course: course),
    );
  }

  void _showCourseMenu(Course course) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Course'),
              onTap: () {
                Navigator.pop(context);
                _showEditCourseDialog(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Manage Students'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Student management coming soon!')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics),
              title: const Text('View Analytics'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Course analytics coming soon!')),
                );
              },
            ),
            if (course.status != CourseStatus.archived)
              ListTile(
                leading: const Icon(Icons.archive, color: Colors.orange),
                title: const Text('Archive Course'),
                onTap: () {
                  Navigator.pop(context);
                  _archiveCourse(course);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Course'),
              onTap: () {
                Navigator.pop(context);
                _deleteCourse(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _archiveCourse(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Course'),
        content: Text(
            'Are you sure you want to archive "${course.courseName}"? This will change its status to archived.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final archivedCourse = course.copyWith(
                  status: CourseStatus.archived,
                  updatedAt: DateTime.now(),
                );
                await EnhancedCourseService.instance.updateCourse(archivedCourse);
                if (mounted) {
                  _loadCourses();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            '"${course.courseName}" archived successfully')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error archiving course: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _deleteCourse(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text(
            'Are you sure you want to delete "${course.courseName}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await EnhancedCourseService.instance.deleteCourse(course.id);
                if (mounted) {
                  _loadCourses();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            '"${course.courseName}" deleted successfully')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting course: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// Course Dialog for Creating/Editing Courses
class _CourseDialog extends StatefulWidget {
  final Course? course;
  final Function(Course) onSave;
  final String teacherId;

  const _CourseDialog({
    this.course,
    required this.onSave,
    required this.teacherId,
  });

  @override
  State<_CourseDialog> createState() => _CourseDialogState();
}

class _CourseDialogState extends State<_CourseDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form controllers
  late TextEditingController _courseCodeController;
  late TextEditingController _courseNameController;
  late TextEditingController _departmentController;
  late TextEditingController _semesterController;
  late TextEditingController _academicYearController;
  late TextEditingController _creditsController;
  late TextEditingController _descriptionController;
  late TextEditingController _maxStudentsController;
  late TextEditingController _prerequisitesController;

  CourseStatus _selectedStatus = CourseStatus.draft;
  CourseCategory _selectedCategory = CourseCategory.core;
  CourseLevel _selectedLevel = CourseLevel.undergraduate;

  List<CourseMeeting> _meetings = [];

  @override
  void initState() {
    super.initState();
    final course = widget.course;

    _courseCodeController =
        TextEditingController(text: course?.courseCode ?? '');
    _courseNameController =
        TextEditingController(text: course?.courseName ?? '');
    _departmentController =
        TextEditingController(text: course?.department ?? '');
    _semesterController = TextEditingController(text: course?.semester ?? '');
    _academicYearController =
        TextEditingController(text: course?.academicYear ?? '');
    _creditsController =
        TextEditingController(text: course?.credits.toString() ?? '3');
    _descriptionController =
        TextEditingController(text: course?.description ?? '');
    _maxStudentsController =
        TextEditingController(text: course?.maxStudents.toString() ?? '30');
    _prerequisitesController =
        TextEditingController(text: course?.prerequisites.join(', ') ?? '');

    if (course != null) {
      _selectedStatus = course.status;
      _selectedCategory = course.category;
      _selectedLevel = course.level;
      _meetings = List.from(course.meetings);
    }
  }

  @override
  void dispose() {
    _courseCodeController.dispose();
    _courseNameController.dispose();
    _departmentController.dispose();
    _semesterController.dispose();
    _academicYearController.dispose();
    _creditsController.dispose();
    _descriptionController.dispose();
    _maxStudentsController.dispose();
    _prerequisitesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    return Dialog(
      child: Container(
        width: isLargeScreen ? 600 : size.width * 0.9,
        height: size.height * 0.8,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.school_outlined,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.course == null ? 'Create New Course' : 'Edit Course',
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
                      Text(
                        'Basic Information',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _courseCodeController,
                                label: 'Course Code',
                                icon: Icons.code,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Course code is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: _buildTextField(
                                controller: _courseNameController,
                                label: 'Course Name',
                                icon: Icons.school,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Course name is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildTextField(
                          controller: _courseCodeController,
                          label: 'Course Code',
                          icon: Icons.code,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Course code is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _courseNameController,
                          label: 'Course Name',
                          icon: Icons.school,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Course name is required';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _departmentController,
                        label: 'Department',
                        icon: Icons.business,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Department is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _semesterController,
                                label: 'Semester',
                                icon: Icons.calendar_today,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Semester is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                controller: _academicYearController,
                                label: 'Academic Year',
                                icon: Icons.date_range,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Academic year is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildTextField(
                          controller: _semesterController,
                          label: 'Semester',
                          icon: Icons.calendar_today,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Semester is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _academicYearController,
                          label: 'Academic Year',
                          icon: Icons.date_range,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Academic year is required';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 24),

                      // Course Details
                      Text(
                        'Course Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _creditsController,
                                label: 'Credits',
                                icon: Icons.star,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Credits is required';
                                  }
                                  final credits = int.tryParse(value);
                                  if (credits == null || credits <= 0) {
                                    return 'Enter valid credits';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                controller: _maxStudentsController,
                                label: 'Max Students',
                                icon: Icons.people,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Max students is required';
                                  }
                                  final maxStudents = int.tryParse(value);
                                  if (maxStudents == null || maxStudents <= 0) {
                                    return 'Enter valid number';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildTextField(
                          controller: _creditsController,
                          label: 'Credits',
                          icon: Icons.star,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Credits is required';
                            }
                            final credits = int.tryParse(value);
                            if (credits == null || credits <= 0) {
                              return 'Enter valid credits';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          controller: _maxStudentsController,
                          label: 'Max Students',
                          icon: Icons.people,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Max students is required';
                            }
                            final maxStudents = int.tryParse(value);
                            if (maxStudents == null || maxStudents <= 0) {
                              return 'Enter valid number';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Dropdowns
                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(child: _buildStatusDropdown()),
                            const SizedBox(width: 16),
                            Expanded(child: _buildCategoryDropdown()),
                            const SizedBox(width: 16),
                            Expanded(child: _buildLevelDropdown()),
                          ],
                        )
                      else ...[
                        _buildStatusDropdown(),
                        const SizedBox(height: 16),
                        _buildCategoryDropdown(),
                        const SizedBox(height: 16),
                        _buildLevelDropdown(),
                      ],
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        icon: Icons.description,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _prerequisitesController,
                        label: 'Prerequisites (comma-separated)',
                        icon: Icons.list,
                        maxLines: 2,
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
                    onPressed:
                        _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveCourse,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.course == null
                            ? 'Create Course'
                            : 'Update Course'),
                  ),
                ),
              ],
            ),
          ],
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

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<CourseStatus>(
      decoration: const InputDecoration(
        labelText: 'Status',
        prefixIcon: Icon(Icons.flag),
        border: OutlineInputBorder(),
      ),
      value: _selectedStatus,
      items: CourseStatus.values.map((status) {
        return DropdownMenuItem(
          value: status,
          child: Text(status.name.substring(0, 1).toUpperCase() +
              status.name.substring(1)),
        );
      }).toList(),
      onChanged: _isLoading
          ? null
          : (value) {
              setState(() {
                _selectedStatus = value!;
              });
            },
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<CourseCategory>(
      decoration: const InputDecoration(
        labelText: 'Category',
        prefixIcon: Icon(Icons.category),
        border: OutlineInputBorder(),
      ),
      value: _selectedCategory,
      items: CourseCategory.values.map((category) {
        return DropdownMenuItem(
          value: category,
          child: Text(category.name.substring(0, 1).toUpperCase() +
              category.name.substring(1)),
        );
      }).toList(),
      onChanged: _isLoading
          ? null
          : (value) {
              setState(() {
                _selectedCategory = value!;
              });
            },
    );
  }

  Widget _buildLevelDropdown() {
    return DropdownButtonFormField<CourseLevel>(
      decoration: const InputDecoration(
        labelText: 'Level',
        prefixIcon: Icon(Icons.school),
        border: OutlineInputBorder(),
      ),
      value: _selectedLevel,
      items: CourseLevel.values.map((level) {
        return DropdownMenuItem(
          value: level,
          child: Text(level.name.substring(0, 1).toUpperCase() +
              level.name.substring(1)),
        );
      }).toList(),
      onChanged: _isLoading
          ? null
          : (value) {
              setState(() {
                _selectedLevel = value!;
              });
            },
    );
  }

  Future<void> _saveCourse() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final prerequisites = _prerequisitesController.text
          .split(',')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();

      final course = Course(
        id: widget.course?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        teacherId: widget.teacherId,
        courseCode: _courseCodeController.text.trim(),
        courseName: _courseNameController.text.trim(),
        department: _departmentController.text.trim(),
        semester: _semesterController.text.trim(),
        academicYear: _academicYearController.text.trim(),
        credits: int.parse(_creditsController.text),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        maxStudents: int.parse(_maxStudentsController.text),
        enrolledStudents: widget.course?.enrolledStudents ?? 0,
        status: _selectedStatus,
        prerequisites: prerequisites,
        meetings: _meetings,
        category: _selectedCategory,
        level: _selectedLevel,
        createdAt: widget.course?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      Navigator.of(context).pop();
      widget.onSave(course);
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving course: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// Course Details Dialog
class _CourseDetailsDialog extends StatelessWidget {
  final Course course;

  const _CourseDetailsDialog({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    return Dialog(
      child: Container(
        width: isLargeScreen ? 500 : size.width * 0.9,
        height: size.height * 0.7,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.school,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.courseName,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        course.courseCode,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailSection(
                      'Basic Information',
                      [
                        _buildDetailRow(
                            'Department', course.department, context),
                        _buildDetailRow('Semester', course.semester, context),
                        _buildDetailRow(
                            'Academic Year', course.academicYear, context),
                        _buildDetailRow(
                            'Credits', course.credits.toString(), context),
                        _buildDetailRow(
                            'Status', course.statusDisplayName, context),
                        _buildDetailRow(
                            'Category', course.categoryDisplayName, context),
                        _buildDetailRow(
                            'Level', course.levelDisplayName, context),
                      ],
                      context,
                    ),
                    const SizedBox(height: 24),
                    _buildDetailSection(
                      'Enrollment',
                      [
                        _buildDetailRow('Current Students',
                            '${course.enrolledStudents}', context),
                        _buildDetailRow('Maximum Students',
                            '${course.maxStudents}', context),
                        _buildDetailRow(
                            'Enrollment Rate',
                            '${course.enrollmentPercentage.toStringAsFixed(1)}%',
                            context),
                        _buildDetailRow(
                            'Available Spots',
                            '${course.maxStudents - course.enrolledStudents}',
                            context),
                      ],
                      context,
                    ),
                    const SizedBox(height: 24),
                    if (course.description != null &&
                        course.description!.isNotEmpty) ...[
                      _buildDetailSection(
                        'Description',
                        [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              course.description!,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                        context,
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (course.prerequisites.isNotEmpty) ...[
                      _buildDetailSection(
                        'Prerequisites',
                        course.prerequisites
                            .map(
                              (prereq) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    prereq,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        context,
                      ),
                      const SizedBox(height: 24),
                    ],
                    _buildDetailSection(
                      'Timestamps',
                      [
                        _buildDetailRow(
                            'Created', _formatDate(course.createdAt), context),
                        _buildDetailRow('Last Updated',
                            _formatDate(course.updatedAt), context),
                      ],
                      context,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(
      String title, List<Widget> children, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

enum TrendType { up, down, neutral }
