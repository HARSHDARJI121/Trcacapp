import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  
  // Common Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  
  // Department Logic
  String? _selectedDepartment;
  final List<String> _departments = [
    'Computer Science',
    'Information Technology',
    'Electronics & Telecommunication',
    'Mechanical Engineering',
    'Civil Engineering',
    'Electrical Engineering',
    'Artificial Intelligence & Data Science'
  ];

  // Student Specific
  final _rollNoController = TextEditingController();
  int _selectedSemester = 1;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _rollNoController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final isTeacher = _tabController.index == 0;
    final role = isTeacher ? 'teacher' : 'student';

    final data = {
      'name': _nameController.text,
      'email': _emailController.text,
      'password': _passwordController.text,
      'role': role,
      'phone_number': _phoneController.text,
      'department': _selectedDepartment, // Use selected dropdown value
      if (!isTeacher) 'roll_no': _rollNoController.text,
      if (!isTeacher) 'current_semester': _selectedSemester,
    };

    try {
      await Provider.of<AuthProvider>(context, listen: false).signup(data);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful! Please wait for admin approval.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop(); // Go back to Login
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: theme.colorScheme.background,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.primaryColor),
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          color: theme.primaryColor,
          fontWeight: FontWeight.bold
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: theme.secondaryHeaderColor,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'TEACHER', icon: Icon(Icons.person)),
            Tab(text: 'STUDENT', icon: Icon(Icons.school)),
          ],
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: Colors.grey.withOpacity(0.2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Join Us',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Fill in your details to get started',
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline, color: theme.primaryColor),
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined, color: theme.primaryColor),
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                      ),
                      validator: (v) => v!.isEmpty || !v.contains('@') ? 'Invalid email' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline, color: theme.primaryColor),
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                      ),
                      obscureText: true,
                      validator: (v) => v!.length < 6 ? 'Min 6 chars' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined, color: theme.primaryColor),
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    // DEPARTMENT DROPDOWN
                    DropdownButtonFormField<String>(
                      value: _selectedDepartment,
                      decoration: InputDecoration(
                        labelText: 'Department',
                        prefixIcon: Icon(Icons.business_outlined, color: theme.primaryColor),
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                      ),
                      items: _departments.map((dept) => DropdownMenuItem(
                        value: dept,
                        child: Text(dept, overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (v) => setState(() => _selectedDepartment = v),
                      validator: (v) => v == null ? 'Please select a department' : null,
                      isExpanded: true, // Prevents overflow for long names
                    ),
                    
                    // Student Specific Fields
                    AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, _) {
                         return Visibility(
                           visible: _tabController.index == 1,
                           child: Column(
                             children: [
                               const SizedBox(height: 16),
                               TextFormField(
                                 controller: _rollNoController,
                                 decoration: InputDecoration(
                                   labelText: 'Roll Number',
                                   prefixIcon: Icon(Icons.numbers_outlined, color: theme.primaryColor),
                                   filled: true,
                                   fillColor: theme.colorScheme.surface,
                                 ),
                                 validator: (v) => _tabController.index == 1 && v!.isEmpty ? 'Required' : null,
                               ),
                               const SizedBox(height: 16),
                               DropdownButtonFormField<int>(
                                 value: _selectedSemester,
                                 decoration: InputDecoration(
                                   labelText: 'Semester',
                                   prefixIcon: Icon(Icons.calendar_today_outlined, color: theme.primaryColor),
                                   filled: true,
                                   fillColor: theme.colorScheme.surface,
                                 ),
                                 items: List.generate(6, (index) => index + 1)
                                     .map((e) => DropdownMenuItem(value: e, child: Text('Semester $e')))
                                     .toList(),
                                 onChanged: (v) => setState(() => _selectedSemester = v!),
                               ),
                             ],
                           ),
                         );
                      },
                    ),
                    
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _signup,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading 
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                        : const Text('REGISTER', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('Already have an account? Login', style: TextStyle(color: theme.primaryColor)),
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
}
