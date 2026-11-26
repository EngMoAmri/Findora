import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/locations/view/findora_locations_page.dart';
import 'package:findora/features/search/view/findora_index_settings_page.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';

/// Displays paths that the indexer could not access during the last run.
class FindoraFailuresPage extends ConsumerWidget {
  const FindoraFailuresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xFF25103F), Color(0xFF150A29)],
            ),
          ),
          child: Column(
            children: <Widget>[
              FindoraHeader(
                selectedSection: FindoraHeaderSection.tools,
                onFilePressed: () => Navigator.of(context).pop(),
                onLocationsPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraLocationsPage(),
                    ),
                  );
                },
                onFailuresPressed: () {},
                onIndexSettingsPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraIndexSettingsPage(),
                    ),
                  );
                },
                onReindexPressed: controller.reindex,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
                  child: FailuresView(state: state),
                ),
              ),
              FindoraFooter(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

class FailuresView extends StatelessWidget {
  const FailuresView({required this.state, this.onBack, super.key});

  final FindoraState state;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final failures = state.indexState.accessFailures;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextButton.icon(
            key: const Key('back-to-search-control'),
            onPressed: onBack ?? () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Back to search'),
            style: TextButton.styleFrom(
              foregroundColor: FindoraColors.lavender,
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Index failures',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            failures.isEmpty
                ? 'No access failures were reported by the indexer.'
                : 'These paths could not be read during index run ${failures.first.runId}.',
            style: const TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 22),
          Expanded(
            child: failures.isEmpty
                ? const _NoFailures()
                : ListView.separated(
                    key: const Key('index-failures-list'),
                    itemCount: failures.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      return _FailureRow(failure: failures[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FailureRow extends StatelessWidget {
  const _FailureRow({required this.failure});

  final AccessFailure failure;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: FindoraColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: FindoraColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            color: FindoraColors.orangeSoft,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  failure.path,
                  key: ValueKey<String>('failure-path-${failure.path}'),
                  style: const TextStyle(
                    color: FindoraColors.cream,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  failure.message,
                  style: const TextStyle(color: FindoraColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoFailures extends StatelessWidget {
  const _NoFailures();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.check_circle_outline_rounded,
            color: FindoraColors.green,
            size: 42,
          ),
          SizedBox(height: 10),
          Text(
            'Everything indexed successfully',
            style: TextStyle(
              color: FindoraColors.cream,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
