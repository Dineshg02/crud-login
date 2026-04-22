import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/application_model.dart';
import '../services/api_service.dart';

class ApplyFormState {
  const ApplyFormState();
}

class ApplicationEditState {
  const ApplicationEditState({
    this.selectedApplication,
    this.isViewingForm = false,
    this.isReadOnly = true,
  });

  final ApplicationModel? selectedApplication;
  final bool isViewingForm;
  final bool isReadOnly;

  ApplicationEditState copyWith({
    ApplicationModel? selectedApplication,
    bool clearSelectedApplication = false,
    bool? isViewingForm,
    bool? isReadOnly,
  }) {
    return ApplicationEditState(
      selectedApplication: clearSelectedApplication
          ? null
          : (selectedApplication ?? this.selectedApplication),
      isViewingForm: isViewingForm ?? this.isViewingForm,
      isReadOnly: isReadOnly ?? this.isReadOnly,
    );
  }
}

class ApplicationProvider extends ChangeNotifier {
  ApiService _apiService = ApiService();
  List<ApplicationModel> _applications = [];
  bool _isLoading = false;

  ApplyFormState _applyFormState = const ApplyFormState();
  ApplicationEditState _applicationEditState = const ApplicationEditState();

  ApplyFormState get applyFormState => _applyFormState;
  ApplicationEditState get applicationEditState => _applicationEditState;

  ApplicationModel? get editingApplication => _applicationEditState.selectedApplication;
  bool get isViewingForm => _applicationEditState.isViewingForm;
  bool get isReadOnly => _applicationEditState.isReadOnly;

  List<ApplicationModel> get applications => _applications;
  bool get isLoading => _isLoading;

  void setAuthToken(String? token) {
    _apiService.setAuthToken(token);
  }

  void setEditingApplication(ApplicationModel? application, {bool isReadOnly = true}) {
    _applicationEditState = _applicationEditState.copyWith(
      selectedApplication: application,
      clearSelectedApplication: application == null,
      isReadOnly: isReadOnly,
      isViewingForm: application != null,
    );
    notifyListeners();
  }

  void setReadOnly(bool value) {
    _applicationEditState = _applicationEditState.copyWith(isReadOnly: value);
    notifyListeners();
  }

  void clearEditState() {
    _applicationEditState = const ApplicationEditState();
    notifyListeners();
  }

  void resetTransientState() {
    _applyFormState = const ApplyFormState();
    _applicationEditState = const ApplicationEditState();
    notifyListeners();
  }

  void startNewApplication({bool saveApplicationState = false}) {
    _applyFormState = const ApplyFormState();
    _applicationEditState = const ApplicationEditState();
    notifyListeners();
  }

  void restoreApplicationEditState() {
    notifyListeners();
  }

  Future<void> fetchApplications() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/applications/read');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final List list = data['data'];
        _applications = list.map((item) => ApplicationModel.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching applications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createApplication({
    required String name,
    required String email,
    required String phone,
    String? address,
    int? age,
    String? dateOfBirth,
  }) async {
    try {
      final response = await _apiService.post('/applications/create', {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'age': age,
        'date_of_birth': dateOfBirth,
      });

      final data = jsonDecode(response.body);
      if (response.statusCode == 201 && data['success'] == true) {
        await fetchApplications();
        return true;
      }
    } catch (e) {
      debugPrint('Error creating application: $e');
    }
    return false;
  }

  Future<bool> updateApplication({
    required int id,
    required String name,
    required String email,
    required String phone,
    String? address,
    int? age,
    String? dateOfBirth,
  }) async {
    try {
      final response = await _apiService.put('/applications/update/$id', {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'age': age,
        'date_of_birth': dateOfBirth,
      });

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        await fetchApplications();
        return true;
      }
    } catch (e) {
      debugPrint('Error updating application: $e');
    }
    return false;
  }

  Future<bool> deleteApplication(int id) async {
    try {
      final response = await _apiService.delete('/applications/delete/$id');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        _applications.removeWhere((app) => app.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error deleting application: $e');
    }
    return false;
  }
}
