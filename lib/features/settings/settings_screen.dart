import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../app/main_shell.dart';
import '../../core/database/local_database.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/demo_data.dart';
import '../../core/utils/season_store.dart';
import '../../core/utils/user_store.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../auth/auth_service.dart';

/// Settings screen: profile, language, theme, units, data (backup / restore /
/// demo) and the optional PIN app lock.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic>? _user;
  String? _currentSeasonName;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await UserStore.getCurrentUser();
      await AppSettingsController.instance.load();
      final season = await SeasonStore.current();
      if (!mounted) return;
      setState(() {
        _user = user;
        _currentSeasonName = season?.name;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _t(String key) => AppStrings.of(context).t(key);

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ================= PROFILE =================
  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;
    final nameController =
        TextEditingController(text: (user['fullName'] ?? '').toString());
    final farmController =
        TextEditingController(text: (user['farmName'] ?? '').toString());
    final locationController =
        TextEditingController(text: (user['location'] ?? '').toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('edit_profile')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameController,
                label: _t('full_name'),
                icon: Icons.person_outline,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: farmController,
                label: _t('farm_name'),
                icon: Icons.agriculture_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: locationController,
                label: _t('location'),
                icon: Icons.location_on_outlined,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_t('common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_t('common_save')),
          ),
        ],
      ),
    );

    final fullName = nameController.text.trim();
    final farmName = farmController.text.trim();
    final location = locationController.text.trim();
    nameController.dispose();
    farmController.dispose();
    locationController.dispose();

    if (saved != true) return;
    final error = await AuthService.updateProfile(
      fullName: fullName,
      farmName: farmName,
      location: location,
    );
    await _load();
    if (mounted) _snack(error ?? _t('common_done'));
  }

  // ================= DATA =================
  Future<void> _backup() => _runBusy(() async {
        final path = await LocalDatabase.backupToFile();
        if (mounted) _snack('${_t('backup_done')}\n$path');
      });

  Future<void> _restore() async {
    final backups = await LocalDatabase.listBackups();
    if (!mounted) return;
    if (backups.isEmpty) {
      _snack(_t('no_backups'));
      return;
    }

    final chosen = await showModalBottomSheet<File>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                _t('restore'),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            ...backups.map((file) {
              final name = file.path.split(RegExp(r'[\\/]')).last;
              return ListTile(
                leading: const Icon(Icons.description_outlined,
                    color: AppTheme.primary),
                title: Text(name, style: const TextStyle(fontSize: 13)),
                onTap: () => Navigator.pop(context, file),
              );
            }),
          ],
        ),
      ),
    );

    final file = chosen;
    if (file == null) return;
    if (!mounted) return;

    final confirm = await showAppConfirm(
      context,
      title: _t('restore'),
      message:
          '${_t('restore_confirm')}\n\nA safety backup will be created first. Restore merges backup data and will not clear unrelated phone data.',
      confirmLabel: _t('common_ok'),
      destructive: false,
    );
    if (!confirm) return;

    await _runBusy(() async {
      final safetyBackup = await LocalDatabase.restoreFromFile(file);
      await AppSettingsController.instance.load();
      await _load();
      if (!mounted) return;
      final msg = safetyBackup.isEmpty
          ? _t('restore_done')
          : '${_t('restore_done')}\nSafety backup: $safetyBackup';
      _snack(msg);
    });
  }

  Future<void> _loadDemo() => _runBusy(() async {
        final ok = await DemoDataService.load();
        if (mounted) _snack(ok ? _t('demo_done') : _t('common_error'));
      });

  Future<void> _deleteDemo() => _runBusy(() async {
        await DemoDataService.delete();
        if (mounted) _snack(_t('demo_removed'));
      });

  // ================= PIN LOCK =================
  Future<void> _togglePin(bool enabled) async {
    if (!enabled) {
      await AppSettingsController.instance.setPin(null);
      if (mounted) setState(() {});
      return;
    }

    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('app_lock')),
        content: AppTextField(
          controller: controller,
          label: 'PIN (4 digits)',
          keyboardType: TextInputType.number,
          icon: Icons.lock_outline,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_t('common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(_t('common_save')),
          ),
        ],
      ),
    );

    controller.dispose();

    if (code == null) return;
    if (!RegExp(r'^\d{4}$').hasMatch(code.trim())) {
      _snack('PIN must be exactly 4 digits');
      return;
    }
    await AppSettingsController.instance.setPin(code.trim());
    if (mounted) setState(() {});
  }

  // ================= CHANGE PASSWORD =================
  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('change_password')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: current,
                  label: _t('current_password'),
                  icon: Icons.lock_outline,
                  obscureText: true,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: next,
                  label: _t('new_password'),
                  icon: Icons.password,
                  obscureText: true,
                  validator: (v) => (v == null || v.length < 6)
                      ? _t('password_too_short')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: confirm,
                  label: _t('confirm_password'),
                  icon: Icons.password,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      v != next.text ? _t('password_mismatch') : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_t('common_cancel')),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(_t('common_save')),
          ),
        ],
      ),
    );

    if (accepted == true) {
      final error = await AuthService.changePassword(
        currentPassword: current.text,
        newPassword: next.text,
      );
      if (mounted) _snack(error ?? _t('password_changed'));
    }

    current.dispose();
    next.dispose();
    confirm.dispose();
  }

  // ================= BUILD =================
  @override
  Widget build(BuildContext context) {
    return MainShell(
      title: _t('settings_title'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: _t('common_error'),
        message: _error,
        action: ElevatedButton(
          onPressed: _load,
          child: Text(_t('common_retry')),
        ),
      );
    }

    final settings = AppSettingsController.instance;
    final user = _user;
    final name = (user?['fullName'] ?? 'Farmer').toString();
    final farm = (user?['farmName'] ?? 'Farm').toString();
    final phone = (user?['phone'] ?? '').toString();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // ----- Profile card -----
            _card(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.person_outline,
                      size: 24,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                title: Text(name,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                subtitle: Text('$farm · $phone',
                    style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined,
                      color: AppTheme.primary),
                  onPressed: _editProfile,
                ),
              ),
            ),

            _sectionTitle(_t('profile')),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.language_outlined,
                          color: AppTheme.primary),
                      title: Text(_t('language')),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('English')),
                        ButtonSegment(value: 'ur', label: Text('اردو')),
                      ],
                      selected: {settings.locale.languageCode},
                      onSelectionChanged: (value) =>
                          settings.setLanguage(value.first),
                    ),
                  ),
                ],
              ),
            ),

            _sectionTitle(_t('theme')),
            _card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(_t('theme_system')),
                      icon: const Icon(Icons.brightness_auto),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(_t('theme_light')),
                      icon: const Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(_t('theme_dark')),
                      icon: const Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (value) =>
                      settings.setThemeMode(value.first),
                ),
              ),
            ),

            _sectionTitle(_t('area_unit')),
            _card(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.square_foot,
                    color: AppTheme.primary),
                title: Text(_t('area_unit')),
                trailing: DropdownButton<String>(
                  value: settings.areaUnit,
                  underline: const SizedBox.shrink(),
                  items: const ['Acre', 'Kanal', 'Marla', 'Hectare']
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) settings.setAreaUnit(v);
                  },
                ),
              ),
            ),

            _sectionTitle(_t('seasons')),
            _card(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_note_outlined,
                    color: AppTheme.primary),
                title: Text(_t('season_current')),
                subtitle: Text(
                  _currentSeasonName ?? _t('season_none'),
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () async {
                  await context.push('/seasons');
                  await _load();
                },
              ),
            ),

            _sectionTitle(_t('data')),
            _card(
              child: Column(
                children: [
                  _actionTile(
                    icon: Icons.cloud_upload_outlined,
                    title: _t('backup'),
                    onTap: _backup,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.settings_backup_restore,
                    title: _t('restore'),
                    onTap: _restore,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.download_outlined,
                    title: _t('demo_load'),
                    onTap: _loadDemo,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.delete_outline,
                    title: _t('demo_delete'),
                    color: AppTheme.red,
                    onTap: _deleteDemo,
                  ),
                ],
              ),
            ),

            _sectionTitle(_t('security')),
            _card(
              child: Column(
                children: [
                  _actionTile(
                    icon: Icons.password,
                    title: _t('change_password'),
                    onTap: _changePassword,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: settings.pinEnabled,
                    secondary: const Icon(Icons.lock_outline,
                        color: AppTheme.primary),
                    title: Text(_t('app_lock')),
                    subtitle: Text(
                      settings.pinEnabled ? 'PIN is ON' : 'PIN is OFF',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onChanged: _togglePin,
                  ),
                ],
              ),
            ),

            _sectionTitle(_t('help_about')),
            _card(
              child: _actionTile(
                icon: Icons.info_outline,
                title: _t('help_about'),
                onTap: () => context.push('/about'),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: _t('logout'),
              icon: Icons.logout,
              onPressed: () async {
                await AuthService.logout();
                if (mounted) context.go('/login');
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
        if (_busy)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x33000000),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppTheme.primary,
              ),
        ),
      );

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: child,
      );

  Widget _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color == null
                ? AppTheme.softAccent(context, AppTheme.lightGreen)
                : AppColors.redSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(
            icon,
            size: 20,
            color: color ?? AppTheme.onSoftAccent(context),
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: AppTheme.textHint(context),
        ),
        onTap: onTap,
      );
}
