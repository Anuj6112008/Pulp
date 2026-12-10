// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:Pulp/blocs/history/cubit/history_cubit.dart';
import 'package:Pulp/blocs/media_player/pulp_player_cubit.dart';
import 'package:Pulp/core/models/media_playlist_model.dart';
import 'package:Pulp/screens/screen/home_views/setting_views/storage_setting.dart';
import 'package:Pulp/screens/widgets/more_bottom_sheet.dart';
import 'package:Pulp/screens/widgets/song_tile.dart';
import 'package:flutter/material.dart';
import 'package:Pulp/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:Pulp/l10n/app_localizations.dart';
import 'package:icons_plus/icons_plus.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(
                MingCute.settings_1_line,
                color: Default_Theme.primaryColor1,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BackupSettings(),
                  ),
                );
              },
            ),
          ],
          title: Text(
            l10n.recentsTitle,
            style: const TextStyle(
                    color: Default_Theme.primaryColor1,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)
                .merge(Default_Theme.secondoryTextStyle),
          ),
        ),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: BlocBuilder<HistoryCubit, HistoryState>(
                  builder: (context, state) {
                    return (state is HistoryInitial)
                        ? const Center(
                            child: CircularProgressIndicator(),
                          )
                        : ListView.builder(
                            itemCount: state.tracks.length,
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemBuilder: (context, index) {
                              return SongCardWidget(
                                song: state.tracks[index],
                                onTap: () {
                                  context
                                      .read<PulpPlayerCubit>()
                                      .pulpPlayer
                                      .loadPlaylist(
                                          Playlist(
                                              tracks: state.tracks,
                                              title: 'History'),
                                          idx: index,
                                          doPlay: true);
                                },
                                onOptionsTap: () => showMoreBottomSheet(
                                    context, state.tracks[index]),
                              );
                            },
                          );
                  },
                ))),
      ),
    );
  }

  ListTile settingListTile(
      {required String title,
      required String subtitle,
      required IconData icon,
      VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(
        icon,
        size: 30,
        color: Default_Theme.primaryColor1,
      ),
      title: Text(
        title,
        style: const TextStyle(color: Default_Theme.primaryColor1, fontSize: 17)
            .merge(Default_Theme.secondoryTextStyleMedium),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
                color: Default_Theme.primaryColor1.withValues(alpha: 0.5),
                fontSize: 12.5)
            .merge(Default_Theme.secondoryTextStyleMedium),
      ),
      onTap: () {
        if (onTap != null) {
          onTap();
        }
      },
    );
  }
}
