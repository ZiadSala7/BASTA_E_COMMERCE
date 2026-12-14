part of '../onboarding_welcome_scene.dart';

/// One shop category circling the logo.
class _OrbitBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const _OrbitBubble({
    required this.icon,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Center(child: Icon(icon, color: color, size: size * 0.5)),
    );
  }
}

/// The app icon in a white frame.
class _LogoTile extends StatelessWidget {
  final double size;

  const _LogoTile({required this.size});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: _OnboardingWelcomeSceneState._brand.withValues(alpha: 0.35),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.07),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.asset(Assets.imagesAppLogo, fit: BoxFit.cover),
        ),
      ),
    );
  }
}
