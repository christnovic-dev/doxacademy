import 'package:doxacademy/features/engagement/engagement_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/community/community_data.dart';
import 'animations.dart';
import 'theme.dart';
import 'theme_controller.dart';

class _Nav {
  final String path, label;
  final IconData icon;
  const _Nav(this.path, this.label, this.icon);
}

const _items = [
  _Nav('/', 'Accueil', Icons.home_rounded),
  _Nav('/discover', 'Découvertes', Icons.explore_rounded),
  _Nav('/courses', 'Formations', Icons.play_circle_rounded),
  _Nav('/webinars', 'Webinaires', Icons.videocam_rounded),
  _Nav('/community', 'Communauté', Icons.forum_rounded),
  _Nav('/collab', 'Collaborer', Icons.diversity_3_rounded),
  _Nav('/membership', 'Ma carte', Icons.card_membership_rounded),
  _Nav('/progress', 'Progression', Icons.emoji_events_rounded),
  _Nav('/career', 'Carrière', Icons.work_rounded),
  _Nav('/announcements', 'Annonces', Icons.campaign_rounded),
];

const _adminItem = _Nav('/admin', 'Admin', Icons.admin_panel_settings_rounded);

String _userName() {
  final user = Supabase.instance.client.auth.currentUser;
  return (user?.userMetadata?['full_name'] as String?) ?? user?.email ?? '';
}

class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  int _index(BuildContext context, List<_Nav> items) {
    final loc = GoRouterState.of(context).matchedLocation;
    final i = items.indexWhere(
      (e) => e.path == '/' ? loc == '/' : loc.startsWith(e.path),
    );
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(activityProvider); // met à jour la série et les points du jour
    final admin = ref.watch(isAdminProvider).value ?? false;
    final wide = MediaQuery.of(context).size.width >= 900;
    final items = admin ? [..._items, _adminItem] : _items;
    final index = _index(context, items);

    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          title: const _Logo(),
          actions: [
            const ThemeToggleButton(),
            Builder(
              builder: (ctx) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton.filledTonal(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(ctx).openEndDrawer(),
                ),
              ),
            ),
          ],
        ),
        endDrawer: _MobileMenu(items: items, index: index),
        body: child,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(items: items, index: index),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: AppColors.gradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.school_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Text('doxAcademy', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  final VoidCallback? beforeLogout;
  const _UserTile({this.beforeLogout});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = _userName();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout_rounded, size: 20),
            onPressed: () {
              beforeLogout?.call();
              Supabase.instance.client.auth.signOut();
            },
          ),
        ],
      ),
    );
  }
}

// ---------- Sidebar (ordinateur) ----------
class _Sidebar extends StatelessWidget {
  final List<_Nav> items;
  final int index;
  const _Sidebar({required this.items, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 270,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border(
          right: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Logo(),
          const SizedBox(height: 32),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _SidebarItem(
                        item: items[i],
                        selected: i == index,
                        onTap: () => context.go(items[i].path),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const _UserTile(),
        ],
      ),
    );
  }
}

// ---------- Menu latéral (téléphone) ----------
class _MobileMenu extends StatelessWidget {
  final List<_Nav> items;
  final int index;
  const _MobileMenu({required this.items, required this.index});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 310,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: _Logo()),
                  IconButton(
                    tooltip: 'Fermer',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              for (var i = 0; i < items.length; i++)
                FadeSlideIn(
                  delay: Duration(milliseconds: 80 + i * 55),
                  dx: 30,
                  dy: 0,
                  duration: const Duration(milliseconds: 400),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _SidebarItem(
                      item: items[i],
                      selected: i == index,
                      onTap: () {
                        Navigator.pop(context); // ferme le menu
                        context.go(items[i].path);
                      },
                    ),
                  ),
                ),
              const Spacer(),
              FadeSlideIn(
                delay: Duration(milliseconds: 120 + items.length * 55),
                child: _UserTile(beforeLogout: () => Navigator.pop(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _Nav item;
  final bool selected;
  final VoidCallback onTap;
  const _SidebarItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.gradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              item.icon,
              size: 22,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Text(
              item.label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
