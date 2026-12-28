import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../data/providers/manga_provider.dart';
import '../../l10n/app_localizations.dart';
import '../downloads/downloads_screen.dart';
import '../settings/settings_providers.dart';
import 'reader_page_view.dart';
import 'reader_providers.dart';

/// Full-featured Viñeta reader:
/// - Vertical continuous and paginated modes.
/// - RTL / LTR reading direction.
/// - Fullscreen immersive chrome with tap zones.
/// - Cached/offline images with prefetch, retry, and At-Home node refresh.
/// - Debounced automatic progress save/restore + History recording.
/// - Previous / next chapter navigation & hardware volume-key paging.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.chapterId,
    this.mangaId,
    this.startPage = 0,
    this.isOffline = false,
  });

  final String chapterId;
  final String? mangaId;
  final int startPage;
  final bool isOffline;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  PageController? _pageController;

  bool _prefsInitialized = false;
  bool _progressRestored = false;
  bool _chromeVisible = false;
  bool _forceRefreshAtHome = false;

  bool _vertical = true;
  bool _rtl = true;
  bool _dataSaver = false;
  bool _volumeKeys = false;

  int _currentPage = 0;
  int _totalPages = 0;
  double _lastScrollOffset = 0;

  Timer? _saveDebounce;
  bool _historyLogged = false;

  String get _effectiveMangaId => widget.mangaId ?? '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onVerticalScroll);
    _currentPage = widget.startPage;
    unawaited(_applySystemUi());
    unawaited(_bootstrapPrefsAndProgress());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(_flushProgress());
    }
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    unawaited(_flushProgress());
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.removeListener(_onVerticalScroll);
    _scrollController.dispose();
    _pageController?.dispose();
    _focusNode.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  Future<void> _applySystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(
      _chromeVisible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
  }

  Future<void> _bootstrapPrefsAndProgress() async {
    final db = ref.read(appDatabaseProvider);
    final settings = await ref.read(appSettingsProvider.future);
    final mangaPref = _effectiveMangaId.isEmpty
        ? null
        : await db.getReaderPrefs(_effectiveMangaId);
    final savedProgress = await db.watchChapterProgress(widget.chapterId).first;

    if (!mounted) return;
    setState(() {
      _vertical = mangaPref != null
          ? mangaPref.readerMode != 'paginated'
          : settings.isVertical;
      _rtl = mangaPref != null
          ? mangaPref.direction != 'ltr'
          : settings.isRtl;
      _dataSaver = mangaPref != null
          ? mangaPref.quality == 'data-saver'
          : settings.isDataSaver;
      _volumeKeys = settings.volumeKeysPaging;
      _prefsInitialized = true;

      if (widget.startPage > 0) {
        _currentPage = widget.startPage;
      } else if (savedProgress != null && !savedProgress.isCompleted) {
        _currentPage = savedProgress.pageIndex;
        _lastScrollOffset = savedProgress.scrollOffset;
      }
      _pageController = PageController(initialPage: _currentPage);
    });
  }

  void _restoreScrollIfNeeded() {
    if (_progressRestored || !_vertical || _lastScrollOffset <= 0) return;
    _progressRestored = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(_lastScrollOffset.clamp(0.0, max));
    });
  }

  void _onVerticalScroll() {
    if (!_scrollController.hasClients || _totalPages <= 0) return;
    _lastScrollOffset = _scrollController.offset;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final estimated = ((_lastScrollOffset / max) * (_totalPages - 1)).round();
    if (estimated != _currentPage) {
      setState(() => _currentPage = estimated.clamp(0, _totalPages - 1));
    }
    _scheduleProgressSave();
  }

  void _scheduleProgressSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(_flushProgress());
    });
  }

  Future<void> _flushProgress() async {
    if (_totalPages <= 0) return;
    final db = ref.read(appDatabaseProvider);
    final recordHist = !_historyLogged;
    _historyLogged = true;
    await persistReadingState(
      db,
      chapterId: widget.chapterId,
      mangaId: _effectiveMangaId,
      pageIndex: _currentPage,
      totalPages: _totalPages,
      scrollOffset: _lastScrollOffset,
      recordHistory: recordHist,
    );
  }

  Future<void> _persistMangaPrefs() async {
    if (_effectiveMangaId.isEmpty) return;
    await ref.read(appDatabaseProvider).saveReaderPrefs(
      MangaReaderPrefsCompanion(
        mangaId: Value(_effectiveMangaId),
        readerMode: Value(_vertical ? 'vertical' : 'paginated'),
        direction: Value(_rtl ? 'rtl' : 'ltr'),
        quality: Value(_dataSaver ? 'data-saver' : 'data'),
      ),
    );
  }

  void _toggleChrome() {
    setState(() => _chromeVisible = !_chromeVisible);
    unawaited(_applySystemUi());
  }

  void _stepPage(int delta) {
    if (_totalPages <= 0) return;
    if (_vertical) {
      if (!_scrollController.hasClients) return;
      final viewport = _scrollController.position.viewportDimension;
      final target = (_scrollController.offset + delta * viewport * 0.85).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      unawaited(
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
      return;
    }

    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    final next = (_currentPage + delta).clamp(0, _totalPages - 1);
    unawaited(
      controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      ),
    );
  }

  void _jumpToPage(int index) {
    if (_totalPages <= 0) return;
    final clamped = index.clamp(0, _totalPages - 1);
    setState(() => _currentPage = clamped);
    if (_vertical) {
      if (_scrollController.hasClients) {
        final max = _scrollController.position.maxScrollExtent;
        final ratio = _totalPages <= 1 ? 0.0 : clamped / (_totalPages - 1);
        _scrollController.jumpTo(max * ratio);
      }
    } else {
      _pageController?.jumpToPage(clamped);
    }
    _scheduleProgressSave();
  }

  void _prefetchWindow(List<String> urls, Map<int, String> offlineMap) {
    final start = (_currentPage - 1).clamp(0, urls.length - 1);
    final end = (_currentPage + 2).clamp(0, urls.length - 1);
    for (var i = start; i <= end; i++) {
      if (i == _currentPage) continue;
      unawaited(
        ref.read(
          readerPageBytesProvider((
            url: urls[i],
            offlineLocalPath: offlineMap[i],
            forceNetwork: false,
          )).future,
        ),
      );
    }
  }

  void _openSibling(ChapterSummary target) {
    unawaited(_flushProgress());
    final query = Uri(
      queryParameters: {
        if (_effectiveMangaId.isNotEmpty) 'mangaId': _effectiveMangaId,
      },
    ).query;
    context.pushReplacement('/reader/${target.id}${query.isEmpty ? '' : '?$query'}');
  }

  void _handleKeyEvent(KeyEvent event) {
    if (!_volumeKeys || event is! KeyDownEvent) return;
    if (event.logicalKey == LogicalKeyboardKey.audioVolumeDown) {
      _stepPage(1);
    } else if (event.logicalKey == LogicalKeyboardKey.audioVolumeUp) {
      _stepPage(-1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offlineAsync = ref.watch(offlineChapterPagesProvider(widget.chapterId));
    final cachedAsync = ref.watch(cachedChaptersProvider);
    final cachedEntry = ref.watch(
      cachedChaptersByIdProvider.select((map) => map[widget.chapterId]),
    );
    final offlineMap = offlineAsync.value ?? const <int, String>{};
    final offlineReady = !offlineAsync.isLoading && !cachedAsync.isLoading;
    final hasCompleteDownload =
        cachedEntry?.status == 'completed' &&
        (cachedEntry?.totalPages ?? 0) > 0 &&
        offlineMap.length >= cachedEntry!.totalPages;
    final siblingsAsync = ref.watch(
      chapterSiblingsProvider((
        mangaId: _effectiveMangaId,
        chapterId: widget.chapterId,
      )),
    );
    final siblings = siblingsAsync.value;

    final useOfflineOnly =
        hasCompleteDownload || (widget.isOffline && offlineMap.isNotEmpty);
    final pagesAsync = (!offlineReady || useOfflineOnly)
        ? null
        : ref.watch(
            readerChapterPagesProvider((
              chapterId: widget.chapterId,
              forceRefresh: _forceRefreshAtHome,
            )),
          );

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: !_prefsInitialized || !offlineReady
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              )
            : Stack(
                children: [
                  Positioned.fill(
                    child: useOfflineOnly
                        ? _buildReaderCanvas(
                            urls: List.generate(
                              offlineMap.length,
                              (i) => 'offline://${widget.chapterId}/$i',
                            ),
                            offlineMap: offlineMap,
                            siblings: siblings,
                          )
                        : pagesAsync!.when(
                            data: (pages) {
                              final urls = pages.urlsFor(dataSaver: _dataSaver);
                              return _buildReaderCanvas(
                                urls: urls,
                                offlineMap: offlineMap,
                                siblings: siblings,
                              );
                            },
                            loading: () => const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.accent,
                              ),
                            ),
                            error: (err, _) => VinetaEmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: l10n.errorGeneric,
                              subtitle: '$err',
                              action: FilledButton.icon(
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(l10n.commonRetry),
                                onPressed: () => setState(() {
                                  _forceRefreshAtHome = true;
                                  ref.invalidate(
                                    readerChapterPagesProvider((
                                      chapterId: widget.chapterId,
                                      forceRefresh: true,
                                    )),
                                  );
                                }),
                              ),
                            ),
                          ),
                  ),
                  // Subtle floating page badge while reading fullscreen
                  if (!_chromeVisible && _totalPages > 0)
                    Positioned(
                      right: AppSpacing.md,
                      bottom: MediaQuery.of(context).padding.bottom + AppSpacing.md,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${_currentPage + 1} / $_totalPages',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Top chrome overlay
                  if (_chromeVisible) _buildTopBar(context, l10n),
                  // Bottom chrome overlay
                  if (_chromeVisible && _totalPages > 0)
                    _buildBottomBar(context, l10n, siblings),
                ],
              ),
      ),
    );
  }

  Widget _buildReaderCanvas({
    required List<String> urls,
    required Map<int, String> offlineMap,
    required ChapterSiblings? siblings,
  }) {
    if (urls.isEmpty) {
      return const VinetaEmptyState(
        icon: Icons.menu_book_outlined,
        title: 'Capítulo sin páginas',
        subtitle: 'Este capítulo no tiene imágenes disponibles.',
      );
    }

    if (_totalPages != urls.length) {
      _totalPages = urls.length;
      if (_currentPage >= _totalPages) {
        _currentPage = _totalPages - 1;
      }
      _scheduleProgressSave();
    }
    _prefetchWindow(urls, offlineMap);
    _restoreScrollIfNeeded();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: (details) {
        final width = MediaQuery.of(context).size.width;
        final x = details.globalPosition.dx;
        if (x < width * 0.3) {
          _stepPage(_rtl ? 1 : -1);
        } else if (x > width * 0.7) {
          _stepPage(_rtl ? -1 : 1);
        } else {
          _toggleChrome();
        }
      },
      child: _vertical
          ? InteractiveViewer(
              minScale: 1,
              maxScale: 3.5,
              panEnabled: false,
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.zero,
                itemCount: urls.length + (siblings?.next != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == urls.length) {
                    return _buildNextChapterFooter(siblings!.next!);
                  }
                  return ReaderPageImage(
                    pageIndex: index,
                    url: urls[index],
                    offlineLocalPath: offlineMap[index],
                    fitWidth: true,
                    onRefreshAtHome: () =>
                        setState(() => _forceRefreshAtHome = true),
                  );
                },
              ),
            )
          : PageView.builder(
              controller: _pageController,
              reverse: _rtl,
              itemCount: urls.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                _scheduleProgressSave();
              },
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: ReaderPageImage(
                      pageIndex: index,
                      url: urls[index],
                      offlineLocalPath: offlineMap[index],
                      fitWidth: false,
                      onRefreshAtHome: () =>
                          setState(() => _forceRefreshAtHome = true),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildNextChapterFooter(ChapterSummary next) {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.xl),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            'Fin del capítulo',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            icon: const Icon(Icons.skip_next_rounded),
            label: Text(
              next.chapterNumber != null
                  ? 'Siguiente: Cap. ${next.chapterNumber}'
                  : 'Siguiente capítulo',
            ),
            onPressed: () => _openSibling(next),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, AppLocalizations l10n) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.94),
          border: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.pop(),
            ),
            Expanded(
              child: Text(
                l10n.readerTitle,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: _dataSaver
                  ? l10n.settingsQualityDataSaver
                  : l10n.settingsQualityData,
              icon: Icon(
                _dataSaver
                    ? Icons.data_saver_on_rounded
                    : Icons.high_quality_outlined,
                color: _dataSaver ? AppColors.accent : AppColors.textPrimary,
              ),
              onPressed: () {
                setState(() => _dataSaver = !_dataSaver);
                unawaited(_persistMangaPrefs());
              },
            ),
            IconButton(
              tooltip: _vertical
                  ? l10n.readerModeVertical
                  : l10n.readerModePaginated,
              icon: Icon(
                _vertical
                    ? Icons.view_day_outlined
                    : Icons.auto_stories_outlined,
              ),
              onPressed: () {
                setState(() {
                  _vertical = !_vertical;
                  _pageController ??= PageController(initialPage: _currentPage);
                });
                unawaited(_persistMangaPrefs());
              },
            ),
            IconButton(
              tooltip: _rtl ? l10n.readerDirectionRtl : l10n.readerDirectionLtr,
              icon: Icon(
                _rtl
                    ? Icons.format_textdirection_r_to_l_rounded
                    : Icons.format_textdirection_l_to_r_rounded,
              ),
              onPressed: () {
                setState(() => _rtl = !_rtl);
                unawaited(_persistMangaPrefs());
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    ChapterSiblings? siblings,
  ) {
    final maxIndex = (_totalPages - 1).clamp(0, 99999);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          MediaQuery.of(context).padding.bottom + AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.94),
          border: const Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Capítulo anterior',
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: siblings?.previous == null
                  ? null
                  : () => _openSibling(siblings!.previous!),
            ),
            Expanded(
              child: Directionality(
                textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
                child: Slider(
                  value: _currentPage.toDouble().clamp(0, maxIndex.toDouble()),
                  min: 0,
                  max: maxIndex > 0 ? maxIndex.toDouble() : 1,
                  activeColor: AppColors.accent,
                  inactiveColor: AppColors.border,
                  onChanged: maxIndex == 0
                      ? null
                      : (v) => _jumpToPage(v.round()),
                ),
              ),
            ),
            Text(
              '${_currentPage + 1}/$_totalPages',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              tooltip: 'Siguiente capítulo',
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: siblings?.next == null
                  ? null
                  : () => _openSibling(siblings!.next!),
            ),
          ],
        ),
      ),
    );
  }
}
