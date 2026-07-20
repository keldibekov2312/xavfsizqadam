import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:video_player/video_player.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';

// ── Pastel palette ────────────────────────────────────────────────────────────
const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
const _surface = Colors.white;
const _ink = Color(0xFF1C1B33);
const _inkMuted = Color(0xFF6B6A85);
const _lavender = Color(0xFFE7DEFF);
const _lavenderDeep = Color(0xFF7C5CFF);
const _peach = Color(0xFFFFD9C2);
const _peachDeep = Color(0xFFFF7A45);
const _mint = Color(0xFFCFF4E0);
const _mintDeep = Color(0xFF14B37C);
const _sky = Color(0xFFD5EAFF);
const _skyDeep = Color(0xFF2E7BFF);
const _rose = Color(0xFFFFD6E4);
const _roseDeep = Color(0xFFE24A7A);
const _amber = Color(0xFFFFEFC2);
const _amberDeep = Color(0xFFE59400);

class SectionDetailPage extends StatefulWidget {
  final int sectionId;
  final String deviceHash;
  final int? userId;
  final String? recoveryToken;

  const SectionDetailPage({
    super.key,
    required this.sectionId,
    required this.deviceHash,
    this.userId,
    this.recoveryToken,
  });

  @override
  State<SectionDetailPage> createState() => _SectionDetailPageState();
}

