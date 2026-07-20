import 'package:flutter/foundation.dart';

/// Global broadcast for progress-affecting events. Any widget showing
/// user progress can listen and reload when this ticks — like/comment style.
///
/// Fire [ping] after actions that change server-side progress:
/// quiz answers, category quiz answers, restore, undo, sync, final-quiz submit.
class ProgressNotifier extends ChangeNotifier {
  ProgressNotifier._();
  static final ProgressNotifier instance = ProgressNotifier._();

  int _tick = 0;
  int get tick => _tick;

  void ping() {
    _tick++;
    notifyListeners();
  }
}
