import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final List<Task> tasks;

  const ProfileScreen({super.key, required this.tasks});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _branchController = TextEditingController();
  final TextEditingController _semesterController = TextEditingController();

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _profileSubscription;
  Map<String, dynamic> _profile = {};
  bool _isProfileLoading = true;
  bool _isSavingProfile = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  int get _totalTasks => widget.tasks.length;
  int get _completedTasks => widget.tasks.where((t) => t.isDone).length;
  double get _totalHours => widget.tasks.fold(0.0, (sum, t) => sum + t.hours);
  double get _hoursLogged =>
      widget.tasks.where((t) => t.isDone).fold(0.0, (sum, t) => sum + t.hours);
  int get _subjectCount => widget.tasks.map((t) => t.subject).toSet().length;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_refreshProfileHeader);
    _listenToProfile();
  }

  DocumentReference<Map<String, dynamic>>? _userDocRef() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      debugPrint('Profile Firestore error: no logged-in user found.');
      return null;
    }

    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  void _listenToProfile() {
    _profileSubscription?.cancel();

    final userDoc = _userDocRef();
    if (userDoc == null) {
      if (mounted) {
        setState(() => _isProfileLoading = false);
      }
      return;
    }

    debugPrint('Listening to profile from ${userDoc.path}');
    _profileSubscription = userDoc.snapshots().listen(
      (snapshot) {
        if (!mounted) return;

        if (!snapshot.exists) {
          debugPrint('Profile document missing for user ${userDoc.id}.');
        }

        final profile = snapshot.data() ?? <String, dynamic>{};
        _nameController.text = _editableProfileValue(profile, 'name');
        _branchController.text = _editableProfileValue(profile, 'branch');
        _semesterController.text = _editableProfileValue(profile, 'semester');

        setState(() {
          _profile = profile;
          _isProfileLoading = false;
        });

        debugPrint('Profile data loaded from ${userDoc.path}.');
      },
      onError: (Object error) {
        if (error is FirebaseException) {
          debugPrint(
            'Failed to stream profile: ${error.code} ${error.message}',
          );
        } else {
          debugPrint('Unexpected error while streaming profile: $error');
        }

        if (!mounted) return;
        setState(() => _isProfileLoading = false);
        _showProfileMessage('Could not load profile. Please try again.');
      },
    );
  }

  String _editableProfileValue(Map<String, dynamic> profile, String key) {
    final value = profile[key];
    if (value == null) return '';
    return value.toString();
  }

  String _profileValue(Map<String, dynamic> profile, String key) {
    final value = profile[key];
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not set';
    }
    return value.toString();
  }

  String _displayValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Not set' : trimmed;
  }

  String _initials() {
    final name = _nameController.text.trim();
    final email = _user?.email?.trim() ?? '';
    final source = name.isNotEmpty ? name : email;
    if (source.isEmpty) return 'U';
    return source[0].toUpperCase();
  }

  void _refreshProfileHeader() {
    if (mounted) setState(() {});
  }

  Future<void> _saveProfile() async {
    final userDoc = _userDocRef();
    final user = _user;
    if (userDoc == null || user == null) {
      _showProfileMessage('Please log in before saving your profile.');
      return;
    }

    setState(() => _isSavingProfile = true);

    try {
      debugPrint('Saving profile data to ${userDoc.path}');
      await userDoc.set({
        'name': _nameController.text.trim(),
        'branch': _branchController.text.trim(),
        'semester': _semesterController.text.trim(),
        'email': user.email ?? '',
      }, SetOptions(merge: true));
      debugPrint('Profile data saved to ${userDoc.path}.');

      if (!mounted) return;
      _showProfileMessage('Profile saved.');
    } on FirebaseException catch (e) {
      debugPrint('Failed to save profile: ${e.code} ${e.message}');
      _showProfileMessage('Could not save profile. Please try again.');
    } catch (e) {
      debugPrint('Unexpected error while saving profile: $e');
      _showProfileMessage('Could not save profile. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
      }
    }
  }

  void _showProfileMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Sign out?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
          ),
        ),
        content: const Text(
          'You will be taken back to the login screen.',
          style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _nameController.removeListener(_refreshProfileHeader);
    _nameController.dispose();
    _branchController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isProfileLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.bgPage,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final email = _user?.email ?? 'Not set';
    final displayName = _displayValue(_nameController.text);

    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor, width: 0.5),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.primaryLight,
                      child: Text(
                        _initials(),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _user?.emailVerified == true
                              ? Icons.verified_rounded
                              : Icons.info_outline_rounded,
                          size: 13,
                          color: _user?.emailVerified == true
                              ? AppTheme.success
                              : AppTheme.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _user?.emailVerified == true
                              ? 'Verified account'
                              : 'Email not verified',
                          style: TextStyle(
                            fontSize: 12,
                            color: _user?.emailVerified == true
                                ? AppTheme.success
                                : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Your stats',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.2,
                children: [
                  _StatTile(
                    icon: Icons.task_alt_rounded,
                    label: 'Tasks completed',
                    value: '$_completedTasks / $_totalTasks',
                    color: AppTheme.primary,
                  ),
                  _StatTile(
                    icon: Icons.access_time_rounded,
                    label: 'Hours logged',
                    value: '${_hoursLogged.toStringAsFixed(1)}h',
                    color: AppTheme.accent,
                  ),
                  _StatTile(
                    icon: Icons.menu_book_rounded,
                    label: 'Subjects',
                    value: '$_subjectCount',
                    color: AppTheme.warning,
                  ),
                  _StatTile(
                    icon: Icons.schedule_rounded,
                    label: 'Total planned',
                    value: '${_totalHours.toStringAsFixed(1)}h',
                    color: AppTheme.success,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Account',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              _EditableInfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Name',
                controller: _nameController,
                hintText: _profileValue(_profile, 'name'),
              ),
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
              ),
              const SizedBox(height: 8),
              _EditableInfoRow(
                icon: Icons.school_outlined,
                label: 'Branch',
                controller: _branchController,
                hintText: _profileValue(_profile, 'branch'),
              ),
              const SizedBox(height: 8),
              _EditableInfoRow(
                icon: Icons.calendar_month_outlined,
                label: 'Semester',
                controller: _semesterController,
                hintText: _profileValue(_profile, 'semester'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSavingProfile ? null : _saveProfile,
                  icon: _isSavingProfile
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(_isSavingProfile ? 'Saving...' : 'Save'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppTheme.accent,
                  ),
                  label: const Text(
                    'Sign out',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accent,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppTheme.accent, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final String hintText;

  const _EditableInfoRow({
    required this.icon,
    required this.label,
    required this.controller,
    required this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.textMuted),
          const SizedBox(width: 12),
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.textDark,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textMuted,
                ),
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.textMuted),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
