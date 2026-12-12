/// The goal a game or lesson was launched for. The child dashboard sets it
/// before opening a game/lesson and clears it afterwards; activity log writers
/// spread [logFields] into their Firestore documents so therapist telemetry
/// can filter by goal.
class GoalSessionContext {
  GoalSessionContext._();

  static String? goalId;
  static int? domainId;

  static void set({required String goalId, required int domainId}) {
    GoalSessionContext.goalId = goalId;
    GoalSessionContext.domainId = domainId;
  }

  static void clear() {
    goalId = null;
    domainId = null;
  }

  /// `{goal_id, domain_id}` when launched from a goal, otherwise empty.
  static Map<String, dynamic> logFields() {
    if (goalId == null) return const {};
    return {'goal_id': goalId, 'domain_id': domainId};
  }
}
