import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';

/// Registration details an administrator checks before a centre opens. After a
/// rejection the earlier answers are filled in again.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, this.previous, this.city = ''});
  final Doc? previous;
  final String city;
  @override
  State<VerificationScreen> createState() => _VerificationState();
}

class _VerificationState extends State<VerificationScreen> {
  final _form = GlobalKey<FormState>();
  late final _centre = TextEditingController(text: widget.previous?['centreName']);
  late final _city = TextEditingController(text: widget.city);
  late final _reg = TextEditingController(text: widget.previous?['regNo']);
  late String _council = widget.previous?['council'] ?? councils.first;
  late String? _certificate = '${widget.previous?['certificate'] ?? ''}'.isEmpty ? null : widget.previous!['certificate'];

  @override
  void dispose() {
    _centre.dispose();
    _city.dispose();
    _reg.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final repo = AppScope.of(context);
    if (!_form.currentState!.validate()) return;
    if (!await confirm(context, title: 'Submit details?', message: '$_council number ${_reg.text.trim()} will be checked by an administrator. You cannot change it while it is being checked.', action: 'Submit', icon: Icons.verified_user_outlined)) return;
    await attempt(() => repo.submitVerification(centreName: _centre.text, city: _city.text, council: _council, regNo: _reg.text, certificate: _certificate), success: 'Submitted for verification');
  }

  @override
  Widget build(BuildContext context) {
    final reason = '${widget.previous?['reason'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your practice'), actions: [IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout_rounded)), const SizedBox(width: 8)]),
      body: Form(
        key: _form,
        child: PageBody(maxWidth: 560, children: [
          if (reason.isNotEmpty) Notice(reason, title: 'Your details were not approved', icon: Icons.error_outline_rounded, tone: Tone.bad),
          const Notice('Families trust centres here because each one is checked first. Your number is only seen by you and the administrator.', icon: Icons.verified_user_outlined),
          const Section('Your centre'),
          Field(_centre, 'Centre name', icon: Icons.local_hospital_outlined, capital: TextCapitalization.words, validator: (v) => Validators.required(v, 'Centre name')),
          Field(_city, 'City', icon: Icons.location_on_outlined, capital: TextCapitalization.words, validator: (v) => Validators.required(v, 'City')),
          const Section('Your registration'),
          ChoiceRow<String>(options: const [('AHPC', 'AHPC (therapists)'), ('PMDC', 'PMDC (doctors)')], value: _council, onChanged: (v) => setState(() => _council = v)),
          Field(_reg, '$_council registration number', icon: Icons.numbers_rounded, capital: TextCapitalization.characters, validator: Validators.registrationNo, helper: 'As printed on your certificate'),
          OutlinedButton.icon(
            icon: Icon(_certificate == null ? Icons.photo_camera_outlined : Icons.check_circle_rounded),
            label: Text(_certificate == null ? 'Photograph your certificate (optional)' : 'Certificate added. Retake'),
            onPressed: () async {
              final photo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _CapturePage()));
              if (photo != null) setState(() => _certificate = photo);
            },
          ),
          const SizedBox(height: 10),
          BusyButton(label: 'Submit for verification', onPressed: _submit),
        ]),
      ),
    );
  }
}

class _CapturePage extends StatefulWidget {
  const _CapturePage();
  @override
  State<_CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<_CapturePage> {
  CameraController? _camera;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('none');
      final c = CameraController(cameras.where((c) => c.lensDirection == CameraLensDirection.back).firstOrNull ?? cameras.first, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() => _camera = c);
    } catch (_) {
      if (mounted) setState(() => _error = 'Allow camera access and try again, or go back and submit without a photo.');
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Certificate photo')),
        body: SafeArea(child: _error != null ? EmptyState(Icons.no_photography_outlined, 'The camera is not available', message: _error!) : (_camera == null ? const Center(child: CircularProgressIndicator()) : Center(child: CameraPreview(_camera!)))),
        floatingActionButton: _camera == null
            ? null
            : FloatingActionButton.extended(
                icon: const Icon(Icons.camera_rounded),
                label: const Text('Take photo'),
                onPressed: () => attempt(() async {
                  final bytes = await (await _camera!.takePicture()).readAsBytes();
                  if (context.mounted) Navigator.pop(context, base64Encode(bytes));
                }),
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      );
}