class _SectionDetailPageState extends State<SectionDetailPage>
    with WidgetsBindingObserver {
  SectionDto? _section;
  bool _isLoading = true;

  // Video management
  final Map<int, VideoPlayerController> _vpControllers = {};
  final Map<int, ChewieController> _chewieControllers = {};
  final Map<int, bool> _initialized = {};
  final Set<int> _watched = {};
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Per-video likes
  final Map<int, int> _likesCount = {};
  final Map<int, bool> _likedByDevice = {};
  bool _isLiking = false;

  // Per-video comments
  final Map<int, List<CommentDto>> _commentsMap = {};
  final Map<int, Set<int>> _ownerCommentIdsMap = {};

  // Inline quiz state (for no-video layout)
  final Map<int, String> _inlineAnswers = {};
  QuizAttemptResult? _inlineResult;
  bool _inlineSubmitting = false;
  String? _inlineError;
  int _inlineAttempt = 0;

  // Convenience getters for current video
  int get _totalLikes => _likesCount[_currentVideoId] ?? 0;
  bool get _currentLiked => _likedByDevice[_currentVideoId] ?? false;
  List<CommentDto> get _comments => _commentsMap[_currentVideoId] ?? [];
  Set<int> get _ownerCommentIds => _ownerCommentIdsMap[_currentVideoId] ?? {};

  Timer? _refreshTimer;
  static const _refreshInterval = Duration(minutes: 15);
  StreamSubscription<AudioInterruptionEvent>? _audioInterruptionSub;

  List<String> get _videos => _section?.videoUrls ?? [];
  List<SectionVideoDto> get _videoList => _section?.videos ?? [];
  int? get _currentVideoId =>
      _videoList.isNotEmpty && _currentPage < _videoList.length
          ? _videoList[_currentPage].id
          : (_videoList.isNotEmpty ? _videoList.first.id : null);
  bool get _allWatched =>
      _videos.isEmpty || _watched.length >= _videos.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _initAudioSession();
    _loadData();
  }

  Future<void> _initAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionMode: AVAudioSessionMode.moviePlayback,
      avAudioSessionRouteSharingPolicy:
          AVAudioSessionRouteSharingPolicy.defaultPolicy,
      avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.movie,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
      androidWillPauseWhenDucked: false,
    ));
    await session.setActive(true);

    _audioInterruptionSub = session.interruptionEventStream.listen((event) {
      if (!mounted) return;
      if (event.begin) {
        switch (event.type) {
          case AudioInterruptionType.duck:
            // SMS, Telegram, Instagram xabarlari — ovoz pasaysin, video davom etsin
            _vpControllers[_currentPage]?.setVolume(0.3);
            break;
          case AudioInterruptionType.pause:
          case AudioInterruptionType.unknown:
            // Qo'ng'iroq — videoni to'xtat
            _vpControllers[_currentPage]?.pause();
            break;
        }
      } else {
        // Interruption tugadi — ovozni tiklash
        _vpControllers[_currentPage]?.setVolume(1.0);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _audioInterruptionSub?.cancel();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _pageController.dispose();
    for (final cc in _chewieControllers.values) cc.dispose();
    for (final vpc in _vpControllers.values) vpc.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startRefreshTimer();
      _vpControllers[_currentPage]?.setVolume(1.0);
    } else if (state == AppLifecycleState.paused) {
      _refreshTimer?.cancel();
      _vpControllers[_currentPage]?.pause();
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer =
        Timer.periodic(_refreshInterval, (_) => _checkForUpdates());
  }

  Future<void> _checkForUpdates() async {
    final updated = await ApiService.getSectionDetail(
        widget.sectionId, widget.deviceHash);
    if (!mounted || updated == null) return;

    final oldUrls = _section?.videoUrls ?? [];
    final newUrls = updated.videoUrls;
    final hasNewVideos = newUrls.length > oldUrls.length ||
        newUrls.any((u) => !oldUrls.contains(u));

    if (hasNewVideos) {
      setState(() => _section = updated);
      // Init controllers for newly added videos
      for (int i = oldUrls.length; i < newUrls.length; i++) {
        _initController(i);
      }
    } else if (updated.contentText != _section?.contentText ||
        updated.quizzes.length != (_section?.quizzes.length ?? 0)) {
      setState(() => _section = updated);
    }
  }

  Future<void> _loadData() async {
    final section =
        await ApiService.getSectionDetail(widget.sectionId, widget.deviceHash);

    if (!mounted) return;
    setState(() {
      _section = section;
      _isLoading = false;
    });

    // Load likes/comments for the first video
    await _loadVideoData(_currentVideoId);

    if (_videos.isNotEmpty) {
      _initController(0);
      if (_videos.length > 1) _initController(1);
    }
    _startRefreshTimer();
  }

  /// Lazily fetches likes & comments for [videoId] if not already cached.
  Future<void> _loadVideoData(int? videoId, {bool force = false}) async {
    if (videoId == null) return;
    if (!force && _likesCount.containsKey(videoId)) return;

    final likes = await ApiService.getLikes(videoId, widget.deviceHash);
    final commentsResp =
        await ApiService.getComments(videoId, widget.deviceHash);

    if (!mounted) return;
    setState(() {
      _likesCount[videoId] = likes?.totalLikes ?? 0;
      _likedByDevice[videoId] = likes?.likedByDevice ?? false;
      _commentsMap[videoId] = commentsResp?.comments ?? [];
      _ownerCommentIdsMap[videoId] =
          commentsResp?.ownerCommentIds.toSet() ?? {};
    });
  }

  String _resolveUrl(String url) {
    if (!url.startsWith('http')) return '${ApiService.baseUrl}$url';
    // Replace localhost/127.0.0.1 with the configured baseUrl host
    // so emulator can reach the host machine correctly
    final base = Uri.parse(ApiService.baseUrl);
    return url
        .replaceFirst('http://localhost:', 'http://${base.host}:')
        .replaceFirst('http://127.0.0.1:', 'http://${base.host}:');
  }

  void _initController(int index) {
    if (_initialized.containsKey(index)) return;
    if (index < 0 || index >= _videos.length) return;

    _initialized[index] = false;
    final vpc = VideoPlayerController.networkUrl(
      Uri.parse(_resolveUrl(_videos[index])),
    );
    _vpControllers[index] = vpc;

    vpc.initialize().then((_) {
      if (!mounted) return;
      vpc.setVolume(1.0);
      vpc.addListener(() => _onVideoProgress(index, vpc));
      final cc = ChewieController(
        videoPlayerController: vpc,
        autoPlay: index == _currentPage,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: _mintDeep,
          handleColor: _mintDeep,
          backgroundColor: _bg,
          bufferedColor: _inkMuted,
        ),
      );
      _chewieControllers[index] = cc;
      _initialized[index] = true;
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() => _initialized[index] = true);
    });
  }

  void _onVideoProgress(int index, VideoPlayerController vpc) {
    if (!vpc.value.isInitialized) return;
    final dur = vpc.value.duration;
    final pos = vpc.value.position;
    if (dur.inSeconds > 0 && pos.inSeconds >= dur.inSeconds - 1) {
      if (!_watched.contains(index) && mounted) {
        setState(() => _watched.add(index));
      }
    }
  }

  void _onPageChanged(int newIndex) {
    _vpControllers[_currentPage]?.pause();

    if (_initialized[newIndex] == true) {
      _vpControllers[newIndex]?.setVolume(1.0);
      _vpControllers[newIndex]?.play();
    }

    _initController(newIndex + 1);
    _initController(newIndex - 1);

    // Dispose controllers far from current page
    final toDispose = _vpControllers.keys
        .where((i) => i < newIndex - 1 || i > newIndex + 1)
        .toList();
    for (final i in toDispose) {
      _chewieControllers[i]?.dispose();
      _vpControllers[i]?.dispose();
      _chewieControllers.remove(i);
      _vpControllers.remove(i);
      _initialized.remove(i);
    }

    setState(() => _currentPage = newIndex);
    _loadVideoData(_currentVideoId);
  }

  Future<void> _toggleLike() async {
    final vid = _currentVideoId;
    if (_isLiking || vid == null) return;
    setState(() => _isLiking = true);
    final result =
        await ApiService.toggleLike(vid, widget.deviceHash);
    if (mounted && result != null) {
      setState(() {
        _likesCount[vid] = result.totalLikes;
        _likedByDevice[vid] = result.liked;
      });
    }
    if (mounted) setState(() => _isLiking = false);
  }

  void _openComments() {
    if (_currentVideoId == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      barrierColor: Colors.black54,
      backgroundColor: Colors.transparent,
      builder: (_) {
          final vid = _currentVideoId!;
          return _CommentsSheet(
            comments: _comments,
            ownerCommentIds: _ownerCommentIds,
            videoId: vid,
            deviceHash: widget.deviceHash,
            onCommentAdded: (c) => setState(() {
              _commentsMap[vid] = [c, ...(_commentsMap[vid] ?? [])];
              _ownerCommentIdsMap[vid] = {...(_ownerCommentIdsMap[vid] ?? {}), c.id};
            }),
            onCommentDeleted: (id) => setState(() {
              _commentsMap[vid] = (_commentsMap[vid] ?? []).where((c) => c.id != id).toList();
              final ids = {...(_ownerCommentIdsMap[vid] ?? {})}..remove(id);
              _ownerCommentIdsMap[vid] = ids;
            }),
            onCommentsRefreshed: (list, ownerIds) => setState(() {
              _commentsMap[vid] = list;
              _ownerCommentIdsMap[vid] = ownerIds;
            }),
          );
      },
    );
  }

  void _openContent() {
    final text = _section?.contentText;
    if (text == null || text.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ContentSheet(content: text),
    );
  }

  void _goToQuiz() {
    if (_section == null || _section!.quizzes.isEmpty) return;
    _vpControllers[_currentPage]?.pause();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _QuizPage(
          quizzes: _section!.quizzes,
          deviceHash: widget.deviceHash,
          sectionId: widget.sectionId,
          userId: widget.userId,
          recoveryToken: widget.recoveryToken,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _lavenderDeep)),
      );
    }
    if (_section == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          iconTheme: IconThemeData(color: _ink),
        ),
        body: Center(
          child: Text('Dars yuklanmadi',
              style: TextStyle(color: _inkMuted)),
        ),
      );
    }
    if (_videos.isEmpty) return _buildNoVideoLayout();

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // Vertical video reel
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: _videos.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (_, i) => _buildVideoPage(i),
          ),

          // Top: back + title + counter
          _buildTopOverlay(),

          // Right: like, comment, content
          _buildRightOverlay(),

          // Bottom: dots + "Testga o'tish"
          _buildBottomOverlay(),
        ],
      ),
    );
  }

  Widget _buildVideoPage(int index) {
    final isInit = _initialized[index] == true;
    final cc = _chewieControllers[index];

    return Container(
      color: _bg,
      child: isInit && cc != null
          ? Chewie(controller: cc)
          : Center(
              child: CircularProgressIndicator(
                  color: _lavenderDeep, strokeWidth: 2),
            ),
    );
  }

  Widget _buildTopOverlay() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding:
                EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    _section!.titleUz,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      shadows: [
                        Shadow(blurRadius: 4, color: Colors.black54)
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(right: 16.w),
                  child: Text(
                    '${_currentPage + 1} / ${_videos.length}',
                    style: TextStyle(
                        color: Colors.white, fontSize: 13.sp),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRightOverlay() {
    final hasContent = _section?.contentText != null &&
        _section!.contentText!.isNotEmpty;
    return Positioned(
      right: 12,
      bottom: 120,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionButton(
            icon: _currentLiked
                ? Icons.favorite
                : Icons.favorite_border,
            color: _currentLiked ? _roseDeep : Colors.white,
            label: '$_totalLikes',
            onTap: _isLiking ? null : _toggleLike,
          ),
          SizedBox(height: 20.h),
          _ActionButton(
            icon: Icons.comment_rounded,
            color: Colors.white,
            label: '${_comments.length}',
            onTap: _openComments,
          ),
          if (hasContent) ...[
            SizedBox(height: 20.h),
            _ActionButton(
              icon: Icons.article_outlined,
              color: Colors.white,
              label: 'Matn',
              onTap: _openContent,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomOverlay() {
    final hasQuiz = _section != null && _section!.quizzes.isNotEmpty;
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 36.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Video name
            if (_videoList.isNotEmpty &&
                _currentPage < _videoList.length &&
                _videoList[_currentPage].name.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: Text(
                  _videoList[_currentPage].name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(blurRadius: 4, color: Colors.black54),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

            // Page dots
            if (_videos.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _videos.length,
                  (i) => AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    margin: EdgeInsets.symmetric(horizontal: 3.w),
                    width: i == _currentPage ? 16 : 6,
                    height: 6.h,
                    decoration: BoxDecoration(
                      color: i == _currentPage
                          ? Colors.white
                          : _inkMuted,
                      borderRadius: BorderRadius.circular(3.r),
                    ),
                  ),
                ),
              ),

            // "Testga o'tish" — faqat oxirgi videoda ko'rinadi
            if (hasQuiz && _currentPage == _videos.length - 1) ...[
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _goToQuiz,
                  icon: Icon(Icons.quiz_rounded, color: Colors.white),
                  label: Text(
                    "Testga o'tish",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lavenderDeep,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Videosiz klassik tartib ─────────────────────────────────────────────────

  Widget _buildNoVideoLayout() {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: _ink),
        title: Text(
          _section!.titleUz,
          style: TextStyle(
            color: _ink,
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_currentVideoId != null) _buildLikesBar(),
            if (_section!.contentText != null &&
                _section!.contentText!.isNotEmpty)
              _buildContent(),
            if (_section!.quizzes.isNotEmpty)
              _buildInlineQuizSection(),
            if (_currentVideoId != null) _buildCommentsSection(),
            SizedBox(height: 40.h),
          ],
        ),
      ),
    );
  }

  bool get _inlineAllAnswered =>
      _section!.quizzes.every((q) => _inlineAnswers.containsKey(q.id));

  Future<void> _submitInlineQuizzes() async {
    setState(() { _inlineSubmitting = true; _inlineError = null; });
    final items = _inlineAnswers.entries
        .map((e) => QuizAnswerItem(quizId: e.key, selectedOption: e.value))
        .toList();
    final res = await ApiService.submitSectionQuizAttempt(
      widget.sectionId, items,
      userId: widget.userId,
      recoveryToken: widget.recoveryToken,
      deviceHash: widget.deviceHash,
    );
    if (!mounted) return;
    if (res.data != null) {
      setState(() { _inlineResult = res.data; _inlineSubmitting = false; });
    } else {
      setState(() {
        _inlineError = res.error ?? 'Xatolik. Qayta urinib ko\'ring.';
        _inlineSubmitting = false;
      });
    }
  }

  void _retryInline() {
    setState(() {
      _inlineAnswers.clear();
      _inlineResult = null;
      _inlineError = null;
      _inlineAttempt++;
    });
  }

  Widget _buildInlineQuizSection() {
    final quizzes = _section!.quizzes;
    final result = _inlineResult;
    final color = (result?.passed ?? false) ? _mintDeep : _roseDeep;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 8.h),
          ...quizzes.asMap().entries.map((entry) {
            final index = entry.key;
            final quiz = entry.value;
            return Column(
              children: [
                if (quizzes.length > 1)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: Text(
                      '${index + 1} / ${quizzes.length}',
                      style: TextStyle(color: _inkMuted, fontSize: 13.sp),
                      textAlign: TextAlign.center,
                    ),
                  ),
                _QuizWidget(
                  key: ValueKey('inline_${quiz.id}_$_inlineAttempt'),
                  quiz: quiz,
                  onAnswered: result == null
                      ? (id, opt) => setState(() => _inlineAnswers[id] = opt)
                      : null,
                ),
                if (index < quizzes.length - 1) SizedBox(height: 16.h),
              ],
            );
          }),
          SizedBox(height: 16.h),
          if (result != null) ...[
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        result.passed
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: color,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          result.passed ? 'Test o\'tildi!' : 'Muvaffaqiyatsiz',
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.sp),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    '${result.correctCount}/${result.totalCount} to\'g\'ri  |  '
                    'Ball: ${result.scorePct}%',
                    style: TextStyle(color: _inkMuted, fontSize: 13.sp),
                  ),
                  if (!result.passed && result.attemptsLeft > 0) ...[
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _retryInline,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _lavenderDeep,
                          side: BorderSide(color: _lavenderDeep),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r)),
                        ),
                        child: Text('Qayta urinish',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            if (_inlineError != null)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Text(_inlineError!,
                    style: TextStyle(color: _roseDeep, fontSize: 13.sp),
                    textAlign: TextAlign.center),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (!_inlineAllAnswered || _inlineSubmitting)
                    ? null
                    : _submitInlineQuizzes,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  disabledBackgroundColor: _bg,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: _inlineSubmitting
                    ? SizedBox(
                        height: 20.h,
                        width: 20.w,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(
                        _inlineAllAnswered
                            ? 'Natijani ko\'rish'
                            : 'Barcha savollarga javob bering',
                        style: TextStyle(
                            color: _inlineAllAnswered ? Colors.white : _inkMuted,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold)),
              ),
            ),
          ],
          SizedBox(height: 8.h),
        ],
      ),
    );
  }

  Widget _buildLikesBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: _isLiking ? null : _toggleLike,
            child: AnimatedContainer(
              duration: Duration(milliseconds: 200),
              padding:
                  EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: _currentLiked
                    ? _roseDeep.withValues(alpha: 0.15)
                    : _bg,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color:
                      _currentLiked ? _roseDeep : _bg,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _currentLiked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color:
                        _currentLiked ? _roseDeep : _inkMuted,
                    size: 18.sp,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    '$_totalLikes',
                    style: TextStyle(
                      color: _currentLiked
                          ? _roseDeep
                          : _inkMuted,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 12.w),
          GestureDetector(
            onTap: _openComments,
            child: Container(
              padding:
                  EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: _bg),
              ),
              child: Row(
                children: [
                  Icon(Icons.comment_rounded,
                      color: _inkMuted, size: 18.sp),
                  SizedBox(width: 6.w),
                  Text(
                    '${_comments.length}',
                    style: TextStyle(
                        color: _inkMuted, fontSize: 14.sp),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: EdgeInsets.all(20.r),
      child: MarkdownBody(
        data: _section!.contentText!,
        styleSheet: MarkdownStyleSheet(
          p: TextStyle(
              color: _ink, fontSize: 15.sp, height: 1.6.h),
          h1: TextStyle(
              color: _ink,
              fontSize: 22.sp,
              fontWeight: FontWeight.w800),
          h2: TextStyle(
              color: _ink,
              fontSize: 19.sp,
              fontWeight: FontWeight.w800),
          h3: TextStyle(
              color: _ink,
              fontSize: 17.sp,
              fontWeight: FontWeight.w700),
          strong: TextStyle(
              color: _ink, fontWeight: FontWeight.w800),
          em: TextStyle(
              color: _ink, fontStyle: FontStyle.italic),
          listBullet:
              TextStyle(color: _ink, fontSize: 15.sp),
          blockquoteDecoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(8.r),
          ),
          blockquote:
              TextStyle(color: _inkMuted, fontSize: 14.sp),
          code: TextStyle(
              color: _mintDeep,
              backgroundColor: Colors.transparent,
              fontSize: 13.sp),
          codeblockDecoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(8.r),
          ),
        ),
      ),
    );
  }

  Widget _buildCommentsSection() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'IZOHLAR',
            style: TextStyle(
              color: _inkMuted,
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          SizedBox(height: 12.h),
          Builder(builder: (_) {
            final vid = _currentVideoId!;
            return _CommentsSheet(
              comments: _comments,
              ownerCommentIds: _ownerCommentIds,
              videoId: vid,
              deviceHash: widget.deviceHash,
              inline: true,
              onCommentAdded: (c) => setState(() {
                _commentsMap[vid] = [c, ...(_commentsMap[vid] ?? [])];
                _ownerCommentIdsMap[vid] = {...(_ownerCommentIdsMap[vid] ?? {}), c.id};
              }),
              onCommentDeleted: (id) => setState(() {
                _commentsMap[vid] = (_commentsMap[vid] ?? []).where((c) => c.id != id).toList();
                final ids = {...(_ownerCommentIdsMap[vid] ?? {})}..remove(id);
                _ownerCommentIdsMap[vid] = ids;
              }),
              onCommentsRefreshed: (list, ownerIds) => setState(() {
                _commentsMap[vid] = list;
                _ownerCommentIdsMap[vid] = ownerIds;
              }),
            );
          }),
        ],
      ),
    );
  }
}

