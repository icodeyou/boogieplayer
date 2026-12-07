import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/favorite_controller.dart';
import 'package:boogieplayer/presentation/home/controller/home_controller.dart';
import 'package:boogieplayer/presentation/home/controller/player_controller.dart';
import 'package:boogieplayer/presentation/home/controller/player_state.dart';
import 'package:boogieplayer/presentation/home/view/mini_player_view.dart';
import 'package:boogieplayer/presentation/home/view/mode_tab_view.dart';
import 'package:boogieplayer/presentation/home/view/now_playing_view.dart';
import 'package:boogieplayer/presentation/home/view/player_button.dart';
import 'package:boogieplayer/presentation/home/view/queue_switch_view.dart';
import 'package:boogieplayer/presentation/home/view/song_list_view.dart';
import 'package:boogieplayer/presentation/home/view/tempo_picker_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pick a category, see its songs, tap one. The player sits at the bottom and
/// opens full screen.
///
/// Changing category never touches the music: what plays keeps its own
/// category and tempo until a song or the play button is tapped in another one.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _maxWidth = 480;

  final _searchController = TextEditingController();

  /// The category on screen, which is not always the one that plays.
  Mode _mode = Mode.start;

  /// All the songs of the category, or only its favorites.
  PlayQueue _view = PlayQueue.all;

  /// Songs un-hearted while the favorites are on screen: they stay listed
  /// until the view changes, so a mis-tap is easy to undo.
  Set<String> _lingering = {};
  String _query = '';
  bool _sheetOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectMode(Mode next) {
    if (next == _mode) {
      return;
    }
    setState(() {
      if (next.repertoire != _mode.repertoire) {
        _searchController.clear();
        _query = '';
      }
      _mode = next;
      _lingering = {};
    });
  }

  void _selectView(PlayQueue next) {
    if (next == _view) {
      return;
    }
    setState(() {
      _view = next;
      _lingering = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(FavoriteController.provider, (previous, next) {
      if (_view != PlayQueue.favorites || previous == null) {
        return;
      }
      final removed = previous.difference(next);
      if (removed.isNotEmpty) {
        setState(() => _lingering = {..._lingering, ...removed});
      }
    });
    final songsState = ref.watch(HomeController.provider);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: songsState.when(
            data: _buildPlayer,
            error: (error, stackTrace) => AppErrorView(
              errorTitle: t.common.error,
              errorMessage: t.homeScreen.loadError,
              retryButton: (
                label: t.common.retry,
                callback: () =>
                    ref.read(HomeController.provider.notifier).refresh(),
              ),
            ),
            loading: () => const Center(child: AppLoader.regular()),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer(List<Song> catalog) {
    final state = ref.watch(PlayerController.provider);
    final controller = ref.read(PlayerController.provider.notifier);
    final favorites = ref.watch(FavoriteController.provider);
    final mode = _mode;
    final view = _view;
    final song = state.song;
    final playingHere = song != null && state.mode == mode;
    // The big button is about what is on screen, category and view: it pauses
    // or resumes it when it is what plays, and starts it otherwise.
    final viewPlays = playingHere && state.queue == view;
    final pausable = state.playing && viewPlays;
    final sheetVisible = _sheetOpen && song != null;

    final all = [
      for (final item in catalog)
        if (item.repertoire == mode.repertoire) item,
    ];
    final favoriteCount = all.where((s) => favorites.contains(s.id)).length;
    final shown = switch (view) {
      PlayQueue.all => all,
      PlayQueue.favorites => [
        for (final item in all)
          if (favorites.contains(item.id) || _lingering.contains(item.id)) item,
      ],
    };
    final nothingToPlay =
        view == PlayQueue.favorites && favoriteCount == 0 && !pausable;
    final wanted = _query.trim().toLowerCase();
    final songs = wanted.isEmpty
        ? shown
        : [
            for (final item in shown)
              if ('${item.title} ${item.artist}'.toLowerCase().contains(wanted))
                item,
          ];
    final primary = ThemeColors.primary(context);

    return PopScope(
      canPop: !sheetVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _sheetOpen = false);
        }
      },
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Gap(ThemeSizes.l),
                Padding(
                  padding: ThemeSizes.sym(h: ThemeSizes.m),
                  child: Row(
                    children: [
                      Flexible(
                        child: AppText(
                          t.common.appName,
                          fontSize: ThemeFontSizes.l,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.55,
                          height: 1,
                          maxLines: 1,
                        ),
                      ),
                      AppText(
                        '.',
                        fontSize: ThemeFontSizes.l,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        color: primary,
                      ),
                    ],
                  ),
                ),
                const Gap(ThemeSizes.m),
                ModeTabView(selected: mode, onSelect: _selectMode),
                Padding(
                  padding: ThemeSizes.sym(h: ThemeSizes.m),
                  child: Column(
                    children: [
                      // The tempo bar and shuffle act on what is heard, so
                      // they show only on the tab whose song is the current
                      // one.
                      if (playingHere) ...[
                        const Gap(ThemeSizes.s),
                        TempoPickerView(mode: mode),
                      ],
                      const Gap(ThemeSizes.s),
                      Row(
                        spacing: ThemeSizes.xxs,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: QueueSwitchView(
                                selected: view,
                                allCount: all.length,
                                favoriteCount: favoriteCount,
                                onSelect: _selectView,
                              ),
                            ),
                          ),
                          if (playingHere)
                            _ShuffleButton(
                              active: state.shuffle,
                              onPressed: controller.toggleShuffle,
                            ),
                          PlayerPlayButton(
                            playing: pausable,
                            label: pausable ? t.player.pause : t.player.play,
                            onPressed: nothingToPlay
                                ? null
                                : () => viewPlays
                                      ? controller.toggle()
                                      : controller.playAny(mode, queue: view),
                            size: 52,
                            iconSize: 28,
                          ),
                        ],
                      ),
                      const Gap(ThemeSizes.xs),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: ThemeSizes.sym(h: ThemeSizes.m),
                        sliver: SliverToBoxAdapter(
                          child: _SearchField(
                            controller: _searchController,
                            hint: view == PlayQueue.favorites
                                ? t.homeScreen.searchFavorites
                                : t.homeScreen.search,
                            onChanged: (value) =>
                                setState(() => _query = value),
                          ),
                        ),
                      ),
                      if (view == PlayQueue.favorites && shown.isEmpty)
                        SliverPadding(
                          padding: ThemeSizes.sym(
                            h: ThemeSizes.xl,
                            v: ThemeSizes.xxxl,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _NoFavoriteView(
                              onBrowse: () => _selectView(PlayQueue.all),
                            ),
                          ),
                        )
                      else if (songs.isEmpty)
                        SliverPadding(
                          padding: ThemeSizes.sym(h: ThemeSizes.m, v: 48),
                          sliver: SliverToBoxAdapter(
                            child: AppText(
                              wanted.isEmpty
                                  ? switch (mode.speed) {
                                      Speed.slow => t.homeScreen.slowSongCount(
                                        count: 0,
                                      ),
                                      Speed.fast => t.homeScreen.fastSongCount(
                                        count: 0,
                                      ),
                                    }
                                  : view == PlayQueue.favorites
                                  ? t.homeScreen.noFavoriteMatch(
                                      query: _query.trim(),
                                    )
                                  : t.homeScreen.noMatch(query: _query.trim()),
                              fontSize: 14,
                              textAlign: TextAlign.center,
                              color: AppColors.muted,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            ThemeSizes.m,
                            ThemeSizes.xs,
                            ThemeSizes.m,
                            song == null ? ThemeSizes.m : 96,
                          ),
                          sliver: SongListView(
                            songs: songs,
                            currentId: playingHere ? song.id : null,
                            playing: state.playing,
                            onPick: (picked) =>
                                controller.play(mode, picked, queue: view),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (song != null)
            Positioned(
              left: ThemeSizes.xs,
              right: ThemeSizes.xs,
              bottom: ThemeSizes.xs,
              child: SafeArea(
                top: false,
                child: MiniPlayerView(
                  onOpen: () => setState(() => _sheetOpen = true),
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !sheetVisible,
              child: ExcludeSemantics(
                excluding: !sheetVisible,
                child: AnimatedSlide(
                  offset: sheetVisible ? Offset.zero : const Offset(0, 1),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  child: NowPlayingView(
                    onClose: () => setState(() => _sheetOpen = false),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShuffleButton extends StatelessWidget {
  const _ShuffleButton({required this.active, required this.onPressed});

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final primary = ThemeColors.primary(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        PlayerIconButton(
          icon: Icons.shuffle_rounded,
          label: t.player.shuffle,
          onPressed: onPressed,
          iconSize: 22,
          color: active ? primary : AppColors.muted,
        ),
        if (active)
          Positioned(
            bottom: ThemeSizes.xxs,
            child: Container(
              width: ThemeSizes.xxs,
              height: ThemeSizes.xxs,
              decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}

class _NoFavoriteView extends StatelessWidget {
  const _NoFavoriteView({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.sunken,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.favorite_border_rounded,
            size: 28,
            color: ThemeColors.primary(context),
          ),
        ),
        const Gap(ThemeSizes.m),
        AppText(
          t.homeScreen.noFavoriteTitle,
          fontSize: 17,
          bold: true,
          textAlign: TextAlign.center,
        ),
        const Gap(ThemeSizes.xxs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: AppText(
            t.homeScreen.noFavoriteMessage,
            fontSize: 14,
            textAlign: TextAlign.center,
            color: AppColors.muted,
          ),
        ),
        const Gap(ThemeSizes.l),
        Material(
          color: Colors.transparent,
          shape: const StadiumBorder(
            side: BorderSide(width: 1.5, color: AppColors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onBrowse,
            child: Padding(
              padding: ThemeSizes.sym(h: ThemeSizes.l, v: 10),
              child: AppText(
                t.homeScreen.browseAll,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final onBackground = ThemeColors.onBackground(context);
    return Container(
      height: 44,
      padding: ThemeSizes.sym(h: ThemeSizes.s),
      decoration: BoxDecoration(
        color: AppColors.sunken,
        borderRadius: const Radius.circular(ThemeSizes.s).asBorderRadius,
      ),
      child: Row(
        spacing: ThemeSizes.xs,
        children: [
          const Icon(Icons.search_rounded, size: 18, color: AppColors.muted),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              cursorColor: ThemeColors.primary(context),
              style: TextStyle(fontSize: ThemeFontSizes.s, color: onBackground),
              // `collapsed` only clears `border`: without this, the theme's
              // `enabledBorder` outline is still drawn around the field.
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: ThemeFontSizes.s,
                  color: AppColors.muted,
                ),
              ).copyWith(enabledBorder: InputBorder.none),
            ),
          ),
        ],
      ),
    );
  }
}
