import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/data/reports_repository.dart';
import '../../core/models/app_notification.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/state_cards.dart';
import 'widgets/empty_notifications.dart';
import 'widgets/notification_tile.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../core/services/reports_proxy.dart';
import '../../core/state/notifications_watcher.dart';

/// Écran « Notifications » (Figma : « Notifications » et « État vide - Notifications »).
///
/// Deux groupes : « Aujourd'hui » (moins de 24 h) puis « Plus tôt ». Marges
/// 16 / 8, espace de 10. Le bouton ✓✓ en haut à droite marque tout comme lu.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, ReportsRepository? repository})
      : repository = repository ?? const ReportsRepositoryProxy();

  final ReportsRepository repository;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<AppNotification> _items = const [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
    NotificationsWatcher.unreadCount.addListener(_onLiveChange);
  }

  @override
  void dispose() {
    NotificationsWatcher.unreadCount.removeListener(_onLiveChange);
    super.dispose();
  }

  void _onLiveChange() => _load(silent: true);

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }
    try {
      final items = await widget.repository.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (!silent) _hasError = true;
        _isLoading = false;
      });
    }
  }

  /// Toucher une notification la marque comme lue.
  void _markRead(AppNotification n) {
    if (n.isRead) return;
    setState(() {
      _items = [for (final i in _items) if (i.id == n.id) i.copyWith(isRead: true) else i];
    });
    widget.repository.markNotificationsRead(id: n.id);
  }

  void _markAllRead() {
    setState(() => _items = [for (final i in _items) i.copyWith(isRead: true)]);
    widget.repository.markNotificationsRead();
    CityToast.show(context, 'Tout marqué comme lu ✓', icon: Symbols.done_all_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final overlay = (context.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: c.background);

    final isEmpty = !_isLoading && !_hasError && _items.isEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: FxBackdrop(preset: FxPreset.notifications, child: SafeArea(
          child: Column(
            children: [
              CityAppBar(
                title: 'Notifications',
                iconColor: c.text,
                // Pas de bouton ✓✓ quand il n'y a rien à marquer (état vide de Figma).
                trailingIcon: (isEmpty || _isLoading || _hasError) ? null : Symbols.done_all_rounded,
                trailingLabel: 'Tout marquer comme lu',
                onTrailingTap: _markAllRead,
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        )),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Align(alignment: Alignment.topCenter, child: SkeletonCard()),
      );
    }
    if (_hasError) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Align(alignment: Alignment.topCenter, child: ErrorStateCard(onRetry: _load)),
      );
    }
    if (_items.isEmpty) return const EmptyNotifications();

    // « Aujourd'hui » : moins de 24 h ; le reste est « Plus tôt ».
    final now = DateTime.now();
    final today = _items.where((n) => now.difference(n.createdAt).inHours < 24).toList();
    final earlier = _items.where((n) => now.difference(n.createdAt).inHours >= 24).toList();

    return RefreshIndicator(
      color: context.colors.primary,
      backgroundColor: context.colors.surface,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        children: [
          if (today.isNotEmpty) ..._section('Aujourd’hui', today),
          if (earlier.isNotEmpty) ..._section('Plus tôt', earlier),
        ],
      ),
    );
  }

  /// Titre de groupe (padding 8 / 0 / 2) suivi de ses cartes, espacées de 10.
  List<Widget> _section(String title, List<AppNotification> items) {
    final c = context.colors;

    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Text(title, style: AppText.captionStrong(c.caption)),
      ),
      for (final n in items) ...[
        const SizedBox(height: 10),
        Reveal(
          key: ValueKey('reveal-${n.id}'),
          delay: Reveal.stagger(items.indexOf(n)),
          child: Dismissible(
          key: ValueKey('dismiss-${n.id}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: context.colors.urgent,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(Symbols.delete_rounded, color: context.colors.onPrimary),
          ),
          onDismissed: (_) {
            widget.repository.deleteNotification(n.id);
            setState(() => _items = _items.where((e) => e.id != n.id).toList());
          },
          child: NotificationTile(
          key: ValueKey(n.id),
          notification: n,
          onTap: () => _markRead(n),
        ))),
      ],
    ];
  }
}
