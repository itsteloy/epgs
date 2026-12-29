import 'package:material_ui/material_ui.dart';

import '../services/epgs_repository.dart';
import '../services/in_memory_epgs_repository.dart';
import '../widgets/background_curves.dart';
import '../widgets/enter_dashboard_button.dart';
import '../widgets/logo_card.dart';
import 'dashboard_screen.dart';

/// EPGS front page: logo card, title block, portal badge, and the
/// Enter Dashboard call to action pinned toward the bottom.
class FrontPage extends StatelessWidget {
  const FrontPage({super.key, this.repository});

  /// Data source for the dashboard. Defaults to an empty in-memory
  /// repository (tests/preview); production passes the Firestore one.
  final EpgsRepository? repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFFFFFFF),
                  Color(0xFFEFF6FD),
                ],
              ),
            ),
          ),
          const CustomPaint(painter: BackgroundCurvesPainter()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableHeight = constraints.maxHeight;
                    // Shrink gaps (and, on short screens, type/logos) proportionally
                    // so the fixed elements always fit without scrolling.
                    final gapScale = (availableHeight / 844).clamp(0.5, 1.0);
                    final compact = availableHeight < 640;
                    // Title scales down slightly on narrow phones.
                    final titleSize =
                        ((constraints.maxWidth * 0.115).clamp(30.0, 42.0)) *
                        (compact ? 0.88 : 1.0);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          SizedBox(height: availableHeight * 0.10 * gapScale),
                          LogoCard(logoSize: compact ? 62 : 84),
                          SizedBox(height: availableHeight * 0.055 * gapScale),
                          Text(
                            'Employee\nPerformance\nSystem',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w800,
                              height: 1.12,
                              letterSpacing: -0.5,
                              color: const Color(0xFF102E4E),
                            ),
                          ),
                          SizedBox(height: availableHeight * 0.028 * gapScale),
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'DAILY DESIGNATION & GRADING',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.8,
                                color: Color(0xFF2F6DB3),
                              ),
                            ),
                          ),
                          SizedBox(height: availableHeight * 0.035 * gapScale),
                          const _PortalBadge(),
                          const Expanded(child: SizedBox.shrink()),
                          EnterDashboardButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DashboardScreen(
                                    repository:
                                        repository ?? InMemoryEpgsRepository(),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Tap to view today\'s workforce assignments and grading logs',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF7A8799),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortalBadge extends StatelessWidget {
  const _PortalBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2C4C).withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF9DBEE0),
                shape: BoxShape.circle,
              ),
              child: SizedBox(width: 8, height: 8),
            ),
            SizedBox(width: 8),
            Text(
              'Operations Head Portal',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF3A4A5E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
