import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../app/router.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/user_store.dart';
import 'auth_service.dart';

/// A simple 4-digit PIN lock shown at start-up when the farmer turns on
/// "App lock" in Settings. Works fully offline.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final settings = AppSettingsController.instance;
    if (settings.verifyPin(_controller.text.trim())) {
      settings.unlock();
    } else {
      setState(() => _error = 'Wrong PIN. Please try again.');
      _controller.clear();
    }
  }

  /// Remove the (forgotten) PIN after the farmer confirms their account
  /// password. The farmer stays signed in — no logout, no new account — and
  /// can set a fresh PIN later in Settings.
  Future<void> _forgotPin() async {
    final t = AppStrings.of(context);
    final passwordCtrl = TextEditingController();
    String? error;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(t.t('forgot_pin')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.t('forgot_pin_message')),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: passwordCtrl,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: t.t('current_password'),
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(t.t('common_cancel')),
            ),
            TextButton(
              onPressed: () async {
                final ok =
                    await AuthService.verifyAccountPassword(passwordCtrl.text);
                if (ok) {
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } else {
                  setDialogState(() => error = t.t('password_wrong'));
                }
              },
              child: Text(t.t('common_ok')),
            ),
          ],
        ),
      ),
    );

    passwordCtrl.dispose();
    if (confirmed != true) return;

    // Removes the PIN and unlocks, without signing the farmer out.
    await AppSettingsController.instance.setPin(null);

    if (!mounted) return;
    final phone = await UserStore.getLoggedInPhone();
    if (!mounted) return;
    AppRouter.router.go(phone != null ? '/home' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primary, AppTheme.darkGreen],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text(
                    'CropBook',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Enter your 4-digit PIN',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    decoration: AppTheme.cardDecoration(
                      context,
                      radius: AppRadius.xl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _controller,
                          autofocus: true,
                          obscureText: true,
                          maxLength: 4,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(letterSpacing: 12),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '••••',
                            errorText: _error,
                          ),
                          onSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ElevatedButton(
                          onPressed: _submit,
                          child: Text(t.t('common_ok')),
                        ),
                        TextButton(
                          onPressed: _forgotPin,
                          child: Text(t.t('forgot_pin')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
