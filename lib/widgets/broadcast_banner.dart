import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/shell_controller.dart';
import '../core/theme.dart';
import '../providers.dart';

class BroadcastBannerHost extends ConsumerStatefulWidget {
  const BroadcastBannerHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BroadcastBannerHost> createState() =>
      _BroadcastBannerHostState();
}

class _BroadcastBannerHostState extends ConsumerState<BroadcastBannerHost>
    with SingleTickerProviderStateMixin {
  RealtimeChannel? _channel;
  Timer? _hideTimer;
  String? _subscribedUserId;

  String? _title;
  String? _body;
  String? _category;
  bool _visible = false;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1.15),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) _subscribe(userId);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _unsubscribe();
    _controller.dispose();
    super.dispose();
  }

  void _subscribe(String userId) {
    if (_subscribedUserId == userId && _channel != null) return;
    _unsubscribe();
    _subscribedUserId = userId;

    final client = Supabase.instance.client;
    _channel = client
        .channel('broadcast-banner-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'broadcasts',
          callback: (payload) => _onBroadcast(payload.newRecord),
        )
        .subscribe();
  }

  void _unsubscribe() {
    final channel = _channel;
    if (channel != null) {
      Supabase.instance.client.removeChannel(channel);
      _channel = null;
    }
    _subscribedUserId = null;
  }

  void _onBroadcast(Map<String, dynamic> record) {
    if (!mounted) return;
    final title = record['title'] as String?;
    if (title == null) return;

    setState(() {
      _title = title;
      _body = record['body'] as String? ?? '';
      _category = null;
      _visible = true;
    });

    _controller.forward(from: 0);
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 6), _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (!mounted) return;
    _controller.reverse().then((_) {
      if (mounted) setState(() => _visible = false);
    });
  }

  void _open() {
    _hide();
    Navigator.of(context, rootNavigator: true)
        .popUntil((route) => route.isFirst);
    ShellController.openNotifications();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      final userId = next.value?.session?.user.id;
      if (userId != null) {
        _subscribe(userId);
      } else if (previous?.value?.session != null) {
        _unsubscribe();
      }
    });

    return Stack(
      children: [
        widget.child,
        if (_visible)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 14,
            right: 14,
            child: SlideTransition(
              position: _slide,
              child: FadeTransition(
                opacity: _fade,
                child: _BannerCard(
                  title: _title ?? '',
                  body: _body ?? '',
                  category: _category,
                  onTap: _open,
                  onClose: _hide,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.title,
    required this.body,
    required this.category,
    required this.onTap,
    required this.onClose,
  });

  final String title;
  final String body;
  final String? category;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.32),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YENİ İHBAR',
                      style: TextStyle(
                        color: Color(0xFFB9F5D8),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD8F7E8),
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Color(0xFFD8F7E8),
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
