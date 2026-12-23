import 'package:flutter/foundation.dart';

class ShellController {
  ShellController._();

  /// Incremented to ask the main shell to open the notifications tab.
  static final ValueNotifier<int> notificationsRequests = ValueNotifier<int>(0);

  static void openNotifications() {
    notificationsRequests.value++;
  }
}
