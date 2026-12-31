import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';

class AppStageViewModel extends Notifier<AppStage> {
  @override
  AppStage build() => AppStage.onboarding;

  void completeOnboarding() => state = AppStage.permissions;
  void completePermissions() => state = AppStage.studio;
  void openPermissions() => state = AppStage.permissions;
  void openOnboarding() => state = AppStage.onboarding;
}

final appStageVmProvider = NotifierProvider<AppStageViewModel, AppStage>(
  AppStageViewModel.new,
);

class SelectedTabViewModel extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    if (index < 0 || index > 2 || state == index) return;
    state = index;
  }
}

final selectedTabVmProvider = NotifierProvider<SelectedTabViewModel, int>(
  SelectedTabViewModel.new,
);
