import 'package:flutter/foundation.dart';

import '../data/models/child_profile.dart';
import '../data/models/guardian.dart';

@immutable
class FamilyState {
  const FamilyState({
    required this.guardian,
    required this.children,
    required this.activeChildId,
  });

  final Guardian? guardian;
  final List<ChildProfile> children;
  final int? activeChildId;

  bool get hasGuardian => guardian != null;
  bool get hasChildren => children.isNotEmpty;

  ChildProfile? get activeChild {
    for (final ChildProfile child in children) {
      if (child.id == activeChildId) {
        return child;
      }
    }
    return null;
  }

  bool isActive(int childId) => childId == activeChildId;

  FamilyState copyWith({
    Guardian? guardian,
    List<ChildProfile>? children,
    int? activeChildId,
  }) {
    return FamilyState(
      guardian: guardian ?? this.guardian,
      children: children ?? this.children,
      activeChildId: activeChildId ?? this.activeChildId,
    );
  }
}
