import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';
import 'package:flutter_application_1/features/users/presentation/bloc/users_bloc.dart';

/// Admin user & RBAC pageAccess management screen (`/api/users`).
class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          onPressed: () => _showUserFormSheet(context),
          icon: const AppLucideIcon(LucideGlyph.plus, size: 18, color: Colors.white),
          label: Text(
            'Add User',
            style: AppTypography.button.copyWith(color: Colors.white),
          ),
        ),
        body: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: MultiBlocListener(
        listeners: [
          BlocListener<UsersBloc, UsersState>(
            listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
            listener: (context, state) {
              if (state.bannerTitle != null) {
                showWarehouseSuccessBanner(
                  context,
                  title: state.bannerTitle!,
                  subtitle: 'User permissions synced',
                );
              }
            },
          ),
          BlocListener<UsersBloc, UsersState>(
            listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
            listener: (context, state) {
              if (state.errorMessage != null) {
                showWarehouseAlertBanner(
                  context,
                  title: 'User Management Error',
                  subtitle: state.errorMessage!,
                );
              }
            },
          ),
        ],
        child: BlocBuilder<UsersBloc, UsersState>(
          builder: (context, state) {
            final filtered = state.filteredUsers;

            return Column(
              children: [
                WarehouseDarkAppBar(
                  padding: const EdgeInsets.fromLTRB(12, 12, 20, 20),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Users & access', style: AppTypography.screenTitle),
                            Text(
                              '${state.users.length} accounts · RBAC control',
                              style: AppTypography.appBarSubtitle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      context.read<UsersBloc>().add(const UsersLoaded());
                    },
                    child: ListView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        12,
                        AppSpacing.lg,
                        100,
                      ),
                      children: [
                        WarehouseSearchBar(
                          controller: _searchController,
                          hintText: 'Search username or full name',
                          onChanged: (q) => context
                              .read<UsersBloc>()
                              .add(UsersSearchChanged(q)),
                          onClear: () => context
                              .read<UsersBloc>()
                              .add(const UsersSearchChanged('')),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SegmentedFilterBar<UsersRoleFilter>(
                          selected: state.roleFilter,
                          onSelected: (f) => context
                              .read<UsersBloc>()
                              .add(UsersRoleFilterChanged(f)),
                          items: const [
                            FilterSegmentItem(
                                value: UsersRoleFilter.all, label: 'All'),
                            FilterSegmentItem(
                                value: UsersRoleFilter.admin, label: 'Admin'),
                            FilterSegmentItem(
                                value: UsersRoleFilter.operator,
                                label: 'Operator'),
                            FilterSegmentItem(
                                value: UsersRoleFilter.viewer, label: 'Viewer'),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (state.status == UsersLoadStatus.loading &&
                            state.users.isEmpty)
                          const WarehouseListSkeleton(showActionButton: false)
                        else if (state.status == UsersLoadStatus.failure)
                          WarehouseErrorCard(
                            title: 'Could not load users',
                            subtitle:
                                state.errorMessage ?? 'Check your permissions.',
                            onRetry: () =>
                                context.read<UsersBloc>().add(const UsersLoaded()),
                          )
                        else if (filtered.isEmpty)
                          WarehouseEmptyCard(
                            title: 'No users found',
                            subtitle: 'Try another filter or search.',
                            actionLabel: 'Clear filters',
                            onAction: () {
                              _searchController.clear();
                              context.read<UsersBloc>()
                                ..add(const UsersSearchChanged(''))
                                ..add(const UsersRoleFilterChanged(
                                    UsersRoleFilter.all));
                            },
                          )
                        else
                          ...filtered.map(
                            (user) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: WarehouseCard(
                                onTap: () => _openUserActions(user),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: user.isActive
                                                ? AppColors.primaryTint
                                                : AppColors.neutralTint,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: AppLucideIcon(
                                            LucideGlyph.user,
                                            size: 20,
                                            color: user.isActive
                                                ? AppColors.primary
                                                : AppColors.neutral,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                user.fullName,
                                                style: AppTypography.cardTitle,
                                              ),
                                              Text(
                                                '@${user.username} · ${user.role} · ${UserPlatform.label(user.platform)}',
                                                style: AppTypography.meta,
                                              ),
                                            ],
                                          ),
                                        ),
                                        StatusPill(
                                          label: user.isActive
                                              ? 'Active'
                                              : 'Inactive',
                                          tone: user.isActive
                                              ? StatusTone.success
                                              : StatusTone.neutral,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: user.pageAccess
                                          .map(
                                            (p) => Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.background,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                p,
                                                style: AppTypography.meta,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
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
    ),
  );
  }

  void _openUserActions(AppUser user) {
    final usersBloc = context.read<UsersBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WarehouseSheetHeader(
              title: user.fullName,
              subtitle: '@${user.username} · ${user.role}',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            const SizedBox(height: 16),
            PrimaryActionButton(
              label: 'Edit Role & Page Access',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _showUserFormSheet(context, existing: user);
              },
            ),
            const SizedBox(height: 10),
            SecondaryActionButton(
              label: user.isActive ? 'Deactivate User' : 'Activate User',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                usersBloc.add(
                  UserStatusToggled(
                    id: user.id,
                    isActive: !user.isActive,
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            SecondaryActionButton(
              label: 'Reset Password',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _showResetPasswordDialog(user);
              },
            ),
            const SizedBox(height: 10),
            SecondaryActionButton(
              label: 'Delete User',
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                final ok = await showWarehouseConfirmDialog(
                  context,
                  title: 'Delete @${user.username}?',
                  subtitle: 'Cannot delete yourself or last remaining admin.',
                  confirmLabel: 'Delete',
                );
                if (ok && mounted) {
                  usersBloc.add(UserDeleted(user.id));
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showResetPasswordDialog(AppUser user) async {
    final usersBloc = context.read<UsersBloc>();
    final passCtrl = TextEditingController();
    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () => passCtrl.text.isNotEmpty,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: 'Reset Password',
                subtitle: '@${user.username}',
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  hintText: 'New password (min 6 chars)',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SecondaryActionButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.of(sheetContext).maybePop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryActionButton(
                      label: 'Update Password',
                      onPressed: () {
                        usersBloc.add(
                          UserPasswordReset(
                            id: user.id,
                            password: passCtrl.text,
                          ),
                        );
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showUserFormSheet(
    BuildContext context, {
    AppUser? existing,
  }) async {
    final usersBloc = context.read<UsersBloc>();
    final usernameCtrl = TextEditingController(text: existing?.username ?? '');
    final fullNameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final passwordCtrl = TextEditingController();
    String role = existing?.role ?? 'operator';
    String platform = existing?.platform ?? UserPlatform.both;
    bool isActive = existing?.isActive ?? true;
    const allPages = [
      PageAccessKey.dashboard,
      PageAccessKey.inward,
      PageAccessKey.outward,
      PageAccessKey.pi,
      PageAccessKey.inventory,
      PageAccessKey.employees,
      PageAccessKey.item,
      PageAccessKey.customer,
      PageAccessKey.report,
      PageAccessKey.users,
      PageAccessKey.history,
    ];
    final selectedPages = <String>{
      if (existing != null)
        ...existing.pageAccess
      else ...[
        PageAccessKey.dashboard,
        PageAccessKey.inward,
        PageAccessKey.outward,
        PageAccessKey.pi,
        PageAccessKey.inventory,
        PageAccessKey.employees,
        PageAccessKey.item,
        PageAccessKey.customer,
        PageAccessKey.report,
      ],
    };
    final initialUsername = usernameCtrl.text;
    final initialFullName = fullNameCtrl.text;
    final initialRole = role;
    final initialPlatform = platform;
    final initialPages = Set<String>.from(selectedPages);

    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () =>
          usernameCtrl.text != initialUsername ||
          fullNameCtrl.text != initialFullName ||
          passwordCtrl.text.isNotEmpty ||
          role != initialRole ||
          platform != initialPlatform ||
          selectedPages.length != initialPages.length ||
          !selectedPages.containsAll(initialPages),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarehouseSheetHeader(
                    title: existing == null ? 'Create User' : 'Edit User',
                    onClose: () => Navigator.of(sheetContext).maybePop(),
                  ),
                  const SizedBox(height: 12),
                        if (existing == null) ...[
                          TextField(
                            controller: usernameCtrl,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              hintText: 'Username (e.g. rajesh.p)',
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: fullNameCtrl,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            hintText: 'Full name',
                          ),
                        ),
                        if (existing == null) ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: passwordCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              hintText: 'Password (min 6 chars)',
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: role,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(
                                value: 'operator', child: Text('Operator')),
                            DropdownMenuItem(
                                value: 'viewer', child: Text('Viewer')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setModalState(() {
                              role = v;
                              if (v == 'admin') {
                                selectedPages.addAll(allPages);
                              } else {
                                selectedPages.remove(PageAccessKey.users);
                                selectedPages.remove(PageAccessKey.history);
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        Text('Platform Access', style: AppTypography.fieldLabel),
                        const SizedBox(height: 8),
                        SegmentedFilterBar<String>(
                          selected: platform,
                          onSelected: (p) => setModalState(() => platform = p),
                          items: const [
                            FilterSegmentItem(
                              value: UserPlatform.both,
                              label: 'Both',
                            ),
                            FilterSegmentItem(
                              value: UserPlatform.mobile,
                              label: 'Mobile',
                            ),
                            FilterSegmentItem(
                              value: UserPlatform.web,
                              label: 'Web',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('Page Access', style: AppTypography.fieldLabel),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: allPages
                              .where(
                                (p) =>
                                    role == 'admin' ||
                                    (p != PageAccessKey.users &&
                                        p != PageAccessKey.history),
                              )
                              .map((p) {
                            final selected = role == 'admin' ||
                                selectedPages.contains(p);
                            return FilterChip(
                              label: Text(p),
                              selected: selected,
                              selectedColor: AppColors.primaryTint,
                              checkmarkColor: AppColors.primary,
                              onSelected: role == 'admin'
                                  ? null
                                  : (val) {
                                      setModalState(() {
                                        if (val) {
                                          selectedPages.add(p);
                                        } else {
                                          selectedPages.remove(p);
                                        }
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryActionButton(
                                label: 'Cancel',
                                onPressed: () =>
                                    Navigator.of(sheetContext).maybePop(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PrimaryActionButton(
                                label: existing == null ? 'Create' : 'Save',
                                onPressed: () {
                                  final pagesToSubmit = role == 'admin'
                                      ? allPages
                                      : selectedPages
                                          .where(
                                            (p) =>
                                                p != PageAccessKey.users &&
                                                p != PageAccessKey.history,
                                          )
                                          .toList();
                                  if (existing == null) {
                                    usersBloc.add(
                                      UserCreated(
                                        username: usernameCtrl.text,
                                        fullName: fullNameCtrl.text,
                                        password: passwordCtrl.text,
                                        role: role,
                                        platform: platform,
                                        isActive: isActive,
                                        pageAccess: pagesToSubmit,
                                      ),
                                    );
                                  } else {
                                    usersBloc.add(
                                      UserUpdated(
                                        id: existing.id,
                                        fullName: fullNameCtrl.text,
                                        role: role,
                                        platform: platform,
                                        isActive: isActive,
                                        pageAccess: pagesToSubmit,
                                      ),
                                    );
                                  }
                                  Navigator.of(sheetContext).pop();
                                },
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
