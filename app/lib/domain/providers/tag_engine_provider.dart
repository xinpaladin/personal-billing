import 'package:riverpod/riverpod.dart';

import '../tagger/tag_engine.dart';

final tagEngineProvider = Provider<TagEngine>((ref) {
  return TagEngine.createDefault();
});
