import 'package:material_ui/material_ui.dart';

enum AppPermissionType {
  storage,
  videos,
  audio,
}

class SystemPermissionItem {
  final AppPermissionType type;
  final String title;
  final String description;
  final IconData icon;
  final bool isGranted;
  final bool isPermanentlyDenied;
  final bool isRequestable;

  const SystemPermissionItem({
    required this.type,
    required this.title,
    required this.description,
    required this.icon,
    required this.isGranted,
    this.isPermanentlyDenied = false,
    this.isRequestable = true,
  });

  SystemPermissionItem copyWith({
    bool? isGranted,
    bool? isPermanentlyDenied,
    bool? isRequestable,
  }) {
    return SystemPermissionItem(
      type: type,
      title: title,
      description: description,
      icon: icon,
      isGranted: isGranted ?? this.isGranted,
      isPermanentlyDenied: isPermanentlyDenied ?? this.isPermanentlyDenied,
      isRequestable: isRequestable ?? this.isRequestable,
    );
  }
}
