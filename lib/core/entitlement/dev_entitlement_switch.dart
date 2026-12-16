import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/entitlement_service.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class DevEntitlementSwitch extends StatelessWidget {
  const new({super.key});

  static const switchKey = Key('dev-lifetime');

  @override
  Widget build(BuildContext context) {
    final service = context.read<EntitlementService>();
    if (!kDebugMode || service is! LocalEntitlementService) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return StreamBuilder<Entitlement>(
      stream: service.watch(),
      initialData: service.current,
      builder: (context, snapshot) => SwitchListTile.adaptive(
        key: switchKey,
        value: snapshot.data == Entitlement.lifetime,
        onChanged: (on) => service.setForDevelopment(
          on ? Entitlement.lifetime : Entitlement.free,
        ),
        title: Text(l10n.devLifetime),
        subtitle: Text(l10n.devLifetimeHint),
      ),
    );
  }
}
