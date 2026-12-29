import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/prayer_times/domain/city.dart';
import 'package:mynewapp/features/prayer_times/domain/location_setup.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/city_picker_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Two ways to set the place: "Use my location" (explained first, read once) or a city picked
/// by hand (no permission). Shown when nothing is set and when the user wants to change it.
class PrayerSetupView extends StatelessWidget {
  const PrayerSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<PrayerCubit>();
    return ContentWidth(
      child: BlocBuilder<PrayerCubit, PrayerState>(
        builder: (context, state) {
          final problem = state.setupProblem == null
              ? null
              : locationProblemMessage(l10n, state.setupProblem!);
          return ListView(
            padding: const EdgeInsets.all(
              AppSpacing.lg,
            ).withBottomInset(context),
            children: [
              const Center(
                child: StateMedallion(icon: Icons.location_on_outlined),
              ),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(
                  l10n.prayerSetupTitle,
                  style: AppTypography.of(context).editorial,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.prayerSetupBody,
                style: TextStyle(
                  fontSize: AppTextSize.body,
                  height: AppLineHeight.body,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (problem != null) ...[
                const SizedBox(height: AppSpacing.lg),
                // The app's status message: warning icon and words (never colour alone), announced
                // when it appears, with the way out when there is one.
                StatusBanner(
                  message: problem,
                  kind: StatusKind.warning,
                  actionLabel: switch (state.setupProblem) {
                    LocationSetupStatus.needsSettings ||
                    LocationSetupStatus.serviceDisabled => l10n.openSettings,
                    _ => null,
                  },
                  onAction: switch (state.setupProblem) {
                    LocationSetupStatus.needsSettings => cubit.openAppSettings,
                    LocationSetupStatus.serviceDisabled =>
                      cubit.openLocationSettings,
                    _ => null,
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (state.locating)
                Semantics(
                  liveRegion: true,
                  label: l10n.locating,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: Text(l10n.locating)),
                    ],
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: () =>
                      cubit.useMyLocation(explain: () => _explain(context)),
                  icon: const AppIcon(Icons.my_location),
                  label: Text(l10n.useMyLocation),
                ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: state.locating ? null : () => _pickCity(context),
                icon: const AppIcon(Icons.location_city),
                label: Text(l10n.chooseCity),
              ),
            ],
          );
        },
      ),
    );
  }

  static Future<bool> _explain(BuildContext context) async {
    final l10n = context.l10n;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.locationExplainTitle),
        content: Text(l10n.locationExplainBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.continueAction),
          ),
        ],
      ),
    );
    return agreed ?? false;
  }

  static Future<void> _pickCity(BuildContext context) async {
    final cubit = context.read<PrayerCubit>();
    final services = context.read<PrayerServices>();
    final language = context.apiLanguage;
    final city = await Navigator.of(context).push<City>(
      appRoute<City>(
        builder: (_) => CityPickerPage(loadCities: services.loadCities),
      ),
    );
    if (city != null) {
      await cubit.selectCity(city, languageCode: language);
    }
  }
}
