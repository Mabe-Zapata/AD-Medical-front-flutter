import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/app/app_scope.dart';
import 'package:medicalbooking_portal/app/widgets/app_header.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/http/read_only_notice.dart';
import 'package:medicalbooking_portal/shared/presentation/layout/responsive.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/info_banner.dart';

/// Header + body for the inner pages (booking, portal, login).
///
/// While the API is in read-only mode, a notice sits above the body until the next answer from the API.
class PageShell extends StatelessWidget {
  const PageShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final notice = AppScope.of(context).readOnlyNotice;
    return Scaffold(
      body: Column(
        children: [
          const Constrained(child: AppHeader()),
          ListenableBuilder(
            listenable: notice,
            builder: (context, _) {
              if (!notice.active) return const SizedBox.shrink();
              return Constrained(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: InfoBanner(
                    message: '$readOnlyNoticeTitle. $readOnlyNoticeText',
                    color: Tokens.warning,
                    icon: Icons.cloud_off_outlined,
                  ),
                ),
              );
            },
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
