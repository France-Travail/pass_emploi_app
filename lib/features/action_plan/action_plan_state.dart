import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';

sealed class ActionPlanState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ActionPlanNotInitializedState extends ActionPlanState {}

class ActionPlanRefreshDeferredState extends ActionPlanNotInitializedState {
  final bool fonctionnalitesResolved;

  ActionPlanRefreshDeferredState({required this.fonctionnalitesResolved});

  @override
  List<Object?> get props => [fonctionnalitesResolved];
}

class ActionPlanLoadingState extends ActionPlanState {}

class ActionPlanSuccessState extends ActionPlanState {
  final ActionPlan plan;
  final bool showHelp;

  ActionPlanSuccessState(this.plan, {this.showHelp = false});

  @override
  List<Object?> get props => [plan, showHelp];
}

class ActionPlanEmptyState extends ActionPlanState {}

class ActionPlanFailureState extends ActionPlanState {}
