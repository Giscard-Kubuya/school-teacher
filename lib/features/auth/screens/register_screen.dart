import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../features/dashboard/screens/dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form controllers
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _universityController = TextEditingController();
  final _departmentController = TextEditingController();
  final _bioController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _addTextFieldListeners();
  }

  void _addTextFieldListeners() {
    _usernameController.addListener(_updateButtonState);
    _fullNameController.addListener(_updateButtonState);
    _emailController.addListener(_updateButtonState);
    _universityController.addListener(_updateButtonState);
    _departmentController.addListener(_updateButtonState);
    _bioController.addListener(_updateButtonState);
    _passwordController.addListener(_updateButtonState);
    _confirmPasswordController.addListener(_updateButtonState);
  }

  void _updateButtonState() {
    setState(() {
      // This will trigger a rebuild and update the button state
    });
    // Debug print to help diagnose the issue
    debugPrint('Button state updated - can proceed: ${_canProceed()}');
  }

  @override
  void dispose() {
    _usernameController.removeListener(_updateButtonState);
    _fullNameController.removeListener(_updateButtonState);
    _emailController.removeListener(_updateButtonState);
    _universityController.removeListener(_updateButtonState);
    _departmentController.removeListener(_updateButtonState);
    _bioController.removeListener(_updateButtonState);
    _passwordController.removeListener(_updateButtonState);
    _confirmPasswordController.removeListener(_updateButtonState);

    _usernameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _universityController.dispose();
    _departmentController.dispose();
    _bioController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await AuthService.instance.register(
        username: _usernameController.text.trim(),
        fullName: _fullNameController.text.trim(),
        university: _universityController.text.trim(),
        password: _passwordController.text,
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        bio: _bioController.text.trim().isEmpty
            ? null
            : _bioController.text.trim(),
        department: _departmentController.text.trim().isEmpty
            ? null
            : _departmentController.text.trim(),
      );

      if (mounted) {
        if (response.isSuccess) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Navigate to dashboard
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const DashboardScreen()),
            (route) => false,
          );
        } else {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _canProceed() {
    final username = _usernameController.text.trim();
    final fullName = _fullNameController.text.trim();
    final university = _universityController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final basicInfoValid = username.isNotEmpty && fullName.isNotEmpty;
    final universityValid = university.isNotEmpty;
    final passwordsValid = password.isNotEmpty &&
                          confirmPassword.isNotEmpty &&
                          password == confirmPassword &&
                          password.length >= 6;

    final canProceed = basicInfoValid && universityValid && passwordsValid;
    debugPrint('Form validation: basicInfo=$basicInfoValid, university=$universityValid, passwords=$passwordsValid, canProceed=$canProceed');
    return canProceed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isLargeScreen ? 32.0 : 16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isLargeScreen ? 480 : double.infinity,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    if (!isLargeScreen) ...[
                      Text(
                        'Join EduSync Teacher',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create your teacher account to get started',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],

                    // Registration Card
                    Card(
                      elevation: isLargeScreen ? 8 : 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(isLargeScreen ? 32.0 : 20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (isLargeScreen) ...[
                              Text(
                                'Create Account',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                                      ),
                              const SizedBox(height: 8),
                              Text(
                                'It\'s quick and easy',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                      ),
                              const SizedBox(height: 24),
                            ],

                            // Name fields row (responsive)
                            if (isLargeScreen)
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      controller: _fullNameController,
                                      label: 'Full Name',
                                      icon: Icons.person_outline,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Required';
                                        }
                                        if (value.trim().length < 2) {
                                          return 'Too short';
                                        }
                                        return null;
                                      },
                                      textCapitalization: TextCapitalization.words,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildTextField(
                                      controller: _usernameController,
                                      label: 'Username',
                                      icon: Icons.alternate_email,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Required';
                                        }
                                        if (value.trim().length < 3) {
                                          return 'Too short';
                                        }
                                        if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                                          return 'Invalid format';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _buildTextField(
                                controller: _fullNameController,
                                label: 'Full Name',
                                icon: Icons.person_outline,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Full name is required';
                                  }
                                  if (value.trim().length < 2) {
                                    return 'Full name must be at least 2 characters';
                                  }
                                  return null;
                                },
                                textCapitalization: TextCapitalization.words,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _usernameController,
                                label: 'Username',
                                icon: Icons.alternate_email,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Username is required';
                                  }
                                  if (value.trim().length < 3) {
                                    return 'Username must be at least 3 characters';
                                  }
                                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                                    return 'Username can only contain letters, numbers, and underscores';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 16),

                            // Email (optional)
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email (Optional)',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value != null && value.trim().isNotEmpty) {
                                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                      .hasMatch(value.trim())) {
                                    return 'Please enter a valid email address';
                                  }
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // University and Department row (responsive)
                            if (isLargeScreen)
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: _buildTextField(
                                      controller: _universityController,
                                      label: 'University',
                                      icon: Icons.school_outlined,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Required';
                                        }
                                        return null;
                                      },
                                      textCapitalization: TextCapitalization.words,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildTextField(
                                      controller: _departmentController,
                                      label: 'Department',
                                      icon: Icons.business_outlined,
                                      textCapitalization: TextCapitalization.words,
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _buildTextField(
                                controller: _universityController,
                                label: 'University',
                                icon: Icons.school_outlined,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'University is required';
                                  }
                                  return null;
                                },
                                textCapitalization: TextCapitalization.words,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _departmentController,
                                label: 'Department (Optional)',
                                icon: Icons.business_outlined,
                                textCapitalization: TextCapitalization.words,
                              ),
                            ],
                            const SizedBox(height: 16),

                            // Bio (collapsed by default)
                            _buildTextField(
                              controller: _bioController,
                              label: 'Bio (Optional)',
                              icon: Icons.description_outlined,
                              maxLines: 2,
                              maxLength: 150,
                              textCapitalization: TextCapitalization.sentences,
                            ),
                            const SizedBox(height: 16),

                            // Password fields
                            _buildPasswordField(
                              controller: _passwordController,
                              label: 'Password',
                              obscure: _obscurePassword,
                              onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Password is required';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            _buildPasswordField(
                              controller: _confirmPasswordController,
                              label: 'Confirm Password',
                              obscure: _obscureConfirmPassword,
                              onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please confirm your password';
                                }
                                if (value != _passwordController.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Register button
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _isLoading || !_canProceed() ? null : _register,
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : const Text('Create Account'),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Login link
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Already have an account? ',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                TextButton(
                                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                                  child: const Text('Login'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
    TextCapitalization? textCapitalization,
    int? maxLines,
    int? maxLength,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        counterText: maxLength != null ? '' : null, // Hide counter for compact design
      ),
      validator: validator,
      enabled: !_isLoading,
      textInputAction: maxLines != null && maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization ?? TextCapitalization.none,
      maxLines: maxLines ?? 1,
      maxLength: maxLength,
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: onToggle,
        ),
      ),
      obscureText: obscure,
      validator: validator,
      enabled: !_isLoading,
      textInputAction: TextInputAction.next,
    );
  }
}