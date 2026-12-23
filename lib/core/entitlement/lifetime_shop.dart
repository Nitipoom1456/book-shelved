enum PurchaseOutcome {
  owned,
  cancelled,
  pending,
  nothingToRestore,
  offline,
  failed,
}

abstract interface class LifetimeShop {
  bool get isOpen;

  Future<String?> price();

  Future<PurchaseOutcome> buy();

  Future<PurchaseOutcome> restore();
}

class ClosedLifetimeShop implements LifetimeShop {
  const new();

  @override
  bool get isOpen => false;

  @override
  Future<String?> price() async => null;

  @override
  Future<PurchaseOutcome> buy() async => PurchaseOutcome.failed;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.failed;
}
