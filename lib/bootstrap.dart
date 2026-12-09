import 'package:book_shelved/app.dart';
import 'package:material_ui/material_ui.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const App());
}
