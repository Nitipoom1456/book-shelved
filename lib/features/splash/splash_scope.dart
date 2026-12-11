import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:material_ui/material_ui.dart';

class SplashScope extends InheritedWidget {
  const new({required this.splash, required super.child, super.key});

  final SplashCubit splash;

  static SplashCubit? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SplashScope>()?.splash;

  @override
  bool updateShouldNotify(SplashScope oldWidget) => splash != oldWidget.splash;
}
