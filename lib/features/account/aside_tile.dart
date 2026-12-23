import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/aside_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AsideTile extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<AsideCubit>().state;
    if (count == 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.of(context).xl),
      child: GlassSurface(
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            title: Text(l10n.asideTitle(count)),
            subtitle: Text(l10n.asideHint),
            trailing: const Icon(Icons.undo),
            onTap: () => context.read<AsideCubit>().bringBack().ignore(),
          ),
        ),
      ),
    );
  }
}
