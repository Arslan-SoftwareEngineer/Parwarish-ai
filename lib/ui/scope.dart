import 'package:flutter/widgets.dart';
import '../data/repository.dart';
import '../services/localization_service.dart';

/// Gives every screen access to the repository.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repo, required super.child});
  final Repository repo;
  static Repository of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.repo;
  @override
  bool updateShouldNotify(AppScope old) => old.repo != repo;
}

/// Bilingual text for parent and child screens.
String tr(String en, String ur) => LocalizationService.instance.isUrdu ? ur : en;

/// For pages that stay open while the language is switched.
mixin FollowsLanguage<T extends StatefulWidget> on State<T> {
  void _refresh() => setState(() {});

  @override
  void initState() {
    super.initState();
    LocalizationService.instance.currentLocale.addListener(_refresh);
  }

  @override
  void dispose() {
    LocalizationService.instance.currentLocale.removeListener(_refresh);
    super.dispose();
  }
}
