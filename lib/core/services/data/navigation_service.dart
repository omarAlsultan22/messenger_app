import 'package:flutter/widgets.dart';


class NavigationService {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static NavigatorState? get currentState => navigatorKey.currentState;
}