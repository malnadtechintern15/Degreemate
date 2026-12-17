import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../courses/presentation/providers/course_provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String? _selectedCourse;
  bool _isLoading = false;

  static const List<String> _defaultCourses = [
    'BCA',
    'B.Com',
    'BBA',
    'BA',
    'B.Sc',
  ];

  List<String> _buildCourseOptions(WidgetRef ref) {
    final courses = ref.watch(coursesProvider).valueOrNull;
    if (courses == null || courses.isEmpty) {
      return _defaultCourses;
    }

    String formatCode(String code) => switch (code.toUpperCase()) {
          'BCOM' => 'B.Com',
          'BSC' => 'B.Sc',
          _ => code,
        };

    final seen = <String>{};
    final options = <String>[];
    for (final c in courses) {
      final label = formatCode(c.courseCode);
      if (seen.add(label.toUpperCase())) {
        options.add(label);
      }
    }
    return options;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final courseName = _selectedCourse;
    if (courseName == null || courseName.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      await ref.read(authControllerProvider.notifier).enterAsStudent(
            studentName: _nameController.text,
            courseName: courseName,
          );
      ref.invalidate(coursesProvider);
      if (!mounted) return;
      context.goNamed(RouteNames.home);
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseOptions = _buildCourseOptions(ref);
    final selectedValue =
        courseOptions.contains(_selectedCourse) ? _selectedCourse : null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.school_rounded, size: 42, color: Colors.white),
                          SizedBox(height: 8),
                          Text(
                            'DegreeMate',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Offline Student Study Materials Hub',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Get Started',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enter your name and select your course from the dropdown to start studying.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Student Name',
                        hintText: 'Enter your full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Please enter your name (min 2 characters)'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: selectedValue,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Course Name',
                        hintText: 'Select your course',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      selectedItemBuilder: (context) => courseOptions
                          .map(
                            (course) => Text(
                              course,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                          .toList(),
                      items: courseOptions
                          .map(
                            (course) => DropdownMenuItem<String>(
                              value: course,
                              child: Text(course),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedCourse = value);
                      },
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Please select your course'
                          : null,
                    ),
                    const SizedBox(height: 22),
                    CustomButton(
                      label: 'Start Studying',
                      icon: Icons.arrow_forward_rounded,
                      isLoading: _isLoading,
                      onPressed: _submit,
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