// ── Action button (right overlay) ────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52.w,
            height: 52.h,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black45,
              border: Border.all(color: _bg),
            ),
            child: Icon(icon, color: color, size: 26.sp),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Comments sheet / inline widget ───────────────────────────────────────────

class _CommentsSheet extends StatefulWidget {
  final List<CommentDto> comments;
  final Set<int> ownerCommentIds;
  final int videoId;
  final String deviceHash;
  final bool inline;
  final void Function(CommentDto) onCommentAdded;
  final void Function(int) onCommentDeleted;
  final void Function(List<CommentDto>, Set<int>) onCommentsRefreshed;

  const _CommentsSheet({
    required this.comments,
    required this.ownerCommentIds,
    required this.videoId,
    required this.deviceHash,
    required this.onCommentAdded,
    required this.onCommentDeleted,
    required this.onCommentsRefreshed,
    this.inline = false,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _sending = false;
  late List<CommentDto> _localComments;
  late Set<int> _localOwnerIds;

  int? _replyingToId;
  String? _replyingToPreview;

  @override
  void initState() {
    super.initState();
    _localComments = _flatten(List.of(widget.comments));
    _localOwnerIds = Set.of(widget.ownerCommentIds);
  }

  @override
  void didUpdateWidget(covariant _CommentsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.comments != widget.comments) {
      _localComments = _flatten(List.of(widget.comments));
    }
    if (oldWidget.ownerCommentIds != widget.ownerCommentIds) {
      _localOwnerIds = Set.of(widget.ownerCommentIds);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // Serverdan nested kelgan izohlarni tekis ro'yxatga o'tkazish
  static List<CommentDto> _flatten(List<CommentDto> comments) {
    final result = <CommentDto>[];
    for (final c in comments) {
      result.add(c);
      if (c.replies.isNotEmpty) result.addAll(_flatten(c.replies));
    }
    return result;
  }

  List<CommentDto> get _topLevel =>
      _localComments.where((c) => c.parentId == null).toList();

  List<CommentDto> _repliesFor(int commentId) =>
      _localComments.where((c) => c.parentId == commentId).toList();

  void _startReply(int id, String text) {
    final preview = text.length > 40 ? '${text.substring(0, 40)}…' : text;
    setState(() {
      _replyingToId = id;
      _replyingToPreview = preview;
    });
    _focusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyingToId = null;
      _replyingToPreview = null;
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);

    CommentDto? comment;
    if (_replyingToId != null) {
      comment = await ApiService.addReply(
          widget.videoId, _replyingToId!, widget.deviceHash, text);
    } else {
      comment = await ApiService.addComment(
          widget.videoId, widget.deviceHash, text);
    }

    if (mounted && comment != null) {
      _ctrl.clear();
      setState(() {
        if (comment!.parentId == null) {
          _localComments = [comment, ..._localComments];
        } else {
          _localComments = [..._localComments, comment];
        }
        _localOwnerIds = {..._localOwnerIds, comment.id};
        _replyingToId = null;
        _replyingToPreview = null;
      });
      widget.onCommentAdded(comment);
      final resp =
          await ApiService.getComments(widget.videoId, widget.deviceHash);
      if (mounted && resp != null) {
        setState(() {
          _localComments = _flatten(resp.comments);
          _localOwnerIds = resp.ownerCommentIds.toSet();
        });
        widget.onCommentsRefreshed(
            resp.comments, resp.ownerCommentIds.toSet());
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _delete(int commentId) async {
    final backup = List<CommentDto>.of(_localComments);
    final backupIds = Set<int>.of(_localOwnerIds);
    setState(() {
      _localComments =
          _localComments.where((c) => c.id != commentId).toList();
      _localOwnerIds = {..._localOwnerIds}..remove(commentId);
    });
    final ok = await ApiService.deleteComment(
        widget.videoId, commentId, widget.deviceHash);
    if (ok) {
      widget.onCommentDeleted(commentId);
    } else if (mounted) {
      setState(() {
        _localComments = backup;
        _localOwnerIds = backupIds;
      });
    }
  }

  Widget _buildReplyBanner() {
    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: _skyDeep.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: _skyDeep.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.reply_rounded, color: _skyDeep, size: 16.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              _replyingToPreview ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: _inkMuted,
                  fontSize: 12.sp,
                  fontStyle: FontStyle.italic),
            ),
          ),
          GestureDetector(
            onTap: _cancelReply,
            child: Icon(Icons.close, color: _inkMuted, size: 16.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_replyingToId != null) _buildReplyBanner(),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                focusNode: _focusNode,
                style: TextStyle(color: _ink),
                maxLines: null,
                decoration: InputDecoration(
                  hintText: _replyingToId != null
                      ? "Javob yozing..."
                      : "Izoh yozing...",
                  hintStyle: TextStyle(color: _inkMuted),
                  filled: true,
                  fillColor: _bg,
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w, vertical: 10.h),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: _bg),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: _bg),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(
                        color: _replyingToId != null ? _skyDeep : _inkMuted),
                  ),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            IconButton(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? SizedBox(
                      width: 20.w,
                      height: 20.h,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _skyDeep),
                    )
                  : Icon(Icons.send, color: _skyDeep),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCommentItem(CommentDto c, {bool isReply = false}) {
    final isOwner = _localOwnerIds.contains(c.id);
    return Container(
      margin: EdgeInsets.only(bottom: isReply ? 8.h : 0),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: isReply ? _bg : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: isReply
            ? Border.all(color: _inkMuted.withValues(alpha: 0.12))
            : null,
        boxShadow: isReply
            ? null
            : [
                BoxShadow(
                  color: _ink.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isReply)
                Padding(
                  padding: EdgeInsets.only(right: 6.w, top: 2.h),
                  child: Icon(Icons.subdirectory_arrow_right_rounded,
                      color: _inkMuted, size: 14.sp),
                ),
              Expanded(
                child: Text(c.text,
                    style: TextStyle(
                        color: _ink,
                        fontSize: isReply ? 13.sp : 14.sp)),
              ),
              if (isOwner)
                GestureDetector(
                  onTap: () => _delete(c.id),
                  child: Padding(
                    padding: EdgeInsets.only(left: 8.w),
                    child: Icon(Icons.delete_outline,
                        color: _roseDeep, size: 18.sp),
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              Text(
                _formatDate(c.createdAt),
                style: TextStyle(color: _inkMuted, fontSize: 11.sp),
              ),
              if (!isReply) ...[
                SizedBox(width: 12.w),
                GestureDetector(
                  onTap: () => _startReply(c.id, c.text),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.reply_rounded,
                          color: _skyDeep, size: 14.sp),
                      SizedBox(width: 3.w),
                      Text(
                        'Javob berish',
                        style: TextStyle(
                          color: _skyDeep,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommentWithReplies(CommentDto c) {
    final replies = _repliesFor(c.id);
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCommentItem(c),
          if (replies.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(left: 16.w, top: 6.h),
              child: Column(
                children: replies
                    .map((r) => _buildCommentItem(r, isReply: true))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topLevel = _topLevel;

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildInput(),
        SizedBox(height: 16.h),
        if (topLevel.isEmpty)
          Text(
            "Hali izoh yo'q. Birinchi bo'ling!",
            style: TextStyle(color: _inkMuted, fontSize: 13.sp),
          )
        else
          ...topLevel.map(_buildCommentWithReplies),
      ],
    );

    if (widget.inline) return list;

    // Bottom sheet wrapper
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (ctx, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          children: [
            SizedBox(height: 8.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 4.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'IZOHLAR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _inkMuted,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: _inkMuted),
                    onPressed: () => Navigator.pop(ctx),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),
            SizedBox(height: 4.h),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                children: [
                  _buildInput(),
                  SizedBox(height: 16.h),
                  if (topLevel.isEmpty)
                    Text(
                      "Hali izoh yo'q. Birinchi bo'ling!",
                      style:
                          TextStyle(color: _inkMuted, fontSize: 13.sp),
                    )
                  else
                    ...topLevel.map(_buildCommentWithReplies),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Content bottom sheet ──────────────────────────────────────────────────────

class _ContentSheet extends StatelessWidget {
  final String content;
  const _ContentSheet({required this.content});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          children: [
            SizedBox(height: 8.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 4.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'DARS MATNI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _inkMuted,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: _inkMuted),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),
            SizedBox(height: 4.h),
            Divider(color: _bg),
            Expanded(
              child: Markdown(
                controller: scrollCtrl,
                data: content,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(
                      color: _ink,
                      fontSize: 15.sp,
                      height: 1.6.h),
                  h1: TextStyle(
                      color: _ink,
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800),
                  h2: TextStyle(
                      color: _ink,
                      fontSize: 19.sp,
                      fontWeight: FontWeight.w800),
                  h3: TextStyle(
                      color: _ink,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700),
                  strong: TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800),
                  em: TextStyle(
                      color: _ink,
                      fontStyle: FontStyle.italic),
                  listBullet: TextStyle(
                      color: _ink, fontSize: 15.sp),
                  code: TextStyle(
                      color: _mintDeep,
                      backgroundColor: Colors.transparent,
                      fontSize: 13.sp),
                  codeblockDecoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quiz page (alohida sahifa) ────────────────────────────────────────────────

class _QuizPage extends StatefulWidget {
  final List<QuizDto> quizzes;
  final String deviceHash;
  final int sectionId;
  final int? userId;
  final String? recoveryToken;

  const _QuizPage({
    required this.quizzes,
    required this.deviceHash,
    required this.sectionId,
    this.userId,
    this.recoveryToken,
  });

  @override
  State<_QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<_QuizPage> {
  final Map<int, String> _answers = {};
  QuizAttemptResult? _result;
  bool _submitting = false;
  String? _error;
  int _attempt = 0;

  bool get _allAnswered =>
      widget.quizzes.every((q) => _answers.containsKey(q.id));

  Future<void> _submitAll() async {
    setState(() { _submitting = true; _error = null; });
    final items = _answers.entries
        .map((e) => QuizAnswerItem(quizId: e.key, selectedOption: e.value))
        .toList();
    final res = await ApiService.submitSectionQuizAttempt(
      widget.sectionId, items,
      userId: widget.userId,
      recoveryToken: widget.recoveryToken,
      deviceHash: widget.deviceHash,
    );
    if (!mounted) return;
    if (res.data != null) {
      setState(() { _result = res.data; _submitting = false; });
    } else {
      setState(() {
        _error = res.error ?? 'Xatolik. Qayta urinib ko\'ring.';
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_error!)),
      );
    }
  }

  void _retry() {
    setState(() {
      _answers.clear();
      _result = null;
      _error = null;
      _attempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_result != null) return _buildResultPage();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: _ink),
        title: Text(
          widget.quizzes.length > 1
              ? 'TEST (${widget.quizzes.length})'
              : 'TEST',
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 18.sp,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20.r),
              child: Column(
                children: widget.quizzes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final quiz = entry.value;
                  return Column(
                    children: [
                      if (widget.quizzes.length > 1)
                        Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: Text(
                            '${index + 1} / ${widget.quizzes.length}',
                            style: TextStyle(
                                color: _inkMuted, fontSize: 14.sp),
                          ),
                        ),
                      _QuizWidget(
                        key: ValueKey('${quiz.id}_$_attempt'),
                        quiz: quiz,
                        onAnswered: (id, opt) =>
                            setState(() => _answers[id] = opt),
                      ),
                      if (index < widget.quizzes.length - 1)
                        SizedBox(height: 24.h),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
            child: Column(
              children: [
                if (_error != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: Text(_error!,
                        style: TextStyle(color: _roseDeep, fontSize: 13.sp)),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (!_allAnswered || _submitting) ? null : _submitAll,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _lavenderDeep,
                      disabledBackgroundColor: _bg,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r)),
                    ),
                    child: _submitting
                        ? SizedBox(
                            height: 20.h,
                            width: 20.w,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(
                            _allAnswered
                                ? 'Natijani ko\'rish'
                                : 'Barcha savollarga javob bering',
                            style: TextStyle(
                                color: _allAnswered ? Colors.white : _inkMuted,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultPage() {
    final r = _result!;
    final passed = r.passed;
    final color = passed ? _mintDeep : _roseDeep;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: _ink),
        title: Text('TEST NATIJASI',
            style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w800,
                fontSize: 18.sp,
                letterSpacing: 1.2)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110.w,
                height: 110.h,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: color,
                  size: 56.sp,
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                passed ? 'Ajoyib! Test o\'tildi!' : 'Muvaffaqiyatsiz',
                style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                    color: _ink),
              ),
              SizedBox(height: 10.h),
              Text(
                '${r.correctCount} / ${r.totalCount} to\'g\'ri javob',
                style: TextStyle(color: _inkMuted, fontSize: 15.sp),
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Text(
                  'Ball: ${r.scorePct}%  |  Minimal: ${r.passThreshold}%',
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.sp),
                ),
              ),
              if (!passed) ...[
                SizedBox(height: 10.h),
                Text(
                  r.attemptsLeft > 0
                      ? 'Qolgan urinishlar: ${r.attemptsLeft}'
                      : 'Urinishlar tugadi.',
                  style: TextStyle(color: _inkMuted, fontSize: 13.sp),
                ),
              ],
              SizedBox(height: 32.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lavenderDeep,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    elevation: 0,
                  ),
                  child: Text('Orqaga qaytish',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15.sp)),
                ),
              ),
              if (!passed && r.attemptsLeft > 0) ...[
                SizedBox(height: 12.h),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _retry,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _lavenderDeep,
                      side: BorderSide(color: _lavenderDeep),
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r)),
                    ),
                    child: Text('Qayta urinish',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15.sp)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quiz widget (shared between page and inline) ──────────────────────────────

class _QuizWidget extends StatefulWidget {
  final QuizDto quiz;
  final void Function(int quizId, String selectedOption)? onAnswered;

  const _QuizWidget({
    super.key,
    required this.quiz,
    this.onAnswered,
  });

  @override
  State<_QuizWidget> createState() => _QuizWidgetState();
}

class _QuizWidgetState extends State<_QuizWidget> {
  String? _selected;
  bool _locked = false;

  void _confirmAnswer() {
    if (_selected == null || _locked) return;
    setState(() => _locked = true);
    widget.onAnswered?.call(widget.quiz.id, _selected!);
  }

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;

    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TEST',
              style: TextStyle(
                  color: _lavenderDeep,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5)),
          SizedBox(height: 10.h),
          Text(quiz.questionUz,
              style: TextStyle(
                  color: _ink,
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700)),
          SizedBox(height: 20.h),
          ...['A', 'B', 'C', 'D']
              .map((l) => _buildOption(l, quiz.optionText(l))),
          SizedBox(height: 20.h),
          if (!_locked)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selected == null ? null : _confirmAnswer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _lavenderDeep,
                  disabledBackgroundColor: _bg,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text('Javobni tanlash',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold)),
              ),
            )
          else
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: _lavender,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: _lavenderDeep.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: _lavenderDeep, size: 20.sp),
                  SizedBox(width: 10.w),
                  Text(
                    'Javob qabul qilindi: $_selected',
                    style: TextStyle(
                        color: _lavenderDeep,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.sp),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOption(String letter, String text) {
    final isSelected = _selected == letter;

    Color borderColor = _bg;
    Color bgColor = Colors.transparent;

    if (isSelected) {
      borderColor = _lavenderDeep;
      bgColor = _lavenderDeep.withValues(alpha: 0.12);
    }

    return GestureDetector(
      onTap: _locked ? null : () => setState(() => _selected = letter),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        margin: EdgeInsets.only(bottom: 10.h),
        padding:
            EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: borderColor, width: 1.5.w),
        ),
        child: Row(
          children: [
            Container(
              width: 28.w,
              height: 28.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? _lavenderDeep : _bg,
              ),
              child: Center(
                child: Text(letter,
                    style: TextStyle(
                        color: isSelected ? Colors.white : _inkMuted,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.sp)),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      color: _ink, fontSize: 15.sp)),
            ),
          ],
        ),
      ),
    );
  }
}
