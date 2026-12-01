import 'package:flutter/material.dart';
import 'package:skoolstar_teacher_module/core/utils/palette.dart';

/// A subject a pupil studies.
@immutable
class StudentSubject {
  const StudentSubject({
    required this.id,
    required this.name,
    this.groupName = '',
    this.isMandatory = true,
  });

  final String id;
  final String name;

  /// Subject group such as "Core" or "Science".
  final String groupName;
  final bool isMandatory;

  /// Same colour the calendar uses for this subject (derived from the id).
  Color get color => colorFromHex(colorHexFor(int.tryParse(id) ?? 0));

  @override
  bool operator ==(Object other) =>
      other is StudentSubject &&
      other.id == id &&
      other.name == name &&
      other.groupName == groupName &&
      other.isMandatory == isMandatory;

  @override
  int get hashCode => Object.hash(id, name, groupName, isMandatory);
}
