import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_config.dart';
import '../core/app_error.dart';
import '../core/theme.dart';
import '../providers.dart';
import '../services/auth_service.dart';
import '../widgets/brand_logo.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  final _loginStudentNo = TextEditingController();
  final _loginPassword = TextEditingController();

  final _registerName = TextEditingController();
  final _registerStudentNo = TextEditingController();
  final _registerPassword = TextEditingController();

  int? _facultyId;
  bool _isRegister = false;
  bool _loading = false;
  bool _obscureLogin = true;
  bool _obscureRegister = true;

  @override
  void dispose() {
    _loginStudentNo.dispose();
    _loginPassword.dispose();
    _registerName.dispose();
    _registerStudentNo.dispose();
    _registerPassword.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await AuthService.signIn(
        studentNo: _loginStudentNo.text,
        password: _loginPassword.text,
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;
    if (_facultyId == null) {
      _showMessage('Lütfen fakülteni seç.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await AuthService.register(
        fullName: _registerName.text,
        studentNo: _registerStudentNo.text,
        facultyId: _facultyId,
        password: _registerPassword.text,
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    _showMessage(friendlyError(error));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _switchMode(bool register) {
    if (_loading) return;
    setState(() => _isRegister = register);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: _Glow(
              size: 300,
              color: AppColors.brand.withValues(alpha: 0.28),
            ),
          ),
          Positioned(
            top: 160,
            left: -140,
            child: _Glow(
              size: 320,
              color: AppColors.primary.withValues(alpha: 0.16),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandLogo(size: 84)),
                      const SizedBox(height: 18),
                      Text(
                        AppConfig.appName,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'İMÜ Yeşil Kampüs',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.line),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: 0.06),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ModeToggle(
                              isRegister: _isRegister,
                              onChanged: _switchMode,
                            ),
                            const SizedBox(height: 22),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              alignment: Alignment.topCenter,
                              child: _isRegister
                                  ? _buildRegisterForm()
                                  : _buildLoginForm(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'İstanbul Medeniyet Üniversitesi\nSürdürülebilir Kampüs Programı',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                          height: 1.5,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FieldLabel('Okul Numarası'),
          TextFormField(
            controller: _loginStudentNo,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: 'Örn. 220104018',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
            ),
            validator: _studentNoValidator,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Şifre'),
          TextFormField(
            controller: _loginPassword,
            obscureText: _obscureLogin,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitLogin(),
            decoration: InputDecoration(
              hintText: 'Şifren',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureLogin = !_obscureLogin),
                icon: Icon(
                  _obscureLogin
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.muted,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Şifreni gir.';
              return null;
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Giriş için okul numaran kullanılır.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.muted.withValues(alpha: 0.95),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _loading ? null : _submitLogin,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Giriş Yap'),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    final faculties = ref.watch(facultiesProvider);

    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FieldLabel('Ad Soyad'),
          TextFormField(
            controller: _registerName,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Adın ve soyadın',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 3) {
                return 'Ad ve soyadını gir.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Okul Numarası'),
          TextFormField(
            controller: _registerStudentNo,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: 'Örn. 220104018',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
            ),
            validator: _studentNoValidator,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Fakülte'),
          faculties.when(
            loading: () => const _FacultyPlaceholder(),
            error: (error, stack) => _FacultyPlaceholder(
              message: 'Fakülteler yüklenemedi. Dokunup tekrar dene.',
              onTap: () => ref.invalidate(facultiesProvider),
            ),
            data: (items) => DropdownButtonFormField<int>(
              initialValue: _facultyId,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: 'Fakülteni seç',
                prefixIcon: Icon(Icons.school_outlined, size: 20),
              ),
              items: [
                for (final faculty in items)
                  DropdownMenuItem(
                    value: faculty.id,
                    child: Text(
                      faculty.shortName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _facultyId = value),
              validator: (value) =>
                  value == null ? 'Fakülteni seç.' : null,
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Şifre'),
          TextFormField(
            controller: _registerPassword,
            obscureText: _obscureRegister,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegister(),
            decoration: InputDecoration(
              hintText: 'En az 6 karakter',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureRegister = !_obscureRegister),
                icon: Icon(
                  _obscureRegister
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.muted,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 6) {
                return 'Şifre en az 6 karakter olmalı.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _loading ? null : _submitRegister,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Hesap Oluştur'),
          ),
        ],
      ),
    );
  }

  String? _studentNoValidator(String? value) {
    final digits = value?.trim() ?? '';
    if (digits.isEmpty) return 'Okul numaranı gir.';
    if (!RegExp(r'^\d{6,12}$').hasMatch(digits)) {
      return 'Okul numarası 6-12 haneli olmalı.';
    }
    return null;
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.isRegister, required this.onChanged});

  final bool isRegister;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _ToggleItem(
            label: 'Giriş Yap',
            selected: !isRegister,
            onTap: () => onChanged(false),
          ),
          _ToggleItem(
            label: 'Kayıt Ol',
            selected: isRegister,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ToggleItem extends StatelessWidget {
  const _ToggleItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.07),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primary : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedDark,
        ),
      ),
    );
  }
}

class _FacultyPlaceholder extends StatelessWidget {
  const _FacultyPlaceholder({this.message, this.onTap});

  final String? message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F3),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          message ?? 'Fakülteler yükleniyor...',
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
