import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../courses/presentation/providers/course_provider.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _rollCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  int _selectedCourseId = 1;
  int _selectedSemesterId = 1;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _rollCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authControllerProvider.notifier).register(
            fullName: _nameCtrl.text,
            email: _emailCtrl.text,
            rollNumber: _rollCtrl.text,
            courseId: _selectedCourseId,
            semesterId: _selectedSemesterId,
            password: _passCtrl.text,
          );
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
    final coursesAsync = ref.watch(coursesProvider);
    final semestersAsync = ref.watch(semestersByCourseProvider(_selectedCourseId));

    return Scaffold(
      appBar: const CustomAppBar(title: 'Create Student Account'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Enter full name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Enter valid email' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rollCtrl,
                decoration: const InputDecoration(
                  labelText: 'Roll / Registration Number',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Enter roll number'
                    : null,
              ),
              const SizedBox(height: 14),
              coursesAsync.when(
                data: (courses) => DropdownButtonFormField<int>(
                  initialValue: _selectedCourseId,
                  decoration: const InputDecoration(
                    labelText: 'Degree Course',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  items: courses
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.courseCode} - ${c.courseName}'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _selectedCourseId = val;
                      _selectedSemesterId = ((val - 1) * 6) + 1;
                    });
                  },
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 14),
              semestersAsync.when(
                data: (sems) {
                  final validIds = sems.map((s) => s.id).toSet();
                  final safeVal = validIds.contains(_selectedSemesterId)
                      ? _selectedSemesterId
                      : (sems.isNotEmpty ? sems.first.id : null);
                  return DropdownButtonFormField<int>(
                    initialValue: safeVal,
                    decoration: const InputDecoration(
                      labelText: 'Current Semester',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    items: sems
                        .map((s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(s.semesterName),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSemesterId = val);
                    },
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (Min 6 characters)',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
              ),
              const SizedBox(height: 24),
              CustomButton(
                label: 'Register & Continue',
                icon: Icons.person_add_alt_1_rounded,
                isLoading: _isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

