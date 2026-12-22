import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:material_ui/material_ui.dart';

class SplashScope extends InheritedWidget {
  const new({required this.splash, required super.child, super.key});

  final SplashCubit splash;

  static SplashCubit? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SplashScope>()?.splash;

  static Future<void> over(BuildContext context) async {
    final splash = maybeOf(context);
    if (splash == null || splash.state == SplashStage.done) return;
    await splash.stream.firstWhere(
      (stage) => stage == SplashStage.done,
      orElse: () => SplashStage.done,
    );
  }

  @override
  bool updateShouldNotify(SplashScope oldWidget) => splash != oldWidget.splash;
}
