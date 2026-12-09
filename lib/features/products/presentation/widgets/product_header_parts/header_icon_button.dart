part of '../product_header.dart';

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final bool isLoading;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.color,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkElevatedSurface : Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  icon,
                  size: 21,
                  color:
                      color ??
                      (isDark ? Colors.white : const Color(0xFF111827)),
                ),
        ),
      ),
    );
  }
}
