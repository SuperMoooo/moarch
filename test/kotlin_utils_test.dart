import 'package:moarch/src/utils/kotlin_utils.dart';
import 'package:test/test.dart';

void main() {
  test('ensureFragmentActivity changes the class, not names that hold it', () {
    const activity = '''
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs

class MainActivity : FlutterActivity()
''';
    expect(KotlinUtils.ensureFragmentActivity(activity), '''
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs

class MainActivity : FlutterFragmentActivity()
''');
  });
}
