import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/staff_provider.dart';
import '../models/staff.dart';
import '../utils/app_localizations.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  Staff? _selectedStaff;
  final _pinController = TextEditingController();
  String? _errorMessage;
  bool _isLoading = false;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _animController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedStaff == null) {
      setState(() => _errorMessage = l10n.translate('error_select_staff'));
      return;
    }
    if (_pinController.text.length != 4) {
      setState(() => _errorMessage = l10n.translate('error_pin_length'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();
    final error = authProvider.login(_selectedStaff!.id, _pinController.text);

    if (mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage = error != null ? l10n.translate(error) : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final staffList = context.watch<StaffProvider>().staff;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF0D1B2A), const Color(0xFF1B2838), const Color(0xFF00695C)]
                    : [const Color(0xFF004D40), const Color(0xFF00796B), const Color(0xFF80CBC4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Positioned(
            top: -80, left: -80,
            child: _buildBlurCircle(220, Colors.tealAccent.withValues(alpha: 0.2)),
          ),
          Positioned(
            bottom: -100, right: -60,
            child: _buildBlurCircle(280, Colors.white.withValues(alpha: 0.08)),
          ),

          // Center content
          Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.18),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Logo
                            Container(
                              width: 80, height: 80,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: colorScheme.primary.withValues(alpha: 0.5),
                                    blurRadius: 24, spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.local_pharmacy_rounded, color: Colors.white, size: 42),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Pharmacy POS',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              staffList.isEmpty ? l10n.translate('create_first_admin') : l10n.translate('sign_in_to_continue'),
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                            ),
                            const SizedBox(height: 32),

                            // ── First-time setup OR normal login ──────────────
                            if (staffList.isEmpty)
                              _FirstAdminForm(
                                onCreated: (name, pin) async {
                                  final staffProvider = context.read<StaffProvider>();
                                  final authProvider = context.read<AuthProvider>();
                                  await staffProvider.addStaff(name, 'Admin', pin);
                                  if (!mounted) return;
                                  final newStaff = staffProvider.staff.first;
                                  authProvider.login(newStaff.id, pin);
                                },
                              )
                            else ...[
                              _buildGlassDropdown(context, staffList),
                              const SizedBox(height: 16),
                              _buildGlassPinField(context),

                              if (_errorMessage != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Colors.red, size: 18),
                                      const SizedBox(width: 8),
                                      Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity, height: 52,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colorScheme.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    elevation: 4,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                                      : Text(l10n.translate('sign_in'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlurCircle(double size, Color color) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
  }

  Widget _buildGlassDropdown(BuildContext context, List<Staff> staffList) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Staff>(
          value: _selectedStaff,
          isExpanded: true,
          dropdownColor: const Color(0xFF1B2838),
          hint: Text(l10n.translate('select_staff_member'), style: const TextStyle(color: Colors.white70)),
          iconEnabledColor: Colors.white70,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          items: staffList.map((staff) {
            return DropdownMenuItem<Staff>(
              value: staff,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: _getRoleColor(staff.role).withValues(alpha: 0.7),
                    child: Text(staff.name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(staff.name),
                      Text(l10n.translate(staff.role.toLowerCase()), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() { _selectedStaff = val; _errorMessage = null; }),
        ),
      ),
    );
  }

  Widget _buildGlassPinField(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: _pinController,
        keyboardType: TextInputType.number,
        maxLength: 4,
        obscureText: true,
        style: const TextStyle(color: Colors.white, letterSpacing: 8, fontSize: 20),
        decoration: InputDecoration(
          hintText: '••••',
          hintStyle: const TextStyle(color: Colors.white38, letterSpacing: 8, fontSize: 20),
          prefixIcon: const Icon(Icons.lock_outline, color: Colors.white70),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          counterText: '',
        ),
        onChanged: (_) => setState(() => _errorMessage = null),
        onSubmitted: (_) => _login(),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Admin': return Colors.redAccent;
      case 'Pharmacist': return Colors.teal;
      case 'Cashier': return Colors.blueAccent;
      default: return Colors.grey;
    }
  }
}

/// Shown only when no staff exist — lets user create the very first Admin account.
class _FirstAdminForm extends StatefulWidget {
  final Future<void> Function(String name, String pin) onCreated;
  const _FirstAdminForm({required this.onCreated});

  @override
  State<_FirstAdminForm> createState() => _FirstAdminFormState();
}

class _FirstAdminFormState extends State<_FirstAdminForm> {
  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  String? _error;
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (name.isEmpty) { setState(() => _error = l10n.translate('fields_required')); return; }
    if (pin.length != 4) { setState(() => _error = l10n.translate('error_pin_length')); return; }
    if (pin != confirm) { setState(() => _error = l10n.translate('pins_do_not_match')); return; }

    setState(() { _creating = true; _error = null; });
    await widget.onCreated(name, pin);
    // GoRouter redirect handles navigation after auth state changes
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.tealAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
          ),
          child: Row(children: [
            const Icon(Icons.info_outline, color: Colors.tealAccent, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.translate('first_time_setup'), style: const TextStyle(color: Colors.white70, fontSize: 13))),
          ]),
        ),
        const SizedBox(height: 20),

        // Name
        _GlassTextField(controller: _nameController, hint: l10n.translate('full_name_hint'), icon: Icons.person_outline, autofocus: true),
        const SizedBox(height: 14),

        // PIN
        _GlassTextField(controller: _pinController, hint: l10n.translate('choose_pin_hint'), icon: Icons.lock_outline, obscure: true, maxLength: 4),
        const SizedBox(height: 14),

        // Confirm PIN
        _GlassTextField(controller: _confirmPinController, hint: l10n.translate('confirm_pin_hint'), icon: Icons.lock_reset_outlined, obscure: true, maxLength: 4, onSubmitted: (_) => _create()),

        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 18),
              const SizedBox(width: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ]),
          ),
        ],

        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            onPressed: _creating ? null : _create,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 4,
            ),
            child: _creating
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Text(l10n.translate('create_admin_sign_in'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

class _GlassTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final int? maxLength;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  const _GlassTextField({
    required this.controller, required this.hint, required this.icon,
    this.obscure = false, this.maxLength, this.autofocus = false, this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        maxLength: maxLength,
        autofocus: autofocus,
        keyboardType: obscure ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38),
          prefixIcon: Icon(icon, color: Colors.white70),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          counterText: '',
        ),
      ),
    );
  }
}
