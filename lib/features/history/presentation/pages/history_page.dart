import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/history/presentation/bloc/history_bloc.dart';

/// Admin-only audit history screen (`/api/history`).
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _searchCtrl = TextEditingController();

  static const _modules = [
    '',
    'auth',
    'users',
    'item',
    'party',
    'inward',
    'outward',
    'pi',
    'inventory',
    'employees',
    'report',
    'share',
    'backup',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: BlocBuilder<HistoryBloc, HistoryState>(
            builder: (context, state) {
              final filtered = state.filteredLogs;

              return Column(
                children: [
                  WarehouseSubPageHeader(
                    title: 'User History',
                    subtitle: state.total > state.logs.length
                        ? '${state.logs.length} of ${state.total} audit events'
                        : '${state.logs.length} audit events',
                    onOpenProfile: widget.onOpenProfile,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async =>
                          context.read<HistoryBloc>().add(const HistoryLoaded()),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          12,
                          AppSpacing.lg,
                          24,
                        ),
                        children: [
                          WarehouseSearchBar(
                            controller: _searchCtrl,
                            hintText: 'Search user, module, action or details',
                            onChanged: (q) => context
                                .read<HistoryBloc>()
                                .add(HistorySearchChanged(q)),
                            onClear: () => context
                                .read<HistoryBloc>()
                                .add(const HistorySearchChanged('')),
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: _modules.map((mod) {
                                final selected = state.moduleFilter == mod;
                                final label =
                                    mod.isEmpty ? 'All' : mod.toUpperCase();
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () => context
                                        .read<HistoryBloc>()
                                        .add(HistoryModuleChanged(mod)),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      height: 38,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? const Color(0xFFFFF1E6)
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.accentOrange
                                              : AppColors.border,
                                          width: selected ? 1.4 : 1.0,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        label,
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 11.5,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: selected
                                              ? AppColors.accentOrange
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (state.loading && state.logs.isEmpty)
                            const WarehouseListSkeleton(showActionButton: false)
                          else if (state.errorMessage != null)
                            WarehouseErrorCard(
                              title: 'Could not load audit history',
                              subtitle: state.errorMessage!,
                              onRetry: () => context
                                  .read<HistoryBloc>()
                                  .add(const HistoryLoaded()),
                            )
                          else if (filtered.isEmpty)
                            const WarehouseEmptyCard(
                              title: 'No audit records',
                              subtitle: 'No activity matches this filter.',
                            )
                          else
                            ...filtered.map(
                              (log) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: WarehouseCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${log.fullName} (@${log.username})',
                                              style: AppTypography.cardTitle,
                                            ),
                                          ),
                                          StatusPill(
                                            label: log.module.toUpperCase(),
                                            tone: StatusTone.neutral,
                                          ),
                                          const SizedBox(width: 6),
                                          StatusPill(
                                            label: log.action,
                                            tone: (log.action == 'delete' ||
                                                    log.action == 'reset')
                                                ? StatusTone.critical
                                                : (log.action == 'restore'
                                                    ? StatusTone.warning
                                                    : (log.action == 'login' ||
                                                            log.action ==
                                                                'logout' ||
                                                            log.action ==
                                                                'export' ||
                                                            log.action ==
                                                                'share'
                                                        ? StatusTone.info
                                                        : StatusTone.success)),
                                          ),
                                        ],
                                      ),
                                      if (log.refLabel.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          log.refLabel,
                                          style: AppTypography.recordId,
                                        ),
                                      ],
                                      if (log.changesSummary.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          log.changesSummary,
                                          style: AppTypography.meta,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      if (log.createdAt.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          formatDisplayDateTime(log.createdAt),
                                          style: AppTypography.meta
                                              .copyWith(fontSize: 10.5),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (state.hasMore)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: SecondaryActionButton(
                                  label: state.loadingMore
                                      ? 'Loading...'
                                      : 'Load more (${state.total - state.logs.length} left)',
                                  onPressed: state.loadingMore
                                      ? null
                                      : () => context
                                          .read<HistoryBloc>()
                                          .add(const HistoryLoadMoreRequested()),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
