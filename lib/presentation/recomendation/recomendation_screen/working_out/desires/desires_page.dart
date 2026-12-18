import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/models/desire/desire.dart';
import 'package:riva_psy/core/user_data/user.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/bloc/bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/widgets/desire_report_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/widgets/desire_stage_first_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/widgets/desire_stage_second_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/widgets/desire_stage_third_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/widgets/initial_desire_page.dart';
import 'package:riva_psy/widgets/go_to_new_tariff_widget.dart';

class DesiresPage extends StatelessWidget {
  /// Where the wishes are kept; the app's own store unless a test passes its own.
  final Future<List<Desire>> Function()? loader;
  final Future<void> Function(List<Desire>)? saver;

  const DesiresPage({Key? key, this.loader, this.saver}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(top: false, child: BlocProvider(create: (_) {
        return DesiresBloc(loader: loader, saver: saver);
      }, child: BlocBuilder<DesiresBloc, DesiresState>(
        builder: (context, state) {
          if (!CurrentUser.tariffIsOrion()) {
            return GoToNewTariffWidget(
              goToFreeRecommendation: false,
            );
          }
          return state.maybeWhen(orElse: () {
            return const _Calm(child: InitialDesirePage());
          }, createDesire1: (_) => _Calm(child: DesireStageFirstPage(controller: _)),
            createDesire2: (_) => _Calm(child: DesireStageSecondPage(controller: _)),
            createDesire3: () => const _Calm(child: DesireStageThirdPage()),
            initialIsNotEmpty: (desires, executed, inProcess,expired,) {
            return DesireReportPage(desires: desires, executed: executed, inProcess: inProcess, expired: expired);
            }
          );
        },
      ),)),
    );
  }
}

/// The calm background of the redesigned pages (the report keeps its own).
class _Calm extends StatelessWidget {
  final Widget child;
  const _Calm({required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(color: AppColors.background, child: child);
}
