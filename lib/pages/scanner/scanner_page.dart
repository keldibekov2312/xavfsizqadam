import 'dart:async';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pasteboard/pasteboard.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/device_service.dart';


// ── Pastel palette (shared with home_page) ────────────────────────────────────
const _bg = Color(0xFFF6F4FF);
const _bgAccent = Color(0xFFFFF3EC);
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

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final List<_ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Uint8List? _pastedImage;
  Uint8List? _pickedApk;
  String? _pickedApkName;
  bool _isSending = false;
  String _deviceHash = '';
  bool _ready = false;

  List<AiModelDto> _availableModels = [];
  String? _selectedModelId;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final h = await DeviceService.getDeviceHash();
    final models = await ApiService.getAiModels();
    if (!mounted) return;
    setState(() {
      _deviceHash = h;
      if (models != null && models.models.isNotEmpty) {
        _availableModels = models.models;
        _selectedModelId = models.defaultModelId.isNotEmpty
            ? models.defaultModelId
            : models.models.first.id;
      }
      _ready = true;
    });
  }

  AiModelDto? get _selectedModel {
    if (_selectedModelId == null) return null;
    for (final m in _availableModels) {
      if (m.id == _selectedModelId) return m;
    }
    return null;
  }

  // ── Text AI ───────────────────────────────────────────────────────────────

  Future<void> _pasteImage() async {
    try {
      final bytes = await Pasteboard.image;
      if (bytes != null && bytes.isNotEmpty) {
        setState(() => _pastedImage = bytes);
      } else {
        _showSnack("Clipboardda rasm topilmadi");
      }
    } catch (e) {
      _showSnack("Rasm olishda xato: $e");
    }
  }

  Future<void> _pickApk() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result != null && result.files.single.bytes != null) {
        final file = result.files.single;
        if (!file.name.toLowerCase().endsWith('.apk')) {
          _showSnack("Faqat APK fayllarni tanlang");
          return;
        }
        setState(() {
          _pickedApk = file.bytes;
          _pickedApkName = file.name;
        });
      }
    } catch (e) {
      _showSnack("Fayl tanlashda xato: $e");
    }
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty && _pastedImage == null && _pickedApk == null) return;
    if (_isSending || !_ready) return;

    final imageSnapshot = _pastedImage;
    final apkSnapshot = _pickedApk;
    final apkNameSnapshot = _pickedApkName;
    final textSnapshot = text.isEmpty ? null : text;

    setState(() {
      _messages.add(_ChatMessage(
        text: apkSnapshot != null ? "APK: $apkNameSnapshot" : textSnapshot,
        imageBytes: imageSnapshot,
        isUser: true,
      ));
      _pastedImage = null;
      _pickedApk = null;
      _pickedApkName = null;
      _isSending = true;
    });
    _textController.clear();
    _scrollToBottom();

    AiCallResult? result;
    final model = _selectedModelId;

    if (apkSnapshot != null) {
      result = await ApiService.analyzeApk(
          apkSnapshot, apkNameSnapshot ?? 'app.apk', _deviceHash,
          model: model);
    } else if (imageSnapshot != null) {
      result = await ApiService.analyzeScreenshot(imageSnapshot, _deviceHash,
          model: model);
    } else if (textSnapshot != null) {
      result = await ApiService.askAi(textSnapshot, _deviceHash, model: model);
    }

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result == null || !result.isSuccess) {
      _showSnack(result?.errorMessage ??
          "Server javob bermadi. Internet aloqasini tekshiring.");
      return;
    }

    setState(() => _messages.add(_ChatMessage.fromAi(result!.data!)));
    _scrollToBottom();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: _ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          'Scan-Uz AI',
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 20.sp,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: _ink),
        actions: [
          if (_availableModels.isNotEmpty) _modelPickerButton(),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, _bgAccent],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: _messages.isEmpty
                    ? _welcomeScreen()
                    : _chatList(),
              ),
              _inputPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chatList() {
    final totalCount = _messages.length + (_isSending ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16.r),
      itemCount: totalCount,
      itemBuilder: (_, i) {
        if (i < _messages.length) return _buildBubble(_messages[i]);
        return _typingIndicator();
      },
    );
  }

  Widget _welcomeScreen() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96.w,
              height: 96.h,
              decoration: BoxDecoration(
                color: _sky,
                borderRadius: BorderRadius.circular(28.r),
              ),
              child: Icon(Icons.radar_rounded, color: _skyDeep, size: 46.sp),
            ),
            SizedBox(height: 22.h),
            Text(
              'Scan-Uz AI',
              style: TextStyle(
                color: _ink,
                fontSize: 24.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              "Shubhali rasmni, APK faylni yoki savol yuboring.\nAI kiber xavfini tahlil qiladi.",
              style: TextStyle(
                color: _inkMuted,
                fontSize: 13.5.sp,
                height: 1.4.h,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 28.h),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _quickChip(Icons.image_rounded, 'Rasm tekshirish', _sky, _skyDeep),
                _quickChip(Icons.android_rounded, 'APK skanerlash', _mint, _mintDeep),
                _quickChip(Icons.help_outline_rounded, 'Savol berish', _peach, _peachDeep),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickChip(IconData icon, String label, Color bg, Color accent) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 15.sp),
          SizedBox(width: 6.w),
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(_ChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: EdgeInsets.only(bottom: 12.h, left: 48.w),
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: _lavenderDeep,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20.r),
              topRight: Radius.circular(20.r),
              bottomLeft: Radius.circular(20.r),
              bottomRight: Radius.circular(6.r),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (msg.imageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: Image.memory(msg.imageBytes!,
                      width: double.infinity, fit: BoxFit.contain),
                ),
              if (msg.imageBytes != null && msg.text != null)
                SizedBox(height: 8.h),
              if (msg.text != null)
                Text(
                  msg.text!,
                  style: TextStyle(color: Colors.white, fontSize: 14.5.sp),
                ),
            ],
          ),
        ),
      );
    }

    final riskBg = _riskBg(msg.riskLevel);
    final riskAccent = _riskAccent(msg.riskLevel);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h, right: 48.w),
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20.r),
            topRight: Radius.circular(20.r),
            bottomLeft: Radius.circular(6.r),
            bottomRight: Radius.circular(20.r),
          ),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.05),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.riskLevel != null)
              Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: riskBg,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_riskIcon(msg.riskLevel), color: riskAccent, size: 13.sp),
                    SizedBox(width: 5.w),
                    Text(
                      _riskLabel(msg.riskLevel),
                      style: TextStyle(
                        color: riskAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.sp,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              msg.text ?? '',
              style: TextStyle(
                color: _ink,
                fontSize: 14.5.sp,
                height: 1.5.h,
              ),
            ),
            if (msg.recommendations != null &&
                msg.recommendations!.isNotEmpty) ...[
              SizedBox(height: 14.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: _amber,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.tips_and_updates_rounded,
                            color: _amberDeep, size: 16.sp),
                        SizedBox(width: 6.w),
                        Text(
                          "Tavsiyalar",
                          style: TextStyle(
                            color: _amberDeep,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5.sp,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    ...msg.recommendations!.map(
                          (r) => Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: EdgeInsets.only(top: 6.h),
                              width: 5.w,
                              height: 5.h,
                              decoration: BoxDecoration(
                                color: _amberDeep,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                r,
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 13.5.sp,
                                  height: 1.45.h,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _typingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16.w,
              height: 16.h,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _lavenderDeep,
              ),
            ),
            SizedBox(width: 10.w),
            Text(
              "AI tahlil qilmoqda...",
              style: TextStyle(color: _inkMuted, fontSize: 13.sp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modelPickerButton() {
    final selected = _selectedModel;
    final label = selected?.displayName ?? 'Model';
    return Padding(
      padding: EdgeInsets.only(right: 8.w),
      child: PopupMenuButton<String>(
        tooltip: 'AI modelni tanlash',
        initialValue: _selectedModelId,
        onSelected: (id) => setState(() => _selectedModelId = id),
        offset: Offset(0, 44.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.r),
        ),
        itemBuilder: (_) => _availableModels
            .map(
              (m) => PopupMenuItem<String>(
            value: m.id,
            child: Row(
              children: [
                Icon(
                  m.id == _selectedModelId
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: m.id == _selectedModelId
                      ? _lavenderDeep
                      : _inkMuted,
                  size: 16.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        m.displayName,
                        style: TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.sp,
                        ),
                      ),
                      Text(
                        '${m.provider}${m.supportsVision ? ' · vision' : ''}',
                        style: TextStyle(
                          color: _inkMuted,
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
            .toList(),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: _lavender,
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome_rounded, color: _lavenderDeep, size: 14.sp),
              SizedBox(width: 6.w),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 120.w),
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _lavenderDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              Icon(Icons.keyboard_arrow_down_rounded,
                  color: _lavenderDeep, size: 16.sp),
            ],
          ),
        ),
      ),
    );
  }

  // ── Input panel ───────────────────────────────────────────────────────────

  Widget _inputPanel() {
    return Container(
      margin: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26.r),
        boxShadow: [
          BoxShadow(
            color: _ink.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _textPanel(),
    );
  }

  Widget _textPanel() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_pastedImage != null)
          Padding(
            padding: EdgeInsets.all(10.r),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: Image.memory(_pastedImage!,
                      height: 130.h,
                      width: double.infinity,
                      fit: BoxFit.contain),
                ),
                GestureDetector(
                  onTap: () => setState(() => _pastedImage = null),
                  child: Container(
                    margin: EdgeInsets.all(4.r),
                    padding: EdgeInsets.all(5.r),
                    decoration: BoxDecoration(
                      color: _roseDeep,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close, color: Colors.white, size: 14.sp),
                  ),
                ),
              ],
            ),
          ),
        if (_pickedApk != null)
          Padding(
            padding: EdgeInsets.all(10.r),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(Icons.android, color: _mintDeep, size: 22.sp),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          _pickedApkName ?? 'app.apk',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() {
                    _pickedApk = null;
                    _pickedApkName = null;
                  }),
                  child: Container(
                    margin: EdgeInsets.all(4.r),
                    padding: EdgeInsets.all(5.r),
                    decoration: BoxDecoration(
                      color: _roseDeep,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close, color: Colors.white, size: 14.sp),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.image_rounded, color: _skyDeep),
              tooltip: "Rasmni clipboard dan olish",
              onPressed: _pasteImage,
            ),
            IconButton(
              icon: Icon(Icons.android_rounded, color: _mintDeep),
              tooltip: "APK faylni tekshirish",
              onPressed: _pickApk,
            ),
            Expanded(
              child: TextField(
                controller: _textController,
                style: TextStyle(color: _ink, fontSize: 14.5.sp),
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: "Savol yozing yoki rasm nusxalang...",
                  hintStyle: TextStyle(color: _inkMuted, fontSize: 13.5.sp),
                  border: InputBorder.none,
                  contentPadding:
                  EdgeInsets.symmetric(horizontal: 8.w, vertical: 12.h),
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.all(6.r),
              child: Container(
                decoration: BoxDecoration(
                  color: _lavenderDeep,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: _isSending
                      ? SizedBox(
                    width: 18.w,
                    height: 18.h,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                      : Icon(Icons.send_rounded,
                      color: Colors.white, size: 19.sp),
                  onPressed: (_isSending || !_ready) ? null : _send,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Risk helpers ──────────────────────────────────────────────────────────

  Color _riskBg(String? level) {
    switch (level?.toUpperCase()) {
      case 'CRITICAL':
      case 'HIGH':
        return _rose;
      case 'MEDIUM':
        return _amber;
      case 'LOW':
        return _mint;
      default:
        return _sky;
    }
  }

  Color _riskAccent(String? level) {
    switch (level?.toUpperCase()) {
      case 'CRITICAL':
      case 'HIGH':
        return _roseDeep;
      case 'MEDIUM':
        return _amberDeep;
      case 'LOW':
        return _mintDeep;
      default:
        return _skyDeep;
    }
  }

  IconData _riskIcon(String? level) {
    switch (level?.toUpperCase()) {
      case 'CRITICAL':
        return Icons.dangerous_rounded;
      case 'HIGH':
        return Icons.warning_amber_rounded;
      case 'MEDIUM':
        return Icons.info_outline_rounded;
      case 'LOW':
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _riskLabel(String? level) {
    switch (level?.toUpperCase()) {
      case 'CRITICAL':
        return 'KRITIK XAVF';
      case 'HIGH':
        return 'YUQORI XAVF';
      case 'MEDIUM':
        return 'O\'RTA XAVF';
      case 'LOW':
        return 'XAVFSIZ';
      default:
        return 'NOMA\'LUM';
    }
  }
}

// ── Data ──────────────────────────────────────────────────────────────────────

class _ChatMessage {
  final String? text;
  final Uint8List? imageBytes;
  final bool isUser;
  final String? riskLevel;
  final List<String>? recommendations;

  _ChatMessage({
    this.text,
    this.imageBytes,
    required this.isUser,
    this.riskLevel,
    this.recommendations,
  });

  factory _ChatMessage.fromAi(AiAnalysisResponse r) => _ChatMessage(
    text: r.analysis,
    isUser: false,
    riskLevel: r.riskLevel,
    recommendations: r.recommendations,
  );
}