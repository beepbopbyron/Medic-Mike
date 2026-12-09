import 'package:flutter/material.dart';

import 'app_theme.dart';

enum AppNotificationLevel { information, warning, critical }

class AppNotification {
  const AppNotification({
    required this.title,
    required this.message,
    this.level = AppNotificationLevel.information,
    this.interventionIcon,
    this.dedupeKey,
    this.onAcknowledged,
  });

  final String title;
  final String message;
  final AppNotificationLevel level;
  final IconData? interventionIcon;
  final String? dedupeKey;
  final VoidCallback? onAcknowledged;
}

final appNotificationNavigatorKey = GlobalKey<NavigatorState>();

class AppNotificationController {
  AppNotificationController(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;
  final List<AppNotification> _pending = [];
  bool _presenting = false;

  AppNotification? get current => _pending.isEmpty ? null : _pending.first;
  int get pendingCount => _pending.length;

  void show(AppNotification notification) {
    final dedupeKey = notification.dedupeKey;
    if (dedupeKey != null && _pending.any((item) => item.dedupeKey == dedupeKey)) {
      return;
    }
    _pending.add(notification);
    _presentNext();
  }

  void acknowledgeCurrent(BuildContext context) {
    if (_pending.isEmpty) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _presentNext() {
    if (_presenting || _pending.isEmpty) return;
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _presentNext());
      return;
    }

    _presenting = true;
    final notification = _pending.first;
    navigator
        .push<void>(
          DialogRoute<void>(
            context: navigator.context,
            barrierDismissible: false,
            barrierColor: const Color(0x99000000),
            builder: (context) => _BlockingNotification(
              notification: notification,
              pendingCount: pendingCount,
              onAcknowledge: () => acknowledgeCurrent(context),
            ),
          ),
        )
        .whenComplete(() {
          if (_pending.isNotEmpty && identical(_pending.first, notification)) {
            _pending.removeAt(0);
            notification.onAcknowledged?.call();
          }
          _presenting = false;
          _presentNext();
        });
  }
}

final appNotificationController = AppNotificationController(appNotificationNavigatorKey);

class _BlockingNotification extends StatefulWidget {
  const _BlockingNotification({
    required this.notification,
    required this.pendingCount,
    required this.onAcknowledge,
  });

  final AppNotification notification;
  final int pendingCount;
  final VoidCallback onAcknowledge;

  @override
  State<_BlockingNotification> createState() => _BlockingNotificationState();
}

class _BlockingNotificationState extends State<_BlockingNotification> {
  bool _allowPop = false;

  void _acknowledge() {
    if (_allowPop) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAcknowledge();
    });
  }

  @override
  Widget build(BuildContext context) {
    final (Color accent, Color background) = switch (widget.notification.level) {
      AppNotificationLevel.information => (MedicMikeColors.blue, const Color(0xFFEAF2FF)),
      AppNotificationLevel.warning => (MedicMikeColors.deepBlue, const Color(0xFFFFF2D3)),
      AppNotificationLevel.critical => (const Color(0xFFB3261E), const Color(0xFFFFE9E7)),
    };

    return PopScope<void>(
      canPop: _allowPop,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
              child: Material(
                color: background,
                elevation: 18,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 8, color: accent),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.notification.title,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 30,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  widget.notification.interventionIcon ?? Icons.medical_services_outlined,
                                  color: accent,
                                  size: 30,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    widget.notification.message,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          color: accent,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            if (widget.pendingCount > 1) ...[
                              const SizedBox(height: 14),
                              Text(
                                '${widget.pendingCount - 1} more notification${widget.pendingCount == 2 ? '' : 's'} waiting',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
                              ),
                            ],
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _acknowledge,
                                child: const Text('OK'),
                              ),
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
        ),
      ),
    );
  }
}
