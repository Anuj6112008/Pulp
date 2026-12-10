import 'dart:async';

import 'package:Pulp/services/pulp_player.dart';
import 'package:bloc/bloc.dart';
import 'package:rxdart/rxdart.dart';
part 'pulp_player_state.dart';

class PulpPlayerCubit extends Cubit<PulpPlayerState> {
  final PulpMusicPlayer pulpPlayer;
  late ValueStream<ProgressBarStreams> progressStreams;

  PulpPlayerCubit(this.pulpPlayer)
      : super(PulpPlayerState(isReady: true)) {
    pulpPlayer.syncPublicState();
    _setupProgressStreams();
  }

  void switchShowLyrics({bool? value}) {
    emit(PulpPlayerState(
        isReady: true, showLyrics: value ?? !state.showLyrics));
  }

  void _setupProgressStreams() {
    // Must stay connected for the cubit's lifetime. Do NOT use
    // shareValueSeeded()/refCount(): the mini player and the full player hand
    // the stream over in the same frame (see PlayerViewActivity), so the
    // listener count briefly hits zero, and refCount() then cancels the source
    // and closes the subject for good. Every later listener only gets the
    // last cached value: the progress bar freezes while audio keeps playing.
    final connectable = Rx.combineLatest4(
      Rx.defer(() => pulpPlayer.engine.positionStream, reusable: true),
      Rx.defer(() => pulpPlayer.engine.durationStream, reusable: true),
      Rx.defer(() => pulpPlayer.engine.bufferedStream, reusable: true),
      Rx.defer(() => pulpPlayer.engine.playingStream, reusable: true),
      (Duration position, Duration duration, Duration buffered, bool playing) =>
          ProgressBarStreams(
        position: position,
        duration: duration,
        buffered: buffered,
        isPlaying: playing,
      ),
    ).publishValueSeeded(
      ProgressBarStreams(
        position: Duration.zero,
        duration: Duration.zero,
        buffered: Duration.zero,
        isPlaying: false,
      ),
    );
    _progressConnection = connectable.connect();
    progressStreams = connectable;
  }

  StreamSubscription<ProgressBarStreams>? _progressConnection;

  @override
  Future<void> close() async {
    // Intentionally does NOT stop the player.
    // The AudioService foreground service manages its own lifecycle via
    // onTaskRemoved() / onNotificationDeleted().
    await _progressConnection?.cancel();
    return super.close();
  }
}
