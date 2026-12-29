import 'package:material_ui/material_ui.dart';

/// White rounded card holding the MDSPII seal and Versatec logos,
/// with the division caption beneath them.
class LogoCard extends StatelessWidget {
  const LogoCard({super.key, this.logoSize = 84});

  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2C4C).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: const Color(0xFF0F2C4C).withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/metro davao logo.png',
                height: logoSize,
                width: logoSize,
                fit: BoxFit.contain,
                semanticLabel: 'Metro Davao Supreme Pumps Industries Inc. logo',
              ),
              const SizedBox(width: 20),
              Image.asset(
                'assets/versatec logo.png',
                height: logoSize,
                width: logoSize,
                fit: BoxFit.contain,
                semanticLabel: 'Versatec logo',
              ),
            ],
          ),
          const SizedBox(height: 12),
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'MDSPII \u2022 OPERATIONS DIVISION',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.3,
                color: Color(0xFF718096),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
