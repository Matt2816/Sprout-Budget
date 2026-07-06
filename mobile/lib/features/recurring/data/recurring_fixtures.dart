import '../models/recurring_item.dart';

/// Mock data mirroring the "04 Recurring" phone frame in
/// `brand/sprout/designV1/screens-dashboard-activity.html`. Replace with a
/// Riverpod provider backed by the recurring rules API once it exists.
abstract final class RecurringFixtures {
  static const double monthlyRecurringIn = 3200;
  static const double monthlyRecurringOut = -1477;

  static const List<RecurringItem> items = [
    RecurringItem(
      id: 'paycheck-acme',
      name: 'Paycheck — Acme Co.',
      category: RecurringCategory.income,
      frequencyLabel: 'MONTHLY',
      metaText: 'Direct deposit',
      amount: 3200,
      nextLabel: 'Next: Jul 1',
      isActive: true,
    ),
    RecurringItem(
      id: 'rent',
      name: 'Rent',
      category: RecurringCategory.housing,
      frequencyLabel: 'MONTHLY',
      metaText: 'Housing',
      amount: -1450,
      nextLabel: 'Next: Jul 1',
      isActive: true,
    ),
    RecurringItem(
      id: 'netflix',
      name: 'Netflix',
      category: RecurringCategory.subscription,
      frequencyLabel: 'MONTHLY',
      metaText: 'Subscriptions',
      amount: -15.49,
      nextLabel: 'Next: Jul 3',
      isActive: true,
    ),
    RecurringItem(
      id: 'gym-membership',
      name: 'Gym Membership',
      category: RecurringCategory.health,
      frequencyLabel: 'WEEKLY',
      metaText: 'Health',
      amount: -12,
      nextLabel: 'Paused',
      isActive: false,
    ),
  ];
}
