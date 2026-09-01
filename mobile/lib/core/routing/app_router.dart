import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../../features/auth/cloud_auth_screen.dart';
import '../../features/auth/password_reset_screen.dart';
import '../../features/auth/self_host_connect_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/categories/category_form_screen.dart';
import '../../features/categories/models/category_item.dart';
import '../../features/connect/connect_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/merchant_rules/merchant_rule_form_screen.dart';
import '../../features/merchant_rules/merchant_rules_screen.dart';
import '../../features/merchant_rules/models/merchant_rule.dart';
import '../../features/recurring/recurring_form_screen.dart';
import '../../features/recurring/recurring_screen.dart';
import '../../features/recurring/models/recurring_item.dart';
import '../../features/insights/category_insight_screen.dart';
import '../../features/insights/merchant_insight_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/insights/insights_state.dart';
import '../../features/settings/feedback_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/import/screens/import_wizard_screen.dart';
import '../../features/transactions/review_queue_screen.dart';
import '../../features/transactions/transaction_create_screen.dart';
import '../../features/transactions/transaction_form_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import '../../features/transactions/models/transaction_item.dart';
import 'main_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// App routes — tab shell mirrors the five `.tab-item` entries in
/// `screens-dashboard-activity.html`. Unauthenticated users land on welcome.
class AppRouter {
  static GlobalKey<NavigatorState> get rootNavigatorKey => _rootNavigatorKey;

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AuthController.welcomePath,
    refreshListenable: AuthController.instance,
    redirect: _redirect,
    routes: [
      GoRoute(
        path: AuthController.welcomePath,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/auth/cloud',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final signIn = state.uri.queryParameters['mode'] == 'signin';
          return CloudAuthScreen(signIn: signIn);
        },
      ),
      GoRoute(
        path: '/auth/self-host',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SelfHostConnectScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final selfHost = state.uri.queryParameters['selfHost'] == '1';
          return PasswordResetScreen(selfHost: selfHost);
        },
      ),
      GoRoute(
        path: '/activity/review',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReviewQueueScreen(),
      ),
      GoRoute(
        path: '/insights/category/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          CategoryItem category;
          InsightsUiState rangeState;
          if (extra is (InsightsUiState, CategoryItem)) {
            rangeState = extra.$1;
            category = extra.$2;
          } else {
            category = extra as CategoryItem;
            rangeState = const InsightsUiState();
          }
          return CategoryInsightScreen(
            category: category,
            rangeState: rangeState,
          );
        },
      ),
      GoRoute(
        path: '/insights/merchant/:merchantKey',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final merchantKey = state.pathParameters['merchantKey']!;
          final merchantName = Uri.decodeComponent(merchantKey);
          final rangeState = state.extra is InsightsUiState
              ? state.extra! as InsightsUiState
              : const InsightsUiState();
          return MerchantInsightScreen(
            merchantName: merchantName,
            rangeState: rangeState,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                builder: (context, state) => const TransactionsScreen(),
                routes: [
                  GoRoute(
                    path: 'transactions/new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const TransactionCreateScreen(),
                  ),
                  GoRoute(
                    path: 'import',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ImportWizardScreen(),
                  ),
                  GoRoute(
                    path: 'transactions/:id/edit',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final item = state.extra as TransactionItem?;
                      if (item != null) {
                        return TransactionFormScreen(item: item);
                      }
                      return TransactionFormLoader(id: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (context, state) => const InsightsScreen(),
              ),
              GoRoute(
                path: '/budgets',
                redirect: (context, state) => '/insights',
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/connect',
                builder: (context, state) => const ConnectScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'feedback',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const FeedbackScreen(),
                  ),
                  GoRoute(
                    path: 'categories',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const CategoriesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const CategoryFormScreen(),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final existing = state.extra as CategoryItem?;
                          return CategoryFormScreen(existing: existing);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'merchant-rules',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const MerchantRulesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final seed = state.extra as MerchantRule?;
                          return MerchantRuleFormScreen(seed: seed);
                        },
                      ),
                      GoRoute(
                        path: ':id/edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final existing = state.extra as MerchantRule?;
                          return MerchantRuleFormScreen(existing: existing);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'recurring',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const RecurringScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const RecurringFormScreen(),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final existing = state.extra as RecurringItem?;
                          return RecurringFormScreen(existing: existing);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  static String? _redirect(BuildContext context, GoRouterState state) {
    final auth = AuthController.instance;
    final location = state.matchedLocation;
    final isAuthRoute = location == AuthController.welcomePath ||
        location.startsWith('/auth/');

    // Legacy backend without /auth/config — allow through when not enforced
    if (auth.authConfig?.available == false) {
      return null;
    }

    // Auth available but not enforced — show app with optional setup banner
    if (auth.authConfig != null && !auth.authEnforced) {
      if (isAuthRoute && auth.isAuthenticated) {
        return '/';
      }
      return null;
    }

    if (!auth.isAuthenticated) {
      return isAuthRoute ? null : AuthController.welcomePath;
    }

    if (isAuthRoute) {
      return '/';
    }

    return null;
  }
}


