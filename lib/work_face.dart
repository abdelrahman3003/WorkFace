import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'attendance_db.dart';
import 'face_service.dart';
import 'main.dart' show cameras;
import 'sync_service.dart';

class KioskScreen extends StatefulWidget {
  const KioskScreen({super.key});
  @override
  State<KioskScreen> createState() => _KioskScreenState();
}

class _KioskScreenState extends State<KioskScreen> {
  final _face = FaceService();
  final _sync = SyncService();
  CameraController? _cam;
  Timer? _loop;

  bool _ready = false;
  bool _busy = false;
  bool _enrolling = false;
  String _message = 'جاري التحميل...';
  Color _color = Colors.white;
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    await AttendanceDb.instance.init();
    await _face.init();

    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    _cam = CameraController(front, ResolutionPreset.medium, enableAudio: false);
    await _cam!.initialize();

    _sync.start();
    // فحص كل 1.2 ثانية (مش كل frame) عشان الجهاز ميسخنش
    _loop = Timer.periodic(const Duration(milliseconds: 1200), (_) => _tick());

    setState(() {
      _ready = true;
      _message = _face.hasEmployees
          ? 'وجّه وجهك للكاميرا'
          : 'مفيش موظفين. اضغط مطولاً على العنوان للتسجيل';
    });
  }

  // ---------------- التعرف + البصمة ----------------
  Future<void> _tick() async {
    if (_busy || _enrolling || !_ready || !_face.hasEmployees) return;
    _busy = true;
    try {
      final shot = await _cam!.takePicture();
      final emb = await _face.embeddingFromFile(shot.path);
      if (emb == null) return; // مفيش وش واضح

      final m = _face.match(emb);
      if (m == null) {
        _show('غير معروف', Colors.redAccent);
        return;
      }

      final type = await AttendanceDb.instance.punch(m.employee.code, m.score);
      if (type == null) {
        _show('${m.employee.name}\nتم التسجيل مؤخراً', Colors.orangeAccent);
      } else {
        final t = TimeOfDay.now().format(context);
        final label = type == 'check_in' ? 'حضور' : 'انصراف';
        _show('أهلاً ${m.employee.name}\nتم تسجيل $label $t ✓',
            Colors.greenAccent);
      }
    } catch (_) {
      // تجاهل أخطاء الـ frame الواحد
    } finally {
      _busy = false;
    }
  }

  void _show(String msg, Color color) {
    if (!mounted) return;
    setState(() {
      _message = msg;
      _color = color;
    });
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _message = 'وجّه وجهك للكاميرا';
          _color = Colors.white;
        });
      }
    });
  }

  // ---------------- تسجيل موظف جديد ----------------
  Future<void> _enroll() async {
    _enrolling = true;
    final codeCtl = TextEditingController();
    final nameCtl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تسجيل موظف جديد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: codeCtl,
              decoration: const InputDecoration(labelText: 'الكود الوظيفي')),
          TextField(
              controller: nameCtl,
              decoration: const InputDecoration(labelText: 'الاسم')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('ابدأ التصوير')),
        ],
      ),
    );

    if (ok == true &&
        codeCtl.text.trim().isNotEmpty &&
        nameCtl.text.trim().isNotEmpty) {
      final samples = <List<double>>[];
      var attempts = 0;
      while (samples.length < 4 && attempts < 20) {
        attempts++;
        setState(() {
          _message =
              'التقاط ${samples.length + 1} من 4\nبصّ للكاميرا وحرّك راسك شوية';
          _color = Colors.lightBlueAccent;
        });
        await Future.delayed(const Duration(milliseconds: 900));
        final shot = await _cam!.takePicture();
        final emb = await _face.embeddingFromFile(shot.path);
        if (emb != null) samples.add(emb);
      }

      if (samples.length >= 3) {
        await AttendanceDb.instance.saveEmployee(
          Employee(
              codeCtl.text.trim(), nameCtl.text.trim(), _face.average(samples)),
        );
        await _face.reloadEmployees();
        _show('تم تسجيل ${nameCtl.text.trim()} ✓', Colors.greenAccent);
      } else {
        _show('فشل التسجيل، حاول تاني', Colors.redAccent);
      }
    }
    _enrolling = false;
  }

  @override
  void dispose() {
    _loop?.cancel();
    _resetTimer?.cancel();
    _sync.stop();
    _cam?.dispose();
    _face.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          GestureDetector(
            onLongPress: _ready ? _enroll : null, // زرار التسجيل المخفي
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('نظام الحضور والانصراف',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: _ready
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CameraPreview(_cam!),
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            child: Text(
              _message,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: _color, fontSize: 26, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      ),
    );
  }
}
