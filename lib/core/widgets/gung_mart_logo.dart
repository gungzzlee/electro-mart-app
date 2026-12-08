import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/app_colors.dart';

/// Logo resmi GUNG MART Opsi A (tas belanja berpotongan huruf G + gagang cobalt).
class GungMartMark extends StatelessWidget {
  const GungMartMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final width = size * (76 / 96);
    return SvgPicture.asset(
      'assets/logo/gung-mart-logo-a.svg',
      width: width,
      height: size,
      semanticsLabel: 'Logo GUNG MART',
    );
  }
}

/// Logo lengkap GUNG MART dengan wordmark dan label opsional.
class GungMartLogo extends StatelessWidget {
  const GungMartLogo({
    super.key,
    this.markSize = 28,
    this.showAdminBadge = false,
  });

  final double markSize;
  final bool showAdminBadge;

  @override
  Widget build(BuildContext context) {
    final isCompact = markSize <= 24;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GungMartMark(size: markSize),
          SizedBox(width: isCompact ? 8 : 10),
          Text(
            'GUNG MART',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: isCompact ? 15 : 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.textPrimary,
                ),
          ),
          if (showAdminBadge) ...[
            SizedBox(width: isCompact ? 6 : 8),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 6 : 7,
                vertical: isCompact ? 2 : 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.cobaltSoft,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.cobaltBorder),
              ),
              child: Text(
                'ADMIN',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.cobalt,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      fontSize: 10,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
