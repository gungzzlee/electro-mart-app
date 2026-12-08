import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/dashboard_summary.dart';
import '../../repositories/repository_providers.dart';

final dashboardSummaryProvider =
    FutureProvider.autoDispose<DashboardSummary>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getSummary();
});
