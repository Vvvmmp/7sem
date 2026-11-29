import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

class _Variant5 extends Curve {
  const _Variant5();

  @override
  double transformInternal(double t) => 1 - (t - 1) * (t - 1) * (t - 1) * (t - 1);
}

class FeedBottomBar extends StatefulWidget {
  const FeedBottomBar({super.key});

  @override
  State<FeedBottomBar> createState() => _FeedBottomBarState();
}

class _FeedBottomBarState extends State<FeedBottomBar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  bool _open = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _step(int i, Widget child) => ScaleTransition(
    scale: _c.drive(CurveTween(curve: Interval(i * 0.12, i * 0.12 + 0.4, curve: Curves.easeOutBack))),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: const [BoxShadow(color: AppColors.shadowColor, blurRadius: 12, offset: Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _step(0, const _NavIcon(Icons.home_filled, active: true)),
                  _step(1, const _NavIcon(Icons.search)),
                  _step(
                    2,
                    GestureDetector(
                      key: const Key('bottomBarDeviceButton'),
                      onTap: () => Navigator.pushNamed(context, '/device'),
                      child: const _NavIcon(Icons.camera_alt_outlined),
                    ),
                  ),
                  _step(3, const _NavIcon(Icons.people_outline)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          _step(
            4,
            GestureDetector(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: const _Variant5(),
                onEnd: () =>
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(_open ? 'Create menu opened' : 'Create menu closed'))),
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: _open ? AppColors.accentTealDark : AppColors.accentTeal,
                  borderRadius: BorderRadius.circular(_open ? 18 : 33),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentTealDark.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: AnimatedRotation(
                    turns: _open ? 0.125 : 0,
                    duration: const Duration(milliseconds: 600),
                    child: const Icon(Icons.add, color: Colors.white, size: 30),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon(this.icon, {this.active = false});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 26, color: active ? AppColors.textPrimary : AppColors.textSecondary),
          if (active)
            Positioned(
              bottom: -9,
              child: Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.accentTeal),
              ),
            ),
        ],
      ),
    );
  }
}
