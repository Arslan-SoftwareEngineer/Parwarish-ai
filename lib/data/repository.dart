import 'repository/account_ops.dart';
import 'repository/admin_ops.dart';
import 'repository/centre_ops.dart';
import 'repository/child_ops.dart';
import 'repository/core.dart';
import 'repository/notice_ops.dart';
import 'repository/request_ops.dart';
import 'repository/review_ops.dart';
import 'repository/task_ops.dart';
import 'repository/team_ops.dart';

export 'store.dart' show Doc;

/// Every business operation in the app, grouped by area in `repository/`.
///
/// Screens never write to the store directly. Each operation validates its
/// input and checks the caller's role, and firestore.rules enforces the same
/// limits on the server.
class Repository extends RepoCore with NoticeOps, AccountOps, CentreOps, ChildOps, RequestOps, TaskOps, ReviewOps, TeamOps, AdminOps {
  Repository(super.store, super.auth, {super.clock});
}
