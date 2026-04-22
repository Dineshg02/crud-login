import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/application_model.dart';
import '../providers/application_provider.dart';

class ApplicationList extends StatefulWidget {
  final VoidCallback onEditRequested;
  final int searchFocusRequestId;

  const ApplicationList({
    super.key,
    required this.onEditRequested,
    this.searchFocusRequestId = 0,
  });

  @override
  State<ApplicationList> createState() => _ApplicationListState();
}

class _ApplicationListState extends State<ApplicationList> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  String _searchQuery = '';
  int _lastSearchFocusRequestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ApplicationProvider>(context, listen: false).fetchApplications();
    });
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });

    if (widget.searchFocusRequestId != 0) {
      _lastSearchFocusRequestId = widget.searchFocusRequestId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ApplicationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchFocusRequestId != 0 &&
        widget.searchFocusRequestId != _lastSearchFocusRequestId) {
      _lastSearchFocusRequestId = widget.searchFocusRequestId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void _deleteApplication(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this application permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final success = await Provider.of<ApplicationProvider>(context, listen: false).deleteApplication(id);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Application deleted' : 'Failed to delete application'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _viewApplication(ApplicationModel application) {
    Provider.of<ApplicationProvider>(context, listen: false).setEditingApplication(application, isReadOnly: true);
    widget.onEditRequested();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
        border: isDark ? null : Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 640;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isCompact)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Application Registry',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFFF1F5F9) : null,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Provider.of<ApplicationProvider>(context, listen: false).fetchApplications(),
                            icon: const Icon(Icons.refresh_rounded),
                            tooltip: 'Refresh',
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Application Registry',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFFF1F5F9) : null,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Provider.of<ApplicationProvider>(context, listen: false).fetchApplications(),
                            icon: const Icon(Icons.refresh_rounded),
                            tooltip: 'Refresh',
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    if (isCompact)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            decoration: _filterInputDecoration('Search name or email...', Icons.search_rounded),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: _clearFilters,
                              icon: const Icon(Icons.clear_all_rounded, size: 20),
                              label: const Text('Clear'),
                              style: TextButton.styleFrom(foregroundColor: Colors.grey.shade600),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              decoration: _filterInputDecoration('Search name or email...', Icons.search_rounded),
                            ),
                          ),
                          const SizedBox(width: 12),
                          TextButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(Icons.clear_all_rounded, size: 20),
                            label: const Text('Clear'),
                            style: TextButton.styleFrom(foregroundColor: Colors.grey.shade600),
                          ),
                        ],
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Consumer<ApplicationProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final filteredApps = provider.applications.where((app) {
                  final nameMatch = app.name.toLowerCase().contains(_searchQuery);
                  final emailMatch = app.email.toLowerCase().contains(_searchQuery);
                  return nameMatch || emailMatch;
                }).toList();

                if (filteredApps.isEmpty) {
                  return _buildEmptyState();
                }

                return Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Theme(
                      data: Theme.of(context).copyWith(
                        dividerTheme: const DividerThemeData(thickness: 1),
                        dividerColor: isDark ? const Color(0xFF334155) : Theme.of(context).dividerColor,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final tableWidth = constraints.maxWidth.clamp(720.0, 1200.0);

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: tableWidth),
                              child: DataTable(
                                headingRowColor: WidgetStateProperty.all(Theme.of(context).dividerColor.withOpacity(0.05)),
                                columnSpacing: 16,
                                columns: _buildColumns(),
                                rows: filteredApps
                                    .asMap()
                                    .entries
                                    .map((entry) => _buildDataRow(entry.value, filteredApps.length - entry.key))
                                    .toList(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.filter_list_off_rounded, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No results found.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Reset Search'),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColor = isDark ? const Color(0xFFF1F5F9) : Colors.black87;
    return [
      DataColumn(label: Text('S.NO', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
      DataColumn(label: Text('NAME', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
      DataColumn(label: Text('AGE', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
      DataColumn(label: Text('DOB', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
      DataColumn(label: Text('ADDRESS', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
      DataColumn(label: Text('ACTIONS', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: headerColor))),
    ];
  }

  DataRow _buildDataRow(ApplicationModel app, int serialNumber) {
    final editingApp = Provider.of<ApplicationProvider>(context, listen: false).editingApplication;
    final isEditingThis = editingApp?.id == app.id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DataRow(
      selected: isEditingThis,
      color: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return isDark ? const Color(0xFF334155) : Colors.grey.shade50;
        }
        if (isEditingThis) return Theme.of(context).colorScheme.primary.withOpacity(0.08);
        return null;
      }),
      cells: [
        DataCell(
          SizedBox(
            width: 56,
            child: Text(
              serialNumber.toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : null),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 240,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? const Color(0xFFF1F5F9) : null),
                ),
                Text(
                  '${app.email}  •  ID #${app.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 64,
            child: Text(
              app.age?.toString() ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : null),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 120,
            child: Text(
              app.dateOfBirth ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : null),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 260,
            child: Text(
              app.address ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : null),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 96,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HoverIconButton(
                  icon: Icons.visibility_outlined,
                  defaultColor: isDark ? const Color(0xFF38BDF8) : Colors.blue,
                  hoverColor: const Color(0xFF38BDF8),
                  onPressed: () => _viewApplication(app),
                  tooltip: 'View',
                ),
                _HoverIconButton(
                  icon: Icons.delete_outline_rounded,
                  defaultColor: isDark ? const Color(0xFFEF4444) : Colors.red,
                  hoverColor: const Color(0xFFEF4444),
                  onPressed: () => _deleteApplication(app.id),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _filterInputDecoration(String hint, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey.shade400, fontSize: 13, fontWeight: FontWeight.w400),
      prefixIcon: Icon(icon, size: 18, color: isDark ? const Color(0xFF94A3B8) : null),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A) : Theme.of(context).inputDecorationTheme.fillColor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1)),
    );
  }
}

class _HoverIconButton extends StatefulWidget {
  final IconData icon;
  final Color defaultColor;
  final Color hoverColor;
  final VoidCallback onPressed;
  final String tooltip;

  const _HoverIconButton({
    required this.icon,
    required this.defaultColor,
    required this.hoverColor,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  State<_HoverIconButton> createState() => _HoverIconButtonState();
}

class _HoverIconButtonState extends State<_HoverIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Theme(
      data: Theme.of(context).copyWith(
        tooltipTheme: TooltipThemeData(
          decoration: isDark 
            ? BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)) 
            : null,
          textStyle: isDark 
            ? const TextStyle(color: Color(0xFFF1F5F9), fontSize: 12) 
            : null,
        ),
      ),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 150),
          scale: _isHovered ? 1.1 : 1.0,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: isDark ? widget.defaultColor.withOpacity(0.1) : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                widget.icon,
                color: isDark ? widget.defaultColor : (_isHovered ? widget.hoverColor : widget.defaultColor),
                size: 20,
              ),
              onPressed: widget.onPressed,
              tooltip: widget.tooltip,
              padding: const EdgeInsets.all(8.0),
              constraints: const BoxConstraints(),
            ),
          ),
        ),
      ),
    );
  }
}
