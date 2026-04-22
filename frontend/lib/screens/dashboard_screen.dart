import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/application_model.dart';
import '../providers/application_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/application_form.dart';
import '../widgets/application_list.dart';

enum DashboardRoute { overview, applyNow, applications }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardRoute _currentRoute = DashboardRoute.overview;
  bool _didLoadOverviewData = false;
  int _searchFocusRequestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didLoadOverviewData) return;
      _didLoadOverviewData = true;
      context.read<ApplicationProvider>().fetchApplications();
    });
  }

  String _titleForRoute(ApplicationProvider provider) {
    switch (_currentRoute) {
      case DashboardRoute.overview:
        return 'Dashboard';
      case DashboardRoute.applyNow:
        return 'Application Form';
      case DashboardRoute.applications:
        return provider.isViewingForm ? 'Manage Application' : 'Applications';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExtended = MediaQuery.of(context).size.width > 900;
    final applicationProvider = context.watch<ApplicationProvider>();
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(isExtended),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _titleForRoute(applicationProvider),
                              style: GoogleFonts.outfit(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                              ),
                            ),
                            if (_currentRoute == DashboardRoute.overview) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Welcome back, ${authProvider.userName.isNotEmpty ? authProvider.userName : 'User'}! 👋',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _buildHeaderActions(authProvider),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 0),
                    child: _buildCurrentView(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActions(AuthProvider authProvider) {
    final name = authProvider.userName.isNotEmpty ? authProvider.userName : 'User';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) => IconButton(
            onPressed: () => themeProvider.toggleTheme(),
            icon: Icon(themeProvider.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
            tooltip: 'Switch Theme',
          ),
        ),
        const SizedBox(width: 8),
        CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFE9E7FF),
          child: Text(
            initial,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4F46E5),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              authProvider.userRole.toLowerCase() == 'admin' ? 'Admin' : 'User',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
        Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade700),
      ],
    );
  }

  Widget _buildSidebar(bool isExtended) {
    final applicationProvider = context.read<ApplicationProvider>();

    return Container(
      width: isExtended ? 240 : 80,
      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF111827) : (Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.hexagon_rounded,
                size: 34,
                color: Theme.of(context).colorScheme.primary,
              ),
              if (isExtended) ...[
                const SizedBox(width: 12),
                Text(
                  'FORMEX',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 40),
          _SidebarItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Dashboard',
            isSelected: _currentRoute == DashboardRoute.overview,
            isExtended: isExtended,
            onTap: () => setState(() => _currentRoute = DashboardRoute.overview),
          ),
          _SidebarItem(
            icon: Icons.edit_note_outlined,
            activeIcon: Icons.edit_note_rounded,
            label: 'Apply Now',
            isSelected: _currentRoute == DashboardRoute.applyNow,
            isExtended: isExtended,
            onTap: () {
              applicationProvider.startNewApplication(
                saveApplicationState: _currentRoute == DashboardRoute.applications,
              );
              setState(() => _currentRoute = DashboardRoute.applyNow);
            },
          ),
          _SidebarItem(
            icon: Icons.list_alt_outlined,
            activeIcon: Icons.list_alt_rounded,
            label: 'Applications',
            isSelected: _currentRoute == DashboardRoute.applications,
            isExtended: isExtended,
            onTap: () {
              applicationProvider.restoreApplicationEditState();
              setState(() => _currentRoute = DashboardRoute.applications);
            },
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _SidebarItem(
              icon: Icons.logout_rounded,
              label: 'Logout',
              isExtended: isExtended,
              color: Colors.red.shade400,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Logout'),
                    content: const Text('Are you sure you want to log out of your dashboard?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          context.read<ApplicationProvider>().resetTransientState();
                          await context.read<AuthProvider>().logout();
                          if (!mounted) return;
                          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                        },
                        child: const Text('Logout', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildCurrentView() {
    final applicationProvider = context.watch<ApplicationProvider>();

    switch (_currentRoute) {
      case DashboardRoute.overview:
        return _buildOverview();
      case DashboardRoute.applyNow:
        return const ApplicationForm(
          key: ValueKey('apply-now-form'),
          useApplyFormState: true,
        );
      case DashboardRoute.applications:
        return IndexedStack(
          index: applicationProvider.isViewingForm ? 1 : 0,
          children: [
            ApplicationList(
              onEditRequested: () {},
              searchFocusRequestId: _searchFocusRequestId,
            ),
            applicationProvider.isViewingForm
                ? ApplicationForm(
                    key: ValueKey(
                      'applications-form-${applicationProvider.editingApplication?.id ?? 'none'}-${applicationProvider.isReadOnly ? 'read' : 'edit'}',
                    ),
                    useApplyFormState: false,
                    initialReadOnly: applicationProvider.isReadOnly,
                    onCancel: applicationProvider.clearEditState,
                  )
                : const SizedBox.shrink(),
          ],
        );
    }
  }

  Widget _buildOverview() {
    return Consumer2<AuthProvider, ApplicationProvider>(
      builder: (context, authProvider, applicationProvider, child) {
        final now = DateTime.now();
        final formattedDate = DateFormat('d MMMM, yyyy').format(now);
        final formattedDay = DateFormat('EEEE').format(now);
        final totalApplications = applicationProvider.applications.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(
              name: authProvider.userName.isNotEmpty ? authProvider.userName : 'User',
              email: authProvider.userEmail.isNotEmpty ? authProvider.userEmail : 'No email available',
              role: authProvider.userRole,
              dateText: formattedDate,
              dayText: formattedDay,
            ),
            const SizedBox(height: 20),
            _buildTotalApplicationsCard(totalApplications),
            const SizedBox(height: 20),
            _buildQuickActionsPanel(),
            const SizedBox(height: 28),
            Center(
              child: Text(
                '© 2026 Formex. All rights reserved.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildWelcomeCard({
    required String name,
    required String email,
    required String role,
    required String dateText,
    required String dayText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF7F4FF),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: isDark ? null : Border.all(color: Colors.grey.shade200),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 20,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE3DEFF),
                  child: Icon(
                    Icons.person_rounded,
                    size: 36,
                    color: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isDark ? const Color(0xFFF1F5F9) : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE9E2FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.calendar_today_rounded,
                  color: isDark ? const Color(0xFF818CF8) : const Color(0xFF7C3AED),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today is',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateText,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? const Color(0xFFF1F5F9) : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dayText,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalApplicationsCard(int totalApplications) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: isDark ? null : Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE8F2FF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.people_alt_outlined,
                color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D7AF0),
                size: 30,
              ),
            ),
            const SizedBox(width: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  totalApplications.toString(),
                  style: GoogleFonts.outfit(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    color: isDark ? const Color(0xFFF1F5F9) : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Total Applications',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'All time',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsPanel() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final actions = [
      _QuickActionButton(
        icon: Icons.add_circle_outline_rounded,
        label: 'Create Application',
        color: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.15),
        onTap: () {
          final applicationProvider = context.read<ApplicationProvider>();
          applicationProvider.startNewApplication(
            saveApplicationState: _currentRoute == DashboardRoute.applications,
          );
          setState(() => _currentRoute = DashboardRoute.applyNow);
        },
      ),
      _QuickActionButton(
        icon: Icons.list_alt_rounded,
        label: 'View Applications',
        color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        backgroundColor: const Color(0xFF3B82F6).withOpacity(0.15),
        onTap: () => setState(() => _currentRoute = DashboardRoute.applications),
      ),
      _QuickActionButton(
        icon: Icons.search_rounded,
        label: 'Search Applications',
        color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
        backgroundColor: const Color(0xFF22C55E).withOpacity(0.15),
        onTap: () {
          setState(() {
            _currentRoute = DashboardRoute.applications;
            _searchFocusRequestId++;
          });
        },
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: isDark ? null : Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFF1F5F9) : null,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: actions[0]),
              const SizedBox(width: 16),
              Expanded(child: actions[1]),
              const SizedBox(width: 16),
              Expanded(child: actions[2]),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.onTap,
  });

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        scale: _isHovered ? 1.02 : 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(_isHovered ? 0.08 : 0.00),
                    blurRadius: _isHovered ? 18 : 0,
                    offset: Offset(0, _isHovered ? 8 : 0),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFFF1F5F9) : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool isSelected;
  final bool isExtended;
  final VoidCallback onTap;
  final Color? color;

  const _SidebarItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.isSelected = false,
    required this.isExtended,
    required this.onTap,
    this.color,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = widget.color ?? theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: widget.isExtended ? 16 : 0,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? (theme.brightness == Brightness.dark ? const Color(0xFF1E293B) : primaryColor.withOpacity(0.10))
                  : (_isHovered ? (theme.brightness == Brightness.dark ? const Color(0xFF334155) : theme.dividerColor.withOpacity(0.04)) : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: widget.isExtended ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isSelected ? (widget.activeIcon ?? widget.icon) : widget.icon,
                  color: widget.isSelected ? primaryColor : Colors.grey.shade600,
                  size: 24,
                ),
                if (widget.isExtended) ...[
                  const SizedBox(width: 16),
                  Text(
                    widget.label,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: widget.isSelected ? primaryColor : Colors.grey.shade700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
