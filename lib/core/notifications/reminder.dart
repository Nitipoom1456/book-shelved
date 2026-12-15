import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:equatable/equatable.dart';

enum ReminderKind { wrapped, anniversary, monthly }

class Reminder extends Equatable {
  const new({
    required this.id,
    required this.kind,
    required this.due,
    required this.title,
    required this.body,
    required this.route,
  });

  final String id;
  final ReminderKind kind;
  final DateTime due;
  final String title;
  final String body;
  final String route;

  Reminder at(DateTime due) => Reminder(
    id: id,
    kind: kind,
    due: due,
    title: title,
    body: body,
    route: route,
  );

  @override
  List<Object?> get props => [id, kind, due, title, body, route];
}

abstract interface class ReminderSource {
  ReminderKind get kind;

  Future<List<Reminder>> candidates({
    required DateTime from,
    required DateTime until,
    required AppLocalizations l10n,
  });
}

class Delivery extends Equatable {
  const new({required this.id, required this.at, this.opened = false});

  final String id;
  final DateTime at;
  final bool opened;

  @override
  List<Object?> get props => [id, at, opened];
}
