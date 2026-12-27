import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_settings.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/user_store.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/profile_avatar.dart';
import '../auth/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _bg = Color(0xFFF5F7F2);
  static const _forest = Color(0xFF173F35);
  static const _primary = Color(0xFF286B50);
  static const _gold = Color(0xFFD5A447);
  static const _card = Colors.white;
  static const _text = Color(0xFF1D2924);
  static const _muted = Color(0xFF78847D);
  static const _border = Color(0xFFE3EAE1);
  static const _danger = Color(0xFFB4543C);

  Map<String, dynamic>? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await UserStore.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _user = u;
      _loading = false;
    });
    if (u == null) {
      context.go('/login');
    }
  }

  Future<void> _logout() async {
    final confirm = await showAppConfirm(
      context,
      title: 'Log out?',
      message: 'Are you sure you want to log out of CropBook?',
      confirmLabel: 'Log out',
      destructive: false,
    );

    if (!confirm) return;
    await AuthService.logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(backgroundColor: _bg, body: Center(child: CircularProgressIndicator(color: _primary)));
    }
    if (_user == null) {
      return const Scaffold(backgroundColor: _bg, body: Center(child: Text('Please log in')));
    }

    final name = (_user!['fullName'] ?? 'Farmer').toString();
    final farmName = (_user!['farmName'] ?? 'Farm').toString();
    final location = (_user!['location'] ?? '').toString();
    final phone = (_user!['phone'] ?? '').toString();
    final land = (_user!['landAcres'] ?? 0).toString();
    final t = AppStrings.of(context);
    final language = AppSettingsController.instance.locale.languageCode == 'ur' ? 'اردو' : 'English';
    final locationLine = [farmName, if (location.trim().isNotEmpty) location, '$land acres'].join(' • ');

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context, t, name, locationLine, phone)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              sliver: SliverList.list(
                children: [
                  _sectionLabel('Farm & Records'),
                  _menuGroup([
                    _MenuItem(Icons.bar_chart_outlined, t.t('reports'), () => context.push('/reports')),
                    _MenuItem(Icons.shopping_cart_outlined, t.t('harvest_sales'), () => context.push('/sales')),
                    _MenuItem(Icons.agriculture_outlined, t.t('harvests'), () => context.push('/harvests')),
                    _MenuItem(Icons.list_alt_outlined, t.t('activities'), () => context.push('/activities')),
                  ]),
                  _sectionLabel('Operations'),
                  _menuGroup([
                    _MenuItem(Icons.groups_outlined, t.t('labour'), () => context.push('/labour')),
                    _MenuItem(Icons.inventory_2_outlined, t.t('stock'), () => context.push('/stock')),
                    _MenuItem(Icons.handshake_outlined, t.t('credit'), () => context.push('/credit')),
                    _MenuItem(Icons.precision_manufacturing_outlined, t.t('machinery_title'), () => context.push('/machinery')),
                    _MenuItem(Icons.bug_report_outlined, t.t('pest_title'), () => context.push('/pests')),
                    _MenuItem(Icons.description_outlined, t.t('lease_title'), () => context.push('/lease')),
                  ]),
                  _sectionLabel('Planning & Tools'),
                  _menuGroup([
                    _MenuItem(Icons.event_note_outlined, t.t('seasons'), () => context.push('/seasons')),
                    _MenuItem(Icons.water_drop_outlined, t.t('water_turns'), () => context.push('/water-turns')),
                    _MenuItem(Icons.savings_outlined, t.t('budgets'), () => context.push('/budgets')),
                    _MenuItem(Icons.calculate_outlined, t.t('calc_title'), () => context.push('/calculators')),
                    _MenuItem(Icons.storefront_outlined, t.t('market_title'), () => context.push('/market-rates')),
                    _MenuItem(Icons.search, t.t('search_title'), () => context.push('/search')),
                    _MenuItem(Icons.local_florist_outlined, t.t('crop_library'), () => context.push('/crops')),
                    _MenuItem(Icons.eco_outlined, t.t('leaf_scan'), () => context.push('/leaf-scan')),
                  ]),
                  _sectionLabel('Insights & Support'),
                  _menuGroup([
                    _MenuItem(Icons.notifications_active_outlined, t.t('reminders'), () => context.push('/reminders')),
                    _MenuItem(Icons.lightbulb_outline, t.t('tips'), () => context.push('/tips')),
                    _MenuItem(Icons.wb_cloudy_outlined, t.t('weather_alerts'), () => context.push('/weather/alerts')),
                    _MenuItem(Icons.settings_outlined, t.t('settings'), () async { await context.push('/settings'); _load(); }, subtitle: '${t.t('language')}: $language'),
                    _MenuItem(Icons.help_outline, t.t('help_about'), () => context.push('/about')),
                  ]),
                  const SizedBox(height: 14),
                  _logoutTile(t),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
    );
  }

  Widget _header(BuildContext context, AppStrings t, String name, String locationLine, String phone) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [_forest, _primary], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.t('nav_more'), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Manage your farm, tools, and account', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.16))),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_outlined, color: _gold, size: 14),
                  SizedBox(width: 6),
                  Text('CropBook', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                  child: const ProfileAvatar(size: 72, editable: true),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(locationLine, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.35)),
                      if (phone.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(children: [
                          const Icon(Icons.phone_outlined, size: 14, color: Colors.white70),
                          const SizedBox(width: 6),
                          Expanded(child: Text(phone, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))),
                        ]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
      child: Text(title, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.2)),
    );
  }

  Widget _menuGroup(List<_MenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            _menuTile(items[i]),
            if (i != items.length - 1) const Divider(height: 1, indent: 68, endIndent: 16, color: Color(0xFFEDF1EA)),
          ],
        ],
      ),
    );
  }

  Widget _menuTile(_MenuItem item) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: _primary.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
              child: Icon(item.icon, size: 21, color: _primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _text)),
                  if (item.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(item.subtitle!, style: const TextStyle(fontSize: 11, color: _muted)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF9AA59F)),
          ],
        ),
      ),
    );
  }

  Widget _logoutTile(AppStrings t) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0D9D3)),
      ),
      child: InkWell(
        onTap: _logout,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: _danger.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.logout_rounded, size: 21, color: _danger),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.t('logout'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _danger)),
                    const SizedBox(height: 2),
                    const Text('Sign out of this account on this device', style: TextStyle(fontSize: 11, color: _muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFFD2A79D)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? subtitle;
  const _MenuItem(this.icon, this.title, this.onTap, {this.subtitle});
}
