import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/application_provider.dart';
import '../models/application_model.dart';

class ApplicationForm extends StatefulWidget {
  final VoidCallback? onCancel;
  final bool? initialReadOnly;
  final bool useApplyFormState;

  const ApplicationForm({
    super.key, 
    this.onCancel,
    this.initialReadOnly,
    this.useApplyFormState = false,
  });

  @override
  State<ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends State<ApplicationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _ageController = TextEditingController();
  final _dobController = TextEditingController();
  
  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _isEditMode = false;
  int? _editingId;
  bool _isDobManualEntry = false;
  
  // Validation UX flag
  bool _isSubmitted = false;

  bool get _isFormReadOnly {
    if (widget.useApplyFormState) return false;
    return Provider.of<ApplicationProvider>(context, listen: false).isReadOnly;
  }

  void _resetToEmptyForm() {
    _nameController.clear();
    _emailController.clear();
    _phoneController.clear();
    _addressController.clear();
    _ageController.clear();
    _dobController.clear();
    _selectedDate = null;
    _isEditMode = false;
    _editingId = null;
    _isDobManualEntry = false;
    _isSubmitted = false;
  }

  @override
  void initState() {
    super.initState();
    
    // Check if we are in edit mode
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ApplicationProvider>(context, listen: false);

      if (widget.useApplyFormState) {
        setState(() {
          _resetToEmptyForm();
        });
        return;
      }

      final editingApp = widget.useApplyFormState
          ? null
          : provider.applicationEditState.selectedApplication;
      
      if (editingApp != null) {
        setState(() {
          _isEditMode = true;
          _editingId = editingApp.id;
          _nameController.text = editingApp.name;
          _emailController.text = editingApp.email;
          _phoneController.text = editingApp.phone;
          _addressController.text = editingApp.address ?? '';
          _ageController.text = editingApp.age?.toString() ?? '';
          final existingDob = _parseStoredDob(editingApp.dateOfBirth ?? '');
          if (existingDob != null) {
            _selectedDate = existingDob;
            _dobController.text = _displayDob(existingDob);
          } else {
            _dobController.text = editingApp.dateOfBirth ?? '';
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant ApplicationForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.useApplyFormState && !oldWidget.useApplyFormState) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _resetToEmptyForm();
        });
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    if (_isFormReadOnly) return;

    final DateTime now = DateTime.now();
    final DateTime initialDate = _selectedDate ?? now;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (context) {
        return Theme(
          data: isDark 
            ? ThemeData.dark().copyWith(
                colorScheme: const ColorScheme.dark(
                  primary: Color(0xFF6366f1),
                  surface: Color(0xFF1e293b),
                  onSurface: Color(0xFFF1F5F9),
                ),
                dialogBackgroundColor: const Color(0xFF1e293b),
              )
            : Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(primary: Theme.of(context).colorScheme.primary),
              ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: DatePickerDialog(
                  initialDate: initialDate,
                  firstDate: DateTime(1960),
                  lastDate: now,
                  initialEntryMode: DatePickerEntryMode.calendarOnly,
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: Colors.transparent,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _isDobManualEntry = true;
                    });
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF334155) : Colors.grey.shade200,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    "Enter manually", 
                    style: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : Colors.black87),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dobController.text = DateFormat('dd/MM/yyyy').format(picked);
        
        var age = now.year - picked.year;
        if (now.month < picked.month || (now.month == picked.month && now.day < picked.day)) {
          age--;
        }
        _ageController.text = age.toString();
        _isDobManualEntry = false;
      });
    }
  }

  String _formatDobDigits(String digits) {
    final rawDigits = digits.replaceAll(RegExp(r'\D'), '');
    final normalized = rawDigits.substring(0, rawDigits.length.clamp(0, 8));

    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      buffer.write(normalized[i]);
      if (i == 1 || i == 3) {
        if (i != normalized.length - 1) buffer.write('/');
      }
    }
    return buffer.toString();
  }

  String _displayDob(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

  String _backendDob(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  String? _dobValueForBackend() {
    final effectiveDate = _selectedDate ?? _parseManualDob(_dobController.text);
    if (effectiveDate == null) return null;
    return _backendDob(effectiveDate);
  }

  DateTime? _parseStoredDob(String value) {
    if (value.isEmpty) return null;

    final backendDate = DateTime.tryParse(value);
    if (backendDate != null) {
      return backendDate;
    }

    final manualDate = _parseManualDob(value);
    return manualDate;
  }

  DateTime? _parseManualDob(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 8) return null;

    final day = int.tryParse(digits.substring(0, 2));
    final month = int.tryParse(digits.substring(2, 4));
    final year = int.tryParse(digits.substring(4, 8));
    if (day == null || month == null || year == null) return null;
    if (day < 1 || day > 31 || month < 1 || month > 12) return null;

    final now = DateTime.now();
    if (year < 1900 || year > now.year) return null;

    final parsed = DateTime.tryParse('$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}');
    if (parsed == null || parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }

    return parsed;
  }

  void _formatDOBInput(String value) {
    String digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length > 8) {
      digits = digits.substring(0, 8);
    }

    String formatted = '';

    if (digits.length >= 2) {
      formatted += '${digits.substring(0, 2)}/';
    } else {
      formatted += digits;
    }

    if (digits.length >= 4) {
      formatted += '${digits.substring(2, 4)}/';
    } else if (digits.length > 2) {
      formatted += digits.substring(2);
    }

    if (digits.length > 4) {
      formatted += digits.substring(4);
    }

    _dobController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    
    _selectedDate = _parseManualDob(formatted);
  }

  void _confirmDelete(BuildContext context) {
    if (_editingId == null) return;
    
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
              final provider = Provider.of<ApplicationProvider>(context, listen: false);
              final success = await provider.deleteApplication(_editingId!);
              if (mounted) {
                Navigator.pop(context);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Application deleted successfully'), backgroundColor: Colors.green),
                  );
                  provider.clearEditState();
                  if (widget.onCancel != null) widget.onCancel!();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to delete application'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _submitForm() async {
    setState(() {
      _isSubmitted = true;
    });

    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final provider = Provider.of<ApplicationProvider>(context, listen: false);
      bool success;

      final dobForBackend = _dobValueForBackend() ?? _dobController.text;

      if (_isEditMode && _editingId != null) {
        success = await provider.updateApplication(
          id: _editingId!,
          name: _nameController.text.trim(),
          email: _emailController.text.trim().toLowerCase(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          age: int.tryParse(_ageController.text),
          dateOfBirth: dobForBackend,
        );
      } else {
        success = await provider.createApplication(
          name: _nameController.text.trim(),
          email: _emailController.text.trim().toLowerCase(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          age: int.tryParse(_ageController.text),
          dateOfBirth: dobForBackend,
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success 
              ? (_isEditMode ? 'Application updated successfully' : 'Application submitted successfully')
              : 'Action failed'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
        if (success) {
          if (_isEditMode) {
             provider.clearEditState();
             if (widget.onCancel != null) widget.onCancel!();
          }
          setState(() {
            _resetToEmptyForm();
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ApplicationProvider>(context);
    final isReadOnly = widget.useApplyFormState ? false : provider.isReadOnly;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.4 : 0.05),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
            border: isDark ? null : Border.all(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(40.0),
            child: Form(
              key: _formKey,
              autovalidateMode: _isSubmitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isReadOnly 
                      ? 'Application Details' 
                      : (_isEditMode ? 'Update Application' : 'Application Entry Form'),
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFFF1F5F9) : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isReadOnly 
                      ? 'Viewing submitted information.' 
                      : (_isEditMode 
                          ? 'Modify the details below to update this entry.' 
                          : 'Please fill out all the fields below accurately.'),
                    style: GoogleFonts.inter(
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Full Name'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _nameController,
                              enabled: !isReadOnly,
                              decoration: _inputDecoration('e.g. john', Icons.person_outline, isReadOnly),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Please enter name';
                                final nameRegex = RegExp(r'^[a-zA-Z. ]+$');
                                if (!nameRegex.hasMatch(value)) {
                                  return 'Only letters, spaces, and dots allowed';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Email Address'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              enabled: !isReadOnly,
                              decoration: _inputDecoration('e.g. abc123@gmail.com', Icons.email_outlined, isReadOnly),
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Please enter email';
                                final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                                if (!emailRegex.hasMatch(value)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Phone Number'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _phoneController,
                              enabled: !isReadOnly,
                              decoration: _inputDecoration('e.g. 9876543210', Icons.phone_outlined, isReadOnly),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Please enter phone';
                                if (value.length != 10) {
                                  return 'Phone number must be 10 digits';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Age'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _ageController,
                              enabled: !isReadOnly,
                              decoration: _inputDecoration('e.g. 25', Icons.cake_outlined, isReadOnly),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(2),
                              ],
                              validator: (value) {
                                if (!_isSubmitted) return null;
                                if (value == null || value.isEmpty) return 'Required';
                                final age = int.tryParse(value);
                                if (age == null || age <= 10 || age >= 60) return 'Must be 11-59';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  
                  _buildLabel('Date of Birth'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _dobController,
                    readOnly: isReadOnly || !_isDobManualEntry,
                    showCursor: _isDobManualEntry && !isReadOnly,
                    enableInteractiveSelection: _isDobManualEntry && !isReadOnly,
                    enabled: !isReadOnly,
                    keyboardType: _isDobManualEntry ? TextInputType.number : TextInputType.none,
                    maxLength: _isDobManualEntry ? 10 : null,
                    onChanged: _isDobManualEntry ? _formatDOBInput : null,
                    onTap: (!isReadOnly && !_isDobManualEntry)
                        ? () => _selectDate(context)
                        : null,
                    decoration: _inputDecoration(
                      '00/00/0000',
                      Icons.calendar_today_outlined,
                      isReadOnly,
                    ).copyWith(
                      counterText: "",
                    ),
                    validator: (value) {
                      if (!_isSubmitted) return null;
                      if (value == null || value.isEmpty) return 'Please select DOB';
                      final rawDigits = value.replaceAll(RegExp(r'\D'), '');
                      if (rawDigits.length < 8) return 'Enter DOB as DDMMYYYY (e.g. 22112006)';
                      if (rawDigits.length != 8) return 'Invalid date';

                      final day = int.tryParse(rawDigits.substring(0, 2));
                      final month = int.tryParse(rawDigits.substring(2, 4));
                      final year = int.tryParse(rawDigits.substring(4, 8));
                      final currentYear = DateTime.now().year;

                      if (day == null || month == null || year == null) return 'Invalid date';
                      if (day < 1 || day > 31) return 'Invalid date';
                      if (month < 1 || month > 12) return 'Invalid date';
                      if (year < 1900 || year > currentYear) return 'Invalid date';

                      final parsedDate = _parseManualDob(value);
                      if (parsedDate == null) return 'Invalid date';

                      if (_ageController.text.isNotEmpty) {
                        final age = int.tryParse(_ageController.text);
                        final effectiveDate = _isDobManualEntry ? parsedDate : _selectedDate;
                        if (age != null && effectiveDate != null) {
                          final now = DateTime.now();
                          var calculatedAge = now.year - effectiveDate.year;
                          if (now.month < effectiveDate.month || (now.month == effectiveDate.month && now.day < effectiveDate.day)) {
                            calculatedAge--;
                          }
                          if (calculatedAge != age) return 'DOB does not match age';
                        }
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),
                  
                  _buildLabel('Residential Address'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addressController,
                    enabled: !isReadOnly,
                    maxLines: 3,
                    decoration: _inputDecoration('e.g. 123 Main Street, Chennai', Icons.home_outlined, isReadOnly),
                    validator: (value) => value == null || value.isEmpty ? 'Address is required' : null,
                  ),
                  
                  const SizedBox(height: 40),
                  Row(
                    children: [
                      if (_isEditMode || widget.onCancel != null)
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: OutlinedButton.icon(
                              onPressed: _isLoading ? null : () {
                                if (isReadOnly) {
                                  // Back to list
                                  provider.clearEditState();
                                  if (widget.onCancel != null) widget.onCancel!();
                                } else {
                                  // Cancel edit or go back
                                  provider.clearEditState();
                                  if (widget.onCancel != null) {
                                    widget.onCancel!();
                                  } else {
                                    setState(() {
                                      _resetToEmptyForm();
                                    });
                                  }
                                }
                              },
                              icon: Icon(isReadOnly ? Icons.arrow_back_rounded : Icons.close_rounded),
                              label: Text(isReadOnly ? 'Back to List' : (_isEditMode ? 'Cancel Edit' : 'Go Back'), style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_isEditMode || widget.onCancel != null) const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: _isLoading ? null : (isReadOnly ? () {
                              provider.setReadOnly(false);
                            } : _submitForm),
                            icon: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(isReadOnly ? Icons.edit_rounded : (_isEditMode ? Icons.update_rounded : Icons.send_rounded)),
                            label: Text(
                              _isLoading 
                                ? (_isEditMode ? 'Updating...' : 'Submitting...') 
                                : (isReadOnly ? 'Edit Application' : (_isEditMode ? 'Update Application' : 'Submit Application')),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            style: ButtonStyle(
                              backgroundColor: WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.disabled)) return Colors.grey.shade400;
                                if (states.contains(WidgetState.hovered)) return const Color(0xFF4F46E5);
                                return const Color(0xFF6366F1);
                              }),
                              foregroundColor: WidgetStateProperty.all(Colors.white),
                              shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                              elevation: WidgetStateProperty.all(0),
                            ),
                          ),
                        ),
                      ),
                      if (_isEditMode && !isReadOnly) const SizedBox(width: 16),
                      if (_isEditMode && !isReadOnly)
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: FilledButton.icon(
                              onPressed: _isLoading ? null : () => _confirmDelete(context),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red.shade400,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      style: GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: isDark ? const Color(0xFFF1F5F9) : Colors.grey.shade800,
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    IconData icon,
    bool isReadOnly, {
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark 
        ? (isReadOnly ? const Color(0xFF1E293B) : const Color(0xFF0F172A))
        : (isReadOnly ? Colors.grey.shade100 : Colors.grey.shade50);
    final borderColor = isDark ? const Color(0xFF334155) : Colors.grey.shade200;
    final hintColor = isDark ? const Color(0xFF64748B) : Colors.grey.shade500.withOpacity(0.7);
    final iconColor = isDark ? const Color(0xFF94A3B8) : (isReadOnly ? Colors.grey.shade500 : Colors.grey.shade700);

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: hintColor,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      prefixIcon: Icon(icon, size: 20, color: iconColor),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      labelStyle: TextStyle(color: isDark ? const Color(0xFFF1F5F9) : Colors.grey.shade700),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade100),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1),
      ),
      filled: true,
      fillColor: bgColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
