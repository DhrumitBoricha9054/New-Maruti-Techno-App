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
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';
import 'package:flutter_application_1/features/users/presentation/bloc/users_bloc.dart';

/// Admin user & RBAC pageAccess management screen (`/api/users`).
class UsersPage extends StatefulWidget {
  const UsersPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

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
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: PrimaryActionButton(
          expanded: false,
          height: 50,
          icon: LucideGlyph.plus,
          label: 'Add User',
          onPressed: () => _showUserFormSheet(context),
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
                WarehouseSubPageHeader(
                  title: 'Users & access',
                  subtitle: '${state.users.length} accounts · RBAC control',
                  onOpenProfile: widget.onOpenProfile,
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
        var obscurePassword = true;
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
                            obscureText: obscurePassword,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              hintText: 'Password (min 6 chars)',
                              suffixIcon: IconButton(
                                tooltip: obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setModalState(
                                  () => obscurePassword = !obscurePassword,
                                ),
                                icon: AppLucideIcon(
                                  obscurePassword
                                      ? LucideGlyph.eye
                                      : LucideGlyph.eyeOff,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        WarehouseSearchableDropdown<String>(
                          value: role,
                          hintText: 'Select Role',
                          sheetTitle: 'User Role',
                          searchHint: 'Search role...',
                          icon: LucideGlyph.shieldCheck,
                          allowClear: false,
                          options: const [
                            SearchableDropdownOption(
                              value: 'admin',
                              label: 'Admin',
                            ),
                            SearchableDropdownOption(
                              value: 'operator',
                              label: 'Operator',
                            ),
                            SearchableDropdownOption(
                              value: 'viewer',
                              label: 'Viewer',
                            ),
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
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Page Access',
                                      style: AppTypography.fieldLabel,
                                    ),
                                  ),
                                  if (role != 'admin') ...[
                                    GestureDetector(
                                      onTap: () => setModalState(() {
                                        selectedPages
                                          ..clear()
                                          ..addAll(
                                            allPages.where(
                                              (p) =>
                                                  p != PageAccessKey.users &&
                                                  p != PageAccessKey.history,
                                            ),
                                          );
                                      }),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: Text(
                                          'Select all',
                                          style: AppTypography.badge.copyWith(
                                            fontSize: 10.5,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => setModalState(() {
                                        selectedPages
                                          ..clear()
                                          ..addAll(const [
                                            PageAccessKey.dashboard,
                                            PageAccessKey.inward,
                                            PageAccessKey.outward,
                                            PageAccessKey.item,
                                          ]);
                                      }),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: Text(
                                          'Default',
                                          style: AppTypography.badge.copyWith(
                                            fontSize: 10.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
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
                                  final label = switch (p) {
                                    PageAccessKey.dashboard => 'Dashboard',
                                    PageAccessKey.inward => 'Inward',
                                    PageAccessKey.outward => 'Outward',
                                    PageAccessKey.pi => 'Purchase (PI)',
                                    PageAccessKey.inventory => 'Inventory',
                                    PageAccessKey.employees => 'Employees',
                                    PageAccessKey.item => 'Items',
                                    PageAccessKey.customer => 'Parties',
                                    PageAccessKey.report => 'Reports',
                                    PageAccessKey.users => 'Users',
                                    PageAccessKey.history => 'User History',
                                    _ => p,
                                  };
                                  return GestureDetector(
                                    onTap: role == 'admin'
                                        ? null
                                        : () {
                                            setModalState(() {
                                              if (selected) {
                                                selectedPages.remove(p);
                                              } else {
                                                selectedPages.add(p);
                                              }
                                            });
                                          },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? const Color(0xFFFFF1E6)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.accentOrange
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AppLucideIcon(
                                            selected
                                                ? LucideGlyph.checkCircle2
                                                : LucideGlyph.plus,
                                            size: 13.5,
                                            color: selected
                                                ? AppColors.accentOrange
                                                : AppColors.textTertiary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            label,
                                            style: AppTypography.badge.copyWith(
                                              fontSize: 11.5,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: selected
                                                  ? AppColors.accentOrange
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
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
