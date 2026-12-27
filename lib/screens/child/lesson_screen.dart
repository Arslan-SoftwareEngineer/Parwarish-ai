import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:video_player/video_player.dart';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../widgets/celebration_overlay.dart';

/// An activity done away from a game: the app says what to do, shows the
/// grown-up a tip, and helps with a mirror, a microphone or a breathing guide.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.title, required this.prompt, required this.isUrdu, this.tip = '', this.kind = 'practise', this.videoUrl = ''});
  final String title, prompt, tip, videoUrl;

  /// practise | camera | voice | breathe
  final String kind;
  final bool isUrdu;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> with WidgetsBindingObserver {
  VideoPlayerController? _video;
  CameraController? _camera;
  final _speech = SpeechToText();
  bool _listening = false, _done = false, _cameraRefused = false;
  String _heard = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startVideo();
    if (widget.kind == 'camera') _startCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _video?.dispose();
    _camera?.dispose();
    _speech.cancel();
    TtsService.instance.stop();
    super.dispose();
  }

  /// The camera and microphone never keep running in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (widget.kind == 'camera' && _camera == null && !_cameraRefused) _startCamera();
      return;
    }
    _video?.pause();
    TtsService.instance.stop();
    if (_listening) {
      _speech.cancel();
      setState(() => _listening = false);
    }
    final camera = _camera;
    if (camera != null) {
      setState(() => _camera = null);
      camera.dispose();
    }
  }

  void _say() => TtsService.instance.speak(widget.prompt, langCode: widget.isUrdu ? 'ur' : 'en');

  Future<void> _startVideo() async {
    final uri = Uri.tryParse(widget.videoUrl);
    // Only play from secure addresses.
    if (uri == null || uri.scheme != 'https') return _say();
    final v = VideoPlayerController.networkUrl(uri);
    try {
      await v.initialize();
      if (!mounted) return await v.dispose();
      setState(() => _video = v);
      await v.play();
    } catch (e) {
      debugPrint('Video skipped: $e');
      await v.dispose();
      if (mounted) _say();
    }
  }

  /// Works as a mirror. Nothing is recorded or saved, and sound is off.
  Future<void> _startCamera() async {
    try {
      final all = await availableCameras();
      final front = all.where((c) => c.lensDirection == CameraLensDirection.front).firstOrNull ?? all.first;
      final c = CameraController(front, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() => _camera = c);
    } catch (e) {
      debugPrint('Camera not available: $e');
      if (mounted) setState(() => _cameraRefused = true);
    }
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    TtsService.instance.stop();
    var ready = false;
    try {
      ready = await _speech.initialize(
        onStatus: (s) {
          if (mounted && s != 'listening') setState(() => _listening = false);
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
    } catch (e) {
      debugPrint('Speech not available: $e');
    }
    if (!mounted) return;
    if (!ready) return toast(tr('The microphone is not available. Say it out loud, then press “I did it”.', 'مائیک دستیاب نہیں۔ اونچا بولیں، پھر ”ہو گیا“ دبائیں۔'), Toast.info);
    setState(() {
      _listening = true;
      _heard = '';
    });
    await _speech.listen(
      onResult: (r) {
        if (!mounted) return;
        setState(() {
          _heard = r.recognizedWords;
          if (r.finalResult) _listening = false;
        });
      },
      listenOptions: SpeechListenOptions(localeId: widget.isUrdu ? 'ur_PK' : 'en_US', listenFor: const Duration(seconds: 15), pauseFor: const Duration(seconds: 4)),
    );
  }

  void _finish() {
    if (_done) return;
    _speech.cancel();
    _video?.pause();
    setState(() {
      _listening = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final video = _video;
    return Scaffold(
      appBar: AppBar(leading: IconButton(tooltip: tr('Close', 'بند کریں'), icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)), title: Text(widget.title)),
      body: Stack(children: [
        // BR-08: a tap outside the controls counts as one extra try.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ActivityResult.miss,
          child: PageBody(maxWidth: 560, children: [
            if (video != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ClipRRect(borderRadius: BorderRadius.circular(24), child: AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video))),
              ),
            Panel(
              radius: 26,
              padding: const EdgeInsets.fromLTRB(22, 22, 14, 22),
              child: Row(children: [
                Expanded(child: Text(widget.prompt, style: t.headlineSmall)),
                const SizedBox(width: 8),
                IconButton.filledTonal(tooltip: tr('Hear it again', 'دوبارہ سنیں'), iconSize: 30, onPressed: _say, icon: const Icon(Icons.volume_up_rounded)),
              ]),
            ),
            const SizedBox(height: 10),
            switch (widget.kind) {
              'camera' => _mirror(),
              'voice' => _microphone(t),
              'breathe' => const _BreathingBubble(),
              _ => const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('🤝', style: TextStyle(fontSize: 96)))),
            },
            if (widget.tip.isNotEmpty) Notice(widget.tip, title: tr('For the grown-up', 'بڑوں کے لیے'), icon: Icons.lightbulb_outline_rounded, tone: Tone.wait),
            const SizedBox(height: 14),
            column(FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 64), textStyle: t.titleLarge),
              onPressed: _finish,
              icon: const Icon(Icons.star_rounded, size: 28),
              label: Text(tr('I did it!', 'ہو گیا!')),
            )),
          ]),
        ),
        if (_done) Positioned.fill(child: CelebrationOverlay(moduleTitle: widget.title, onContinue: () => Navigator.pop(context, true))),
      ]),
    );
  }

  Widget _mirror() {
    final c = _camera;
    if (_cameraRefused) return Notice(tr('The camera is off. You can use a real mirror instead.', 'کیمرہ بند ہے۔ آپ اصلی آئینہ استعمال کر سکتے ہیں۔'), icon: Icons.no_photography_outlined);
    return Center(
      child: Container(
        width: 250,
        height: 250,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.primaryContainer, border: Border.all(color: Theme.of(context).colorScheme.surface, width: 10), boxShadow: Brand.shadow(context, raised: true)),
        clipBehavior: Clip.antiAlias,
        child: c == null
            ? const Center(child: CircularProgressIndicator())
            : FittedBox(fit: BoxFit.cover, child: SizedBox(width: 250, height: 250 * (c.value.aspectRatio > 1 ? c.value.aspectRatio : 1 / c.value.aspectRatio), child: CameraPreview(c))),
      ),
    );
  }

  Widget _microphone(TextTheme t) => Column(children: [
        Semantics(
          button: true,
          label: tr('Speak', 'بولیں'),
          child: GestureDetector(
            onTap: _listen,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: _listening ? 164 : 148,
              height: _listening ? 164 : 148,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.blueCyanGradient, boxShadow: Brand.shadow(context, raised: true)),
              child: Icon(_listening ? Icons.hearing_rounded : Icons.mic_rounded, size: 62, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(_listening ? tr('Listening…', 'سن رہے ہیں…') : (_heard.isEmpty ? tr('Tap and speak', 'دبائیں اور بولیں') : '${tr('I heard', 'میں نے سنا')}: “$_heard”'), textAlign: TextAlign.center, style: t.titleMedium),
      ]);
}

/// Grows for a breath in and shrinks for a longer breath out.
class _BreathingBubble extends StatefulWidget {
  const _BreathingBubble();
  @override
  State<_BreathingBubble> createState() => _BreathingBubbleState();
}

class _BreathingBubbleState extends State<_BreathingBubble> with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(vsync: this, duration: const Duration(seconds: 4), reverseDuration: const Duration(seconds: 6))..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 270,
        child: Center(
          child: AnimatedBuilder(
            animation: _breath,
            builder: (context, _) {
              final size = 140 + 110 * Curves.easeInOut.transform(_breath.value);
              final into = _breath.status == AnimationStatus.forward;
              return Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.greenMintGradient, boxShadow: Brand.shadow(context, raised: true)),
                child: Text(into ? tr('Breathe in', 'سانس لیں') : tr('Breathe out', 'سانس چھوڑیں'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
              );
            },
          ),
        ),
      );
}
