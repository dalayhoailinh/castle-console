import 'package:flutter/widgets.dart';

Stream<void> ticksOnScreen(Duration every) =>
    Stream<void>.periodic(every).where((_) {
      final state = WidgetsBinding.instance.lifecycleState;
      return state == null || state == AppLifecycleState.resumed;
    });
