import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class RecordButtonConfig {
  final double? slideUpContainerHeight;
  final Color slideUpContainerColor;
  final Color recordButtonColor;
  final Color sendButtonColor;
  final Color textFieldFillColor;
  final Color textFieldBorderColor;
  final String textFieldHint;
  final TextStyle? textFieldStyle;
  final TextStyle? textFieldHintStyle;
  final EdgeInsetsGeometry containersPadding;
  final double recordButtonSize;
  final double recordButtonScaleVal;
  final double slideUpContainerWidth;
  final BorderRadius textFieldBorderRadius;

  const RecordButtonConfig({
    this.slideUpContainerHeight,
    this.slideUpContainerColor = Colors.white,
    this.recordButtonColor = const Color(0xFF075E54),
    this.sendButtonColor = const Color(0xFF075E54),
    this.textFieldFillColor = Colors.white,
    this.textFieldBorderColor = const Color(0xFFDDDDDD),
    this.textFieldHint = 'Message',
    this.textFieldStyle,
    this.textFieldHintStyle,
    this.containersPadding = const EdgeInsets.only(left: 8),
    this.recordButtonSize = 42,
    this.recordButtonScaleVal = 2.0,
    this.slideUpContainerWidth = 52,
    this.textFieldBorderRadius = const BorderRadius.all(Radius.circular(24)),
  }) : assert(
         recordButtonScaleVal >= 1.5 && recordButtonScaleVal <= 2.5,
         'recordButtonScaleVal must be between 1.5 and 2.5',
       );
}

class RecordingContainerConfig {
  final Color backgroundColor;
  final Color waveformBaseColor;
  final Color waveformActiveColor;
  final Color durationColor;
  final Color sendButtonColor;
  final Color deleteIconColor;

  const RecordingContainerConfig({
    this.backgroundColor = Colors.white,
    this.waveformBaseColor = const Color(0xFFBDBDBD),
    this.waveformActiveColor = const Color(0xFF075E54),
    this.durationColor = Colors.black87,
    this.sendButtonColor = Colors.black87,
    this.deleteIconColor = Colors.redAccent,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// STATE SNAPSHOT  (immutable, replaces 12 nested ValueListenableBuilders)
// ─────────────────────────────────────────────────────────────────────────────

class _RecordState {
  final bool isReachedCancel;
  final bool isReachedLock;
  final bool isMoving;
  final bool isMovingVertical;
  final bool isHorizontalMoving;
  final double roundedOpacity;
  final double roundedContainerHorizontal;
  final double onHorizontalButtonScale;
  final double verticalScale;
  final double roundedContainerVal;
  final double xAxisVal;
  final double dyOffsetVerticalUpdate;
  final bool startRecording;
  final bool showSlideToCancel;

  const _RecordState({
    required this.isReachedCancel,
    required this.isReachedLock,
    required this.isMoving,
    required this.isMovingVertical,
    required this.isHorizontalMoving,
    required this.roundedOpacity,
    required this.roundedContainerHorizontal,
    required this.onHorizontalButtonScale,
    required this.verticalScale,
    required this.roundedContainerVal,
    required this.xAxisVal,
    required this.dyOffsetVerticalUpdate,
    required this.startRecording,
    required this.showSlideToCancel,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// MAIN WIDGET
// ─────────────────────────────────────────────────────────────────────────────

class AnimatedChatRecordButton extends StatefulWidget {
  final RecordButtonConfig config;
  final RecordingContainerConfig recordingContainerConfig;
  final TextEditingController? textEditingController;
  final String? recordingOutputPath;
  final void Function(File? file, [List<double>? amplitudes]) onRecordingEnd;
  final void Function(String text) onSend;
  final Future<String?> Function(File file, [List<double>? amplitudes])?
  onVoiceToText;
  final void Function(bool isRecording)? onStartRecording;
  final void Function(bool isLocked)? onLockedRecording;
  final double bottomPosition;
  final VoidCallback? onPressCamera;
  final VoidCallback? onPressGallery;
  final VoidCallback? onPressFile;

  /// Icon shown in the text field that calls [onPressFile].
  /// Pass null (the default) to remove it.
  final Widget? attachmentIcon;

  /// Icon shown in the text field that calls [onPressCamera].
  /// Pass null (the default) to remove it.
  final Widget? cameraIcon;

  /// Icon shown in the text field that calls [onPressGallery].
  /// Pass null (the default) to remove it.
  final Widget? galleryIcon;
  final List<File>? attachedImages;
  final List<File>? attachedFiles;
  final void Function(File file)? onRemoveAttachment;
  final Color arrowColor;
  final Color lockColorFirst;
  final Color lockColorSecond;
  final bool loading;
  final bool autoFocus;
  // Simple direct overrides (useful for one-line customization).
  final String? textFieldHint;
  final Color? recordButtonColor;
  final Color? sendButtonColor;
  final Color? textFieldFillColor;
  final Color? textFieldBorderColor;
  final TextStyle? textFieldStyle;
  final TextStyle? textFieldHintStyle;
  final EdgeInsetsGeometry? containersPadding;
  final double? recordButtonSize;
  final double? recordButtonScaleVal;
  final double? slideUpContainerWidth;
  final BorderRadius? textFieldBorderRadius;
  final double? slideUpContainerHeight;
  final Color? slideUpContainerColor;
  final Color? recordingBackgroundColor;
  final Color? waveformBaseColor;
  final Color? waveformActiveColor;
  final Color? recordingDurationColor;
  final Color? recordingSendButtonColor;
  final Color? recordingDeleteIconColor;

  AnimatedChatRecordButton({
    super.key,
    RecordButtonConfig? config,
    RecordingContainerConfig? recordingContainerConfig,
    this.textEditingController,
    this.recordingOutputPath,
    required this.onRecordingEnd,
    required this.onSend,
    this.onVoiceToText,
    this.onStartRecording,
    this.onLockedRecording,
    this.bottomPosition = 5,
    this.onPressCamera,
    this.onPressGallery,
    this.onPressFile,
    this.attachmentIcon,
    this.cameraIcon,
    this.galleryIcon,
    this.attachedImages,
    this.attachedFiles,
    this.onRemoveAttachment,
    this.arrowColor = Colors.grey,
    this.lockColorFirst = Colors.grey,
    this.lockColorSecond = const Color(0xFF075E54),
    this.loading = false,
    this.autoFocus = false,
    this.textFieldHint,
    this.recordButtonColor,
    this.sendButtonColor,
    this.textFieldFillColor,
    this.textFieldBorderColor,
    this.textFieldStyle,
    this.textFieldHintStyle,
    this.containersPadding,
    this.recordButtonSize,
    this.recordButtonScaleVal,
    this.slideUpContainerWidth,
    this.textFieldBorderRadius,
    this.slideUpContainerHeight,
    this.slideUpContainerColor,
    this.recordingBackgroundColor,
    this.waveformBaseColor,
    this.waveformActiveColor,
    this.recordingDurationColor,
    this.recordingSendButtonColor,
    this.recordingDeleteIconColor,
  }) : config = RecordButtonConfig(
         slideUpContainerHeight:
             slideUpContainerHeight ?? config?.slideUpContainerHeight,
         slideUpContainerColor:
             slideUpContainerColor ??
             config?.slideUpContainerColor ??
             Colors.white,
         recordButtonColor:
             recordButtonColor ??
             config?.recordButtonColor ??
             const Color(0xFF075E54),
         sendButtonColor:
             sendButtonColor ??
             config?.sendButtonColor ??
             const Color(0xFF075E54),
         textFieldFillColor:
             textFieldFillColor ?? config?.textFieldFillColor ?? Colors.white,
         textFieldBorderColor:
             textFieldBorderColor ??
             config?.textFieldBorderColor ??
             const Color(0xFFDDDDDD),
         textFieldHint: textFieldHint ?? config?.textFieldHint ?? 'Message',
         textFieldStyle: textFieldStyle ?? config?.textFieldStyle,
         textFieldHintStyle: textFieldHintStyle ?? config?.textFieldHintStyle,
         containersPadding:
             containersPadding ??
             config?.containersPadding ??
             const EdgeInsets.only(left: 8),
         recordButtonSize: recordButtonSize ?? config?.recordButtonSize ?? 35,
         recordButtonScaleVal:
             recordButtonScaleVal ?? config?.recordButtonScaleVal ?? 2.0,
         slideUpContainerWidth:
             slideUpContainerWidth ?? config?.slideUpContainerWidth ?? 33,
         textFieldBorderRadius:
             textFieldBorderRadius ??
             config?.textFieldBorderRadius ??
             const BorderRadius.all(Radius.circular(24)),
       ),
       recordingContainerConfig = RecordingContainerConfig(
         backgroundColor:
             recordingBackgroundColor ??
             recordingContainerConfig?.backgroundColor ??
             Colors.white,
         waveformBaseColor:
             waveformBaseColor ??
             recordingContainerConfig?.waveformBaseColor ??
             const Color(0xFFBDBDBD),
         waveformActiveColor:
             waveformActiveColor ??
             recordingContainerConfig?.waveformActiveColor ??
             const Color(0xFF075E54),
         durationColor:
             recordingDurationColor ??
             recordingContainerConfig?.durationColor ??
             Colors.black87,
         sendButtonColor:
             recordingSendButtonColor ??
             recordingContainerConfig?.sendButtonColor ??
             Colors.black87,
         deleteIconColor:
             recordingDeleteIconColor ??
             recordingContainerConfig?.deleteIconColor ??
             Colors.redAccent,
       );

  @override
  State<AnimatedChatRecordButton> createState() =>
      _AnimatedChatRecordButtonState();
}

class _AnimatedChatRecordButtonState extends State<AnimatedChatRecordButton>
    with TickerProviderStateMixin {
  late _AnimationEngine _engine;
  late FocusNode _focusNode;
  bool _hasText = false;

  // ── lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _requestPermissions();
    _engine = _AnimationEngine(vsync: this);
    _engine.initialize(
      lockColorFirst: widget.lockColorFirst,
      lockColorSecond: widget.lockColorSecond,
      containerHeight: widget.config.slideUpContainerHeight ?? 150,
      buttonSize: widget.config.recordButtonSize,
      buttonScale: widget.config.recordButtonScaleVal,
      containerWidth: widget.config.slideUpContainerWidth,
    );
    _setupTextListener();
    if (widget.autoFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focusNode.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedChatRecordButton old) {
    super.didUpdateWidget(old);
    if (old.textEditingController != widget.textEditingController) {
      old.textEditingController?.removeListener(_onTextChanged);
      _setupTextListener();
    }
    final imagesChanged =
        (old.attachedImages?.length ?? 0) !=
        (widget.attachedImages?.length ?? 0);
    final filesChanged =
        (old.attachedFiles?.length ?? 0) != (widget.attachedFiles?.length ?? 0);
    if (imagesChanged || filesChanged) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.dispose();
    widget.textEditingController?.removeListener(_onTextChanged);
    _engine.dispose();
    super.dispose();
  }

  // ── helpers ───────────────────────────────────────────────────────────────

  void _setupTextListener() {
    widget.textEditingController?.addListener(_onTextChanged);
    _onTextChanged();
  }

  void _onTextChanged() {
    final now = _hasContent;
    if (now != _hasText) setState(() => _hasText = now);
  }

  bool get _hasContent =>
      (widget.textEditingController?.text.trim().isNotEmpty ?? false) ||
      (widget.attachedImages?.isNotEmpty ?? false) ||
      (widget.attachedFiles?.isNotEmpty ?? false);

  void _requestPermissions() async {
    // Wrapped in try/catch: permission_handler throws MissingPluginException
    // on simulator/web or when native plugin is not fully linked.
    try {
      await Permission.microphone.request();
    } catch (e) {
      log('mic perm: \$e');
    }
    try {
      await Permission.storage.request();
    } catch (e) {
      log('storage perm: \$e');
    }
  }

  // ── recording control ─────────────────────────────────────────────────────

  void _startRecording() {
    widget.textEditingController?.clear();
    setState(() => _hasText = false);
    _engine.startAnimation();
    _engine.startTimer();
    _engine.startMicFade();
    _engine.startRecording.value = true;
    _engine.audio.startRecording(filePath: widget.recordingOutputPath);
    unawaited(_engine.startAmplitudeCapture());
    widget.onStartRecording?.call(true);
    HapticFeedback.mediumImpact();
  }

  void _endRecording({required bool isLocked, required bool isCanceled}) {
    _engine.startRecording.value = false;
    _engine.reverseAnimation();
    if (!isLocked && !isCanceled) {
      _engine.stopTimer();
      _engine.stopMicFade();
      _engine.startRecording.value = false;
      _finishAndEmit();
      widget.onLockedRecording?.call(false);
      widget.onStartRecording?.call(false);
    } else if (isLocked) {
      widget.onLockedRecording?.call(true);
    } else if (isCanceled) {
      widget.onLockedRecording?.call(false);
      _engine.stopMicFade();
      _engine.stopTimer();
      _cancelRecording();
      _engine.hideSlideToCancel();
    }
  }

  Future<void> _finishAndEmit() async {
    final file = await _engine.audio.stopRecording();
    await _engine.stopAmplitudeCapture();
    final amps = List<double>.from(_engine.amplitudes);
    await _handleRecordedOutput(file, amps.isNotEmpty ? amps : null);
  }

  Future<void> _handleRecordedOutput(
    File? file, [
    List<double>? amplitudes,
  ]) async {
    if (file == null) return;

    if (widget.onVoiceToText != null) {
      try {
        final transcribedText = await widget.onVoiceToText!.call(
          file,
          amplitudes,
        );
        final cleaned = transcribedText?.trim() ?? '';
        if (cleaned.isNotEmpty) {
          widget.onSend(cleaned);
        }
        return;
      } catch (e) {
        log('voice-to-text error: $e');
        return;
      }
    }

    widget.onRecordingEnd(file, amplitudes);
  }

  Future<void> _cancelRecording() async {
    final file = await _engine.audio.stopRecording();
    await _engine.stopAmplitudeCapture();
    _engine.startRecording.value = false;
    if (file != null) {
      try {
        await file.delete();
      } catch (_) {}
    }
    _engine.hideSlideToCancel();
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ListenableBuilder(
      listenable: _engine,
      builder: (context, _) {
        final s = _engine.snapshot;
        return AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: size.width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedOpacity(
                  opacity: s.isReachedLock ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  child: _MainContainer(
                    size: size,
                    state: s,
                    engine: _engine,
                    widget: widget,
                    hasContent: _hasText,
                    focusNode: _focusNode,
                    onRecordStart: _startRecording,
                    onRecordEnd: _endRecording,
                  ),
                ),
                if (s.isReachedLock)
                  _LockedRecordingBar(
                    engine: _engine,
                    config: widget.recordingContainerConfig,
                    onRecordingEnd: _handleRecordedOutput,
                    onLockedRecording: widget.onLockedRecording,
                    onStartRecording: widget.onStartRecording,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MAIN CONTAINER (text field + record button + slide-up lock pill)
// ─────────────────────────────────────────────────────────────────────────────

class _MainContainer extends StatelessWidget {
  final Size size;
  final _RecordState state;
  final _AnimationEngine engine;
  final AnimatedChatRecordButton widget;
  final bool hasContent;
  final FocusNode focusNode;
  final VoidCallback onRecordStart;
  final void Function({required bool isLocked, required bool isCanceled})
  onRecordEnd;

  const _MainContainer({
    required this.size,
    required this.state,
    required this.engine,
    required this.widget,
    required this.hasContent,
    required this.focusNode,
    required this.onRecordStart,
    required this.onRecordEnd,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: state.isReachedLock,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(
              left: 8,
              right: 8,
              bottom: widget.bottomPosition,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _TextField(
                    state: state,
                    engine: engine,
                    widget: widget,
                    focusNode: focusNode,
                  ),
                ),
                const SizedBox(width: 8),
                _RecordOrSendButton(
                  state: state,
                  engine: engine,
                  widget: widget,
                  hasContent: hasContent,
                  onRecordStart: onRecordStart,
                  onRecordEnd: onRecordEnd,
                ),
              ],
            ),
          ),
          if (state.showSlideToCancel && !state.isReachedLock)
            _SlideToCancelWidget(
              opacity: state.roundedOpacity,
              isReachedCancel: state.isReachedCancel,
            ),
          if (state.isMoving)
            _LockPill(state: state, engine: engine, widget: widget),
        ],
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// TEXT FIELD
// ─────────────────────────────────────────────────────────────────────────────

class _TextField extends StatelessWidget {
  final _RecordState state;
  final _AnimationEngine engine;
  final AnimatedChatRecordButton widget;
  final FocusNode focusNode;

  const _TextField({
    required this.state,
    required this.engine,
    required this.widget,
    required this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final hasImages = widget.attachedImages?.isNotEmpty ?? false;
    final hasFiles = widget.attachedFiles?.isNotEmpty ?? false;
    final hasAttachments = hasImages || hasFiles;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasAttachments && !state.isMoving) _AttachmentsRow(widget: widget),
        if (hasAttachments && !state.isMoving) const SizedBox(height: 6),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: widget.config.recordButtonSize,
            maxHeight:
                widget.config.recordButtonSize * 6 +
                (hasAttachments ? 96.0 : 0),
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: engine.secondsElapsed,
            builder: (context, secs, _) {
              return _ChatTextField(
                controller: widget.textEditingController,
                focusNode: focusNode,
                config: widget.config,
                isRecording: state.isMoving,
                recordingSeconds: secs,
                autoFocus: widget.autoFocus,
                attachmentIcon: widget.attachmentIcon,
                cameraIcon: widget.cameraIcon,
                galleryIcon: widget.galleryIcon,
                onPressFile: widget.onPressFile,
                onPressCamera: widget.onPressCamera,
                onPressGallery: widget.onPressGallery,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The actual styled TextField
class _ChatTextField extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final RecordButtonConfig config;
  final bool isRecording;
  final int recordingSeconds;
  final bool autoFocus;
  final Widget? attachmentIcon;
  final Widget? cameraIcon;
  final Widget? galleryIcon;
  final VoidCallback? onPressFile;
  final VoidCallback? onPressCamera;
  final VoidCallback? onPressGallery;

  const _ChatTextField({
    this.controller,
    this.focusNode,
    required this.config,
    required this.isRecording,
    required this.recordingSeconds,
    required this.autoFocus,
    this.attachmentIcon,
    this.cameraIcon,
    this.galleryIcon,
    this.onPressFile,
    this.onPressCamera,
    this.onPressGallery,
  });

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      cursorColor: isRecording ? Colors.transparent : Colors.black,
      style:
          config.textFieldStyle ??
          const TextStyle(fontSize: 16, color: Colors.black),
      enabled: true,
      autofocus: autoFocus,
      textAlign: TextAlign.start,
      minLines: 1,
      maxLines: 5,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        hintText: isRecording ? '' : config.textFieldHint,
        hintStyle:
            config.textFieldHintStyle ??
            const TextStyle(fontSize: 15, color: Colors.grey),
        fillColor: config.textFieldFillColor,
        filled: true,
        counter: const Offstage(),
        errorBorder: _inputBorder(),
        focusedErrorBorder: _inputBorder(),
        enabledBorder: _inputBorder(),
        disabledBorder: _inputBorder(),
        focusedBorder: _inputBorder(),
        border: _inputBorder(),
        prefixIcon: isRecording
            ? Padding(
                padding: const EdgeInsets.only(left: 12, right: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _PulsingDot(color: Colors.red),
                    const SizedBox(width: 18),
                    Text(
                      _formatTime(recordingSeconds),
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              )
            : null,
        suffixIcon: isRecording ? null : _fieldIcons(),
        // Keeps the field from growing to the default 48px icon height.
        suffixIconConstraints: const BoxConstraints(),
      ),
    );
  }

  /// Returns null when every icon is null, so the field reserves no space.
  Widget? _fieldIcons() {
    final icons = [
      if (attachmentIcon != null) _fieldIcon(attachmentIcon!, onPressFile),
      if (cameraIcon != null) _fieldIcon(cameraIcon!, onPressCamera),
      if (galleryIcon != null) _fieldIcon(galleryIcon!, onPressGallery),
    ];
    if (icons.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Row(mainAxisSize: MainAxisSize.min, children: icons),
    );
  }

  Widget _fieldIcon(Widget icon, VoidCallback? onPressed) {
    return IconButton(
      icon: icon,
      onPressed: onPressed,
      iconSize: 22,
      color: Colors.grey,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  InputBorder _inputBorder() {
    return OutlineInputBorder(
      borderSide: BorderSide(color: config.textFieldBorderColor, width: 1),
      borderRadius: config.textFieldBorderRadius,
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// ATTACHMENTS ROW
// ─────────────────────────────────────────────────────────────────────────────

class _AttachmentsRow extends StatelessWidget {
  final AnimatedChatRecordButton widget;
  const _AttachmentsRow({required this.widget});

  @override
  Widget build(BuildContext context) {
    final images = widget.attachedImages ?? [];
    final files = widget.attachedFiles ?? [];

    return SizedBox(
      height: 90,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...images.map(
            (f) => _AttachThumbnail.image(
              file: f,
              loading: widget.loading,
              onRemove: () => widget.onRemoveAttachment?.call(f),
            ),
          ),
          ...files.map(
            (f) => _AttachThumbnail.file(
              file: f,
              loading: widget.loading,
              onRemove: () => widget.onRemoveAttachment?.call(f),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachThumbnail extends StatelessWidget {
  final File file;
  final bool loading;
  final VoidCallback? onRemove;
  final bool isImage;

  const _AttachThumbnail.image({
    required this.file,
    required this.loading,
    this.onRemove,
  }) : isImage = true;

  const _AttachThumbnail.file({
    required this.file,
    required this.loading,
    this.onRemove,
  }) : isImage = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: isImage
                ? Image.file(file, width: 80, height: 80, fit: BoxFit.cover)
                : Container(
                    width: 80,
                    height: 80,
                    color: Colors.grey.shade200,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.insert_drive_file,
                          size: 28,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            file.path.split('/').last,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (loading)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LOCK PILL (slide-up container with lock icon)
// ─────────────────────────────────────────────────────────────────────────────

class _LockPill extends StatelessWidget {
  final _RecordState state;
  final _AnimationEngine engine;
  final AnimatedChatRecordButton widget;

  const _LockPill({
    required this.state,
    required this.engine,
    required this.widget,
  });

  double _containerHeight() {
    if (state.isHorizontalMoving &&
        state.roundedContainerHorizontal.abs() > 0.6) {
      return (engine.containerHeight + state.roundedContainerHorizontal).clamp(
        widget.config.recordButtonSize,
        engine.containerHeight,
      );
    }
    if (!state.isMovingVertical &&
        state.roundedContainerVal != engine.lockValue) {
      return engine.roundedVerticalContainerAnimationHight.value;
    }
    return (engine.containerHeight + state.roundedContainerVal * 1.2).clamp(
      widget.config.slideUpContainerWidth,
      engine.containerHeight,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        engine.roundedVerticalContainerAnimationHight,
        engine.roundedVerticalContainerAnimation,
      ]),
      builder: (_, __) => Positioned(
        width: widget.config.slideUpContainerWidth,
        height: _containerHeight(),
        bottom: widget.config.recordButtonSize + 15,
        right: 10,
        child: Opacity(
          opacity: state.roundedOpacity,
          child: Transform.translate(
            offset: Offset(
              0,
              state.roundedContainerVal * 1.8 + widget.config.recordButtonSize,
            ),
            child: Transform.scale(
              scale: engine.roundedVerticalContainerAnimation.value,
              child: _LockPillBody(
                engine: engine,
                arrowColor: widget.arrowColor,
                containerColor: widget.config.slideUpContainerColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockPillBody extends StatelessWidget {
  final _AnimationEngine engine;
  final Color arrowColor;
  final Color containerColor;

  const _LockPillBody({
    required this.engine,
    required this.arrowColor,
    required this.containerColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        engine.colorAnimation,
        engine.slideUpArrowAnimation,
        engine.shackleAnimation,
      ]),
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          color: containerColor,
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: StaggeredSlideIn(
          direction: SlideDirection.left,
          child: Stack(
            children: [
              _LockShackle(engine: engine),
              _LockBody(engine: engine),
              _ArrowIcon(engine: engine, arrowColor: arrowColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _LockShackle extends StatelessWidget {
  final _AnimationEngine engine;
  const _LockShackle({required this.engine});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: engine.isMovingVertical,
      builder: (_, isMovingVertical, __) => ValueListenableBuilder(
        valueListenable: engine.isReachedLock,
        builder: (_, isReachedLock, __) => ValueListenableBuilder(
          valueListenable: engine.shackleLock,
          builder: (_, shackleLock, __) {
            final base = engine.containerWidth * 0.3;
            final top = isMovingVertical
                ? (base * 0.6 + shackleLock).clamp(base * 0.2, base)
                : isReachedLock
                ? base
                : engine.shackleAnimation.value;

            return Positioned(
              left: 0,
              right: 0,
              top: top,
              child: CustomPaint(
                size: Size(engine.buttonSize, engine.containerHeight),
                painter: _LockShacklePainter(
                  color: engine.colorAnimation.value ?? Colors.grey,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LockBody extends StatelessWidget {
  final _AnimationEngine engine;
  const _LockBody({required this.engine});

  @override
  Widget build(BuildContext context) {
    final w = engine.containerWidth;
    return Positioned(
      top: w * 0.5 - w * 0.1,
      left: w * 0.5 - w * 0.15,
      child: Container(
        width: w * 0.3,
        height: w * 0.3,
        decoration: BoxDecoration(
          color: engine.colorAnimation.value ?? Colors.grey,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

class _ArrowIcon extends StatelessWidget {
  final _AnimationEngine engine;
  final Color arrowColor;
  const _ArrowIcon({required this.engine, required this.arrowColor});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top:
          (engine.containerHeight - 20) * 0.65 -
          engine.containerWidth * 0.5 +
          engine.slideUpArrowAnimation.value,
      child: ValueListenableBuilder(
        valueListenable: engine.isMovingVertical,
        builder: (_, isVertical, __) => ValueListenableBuilder(
          valueListenable: engine.arrowOpacity,
          builder: (_, opacity, __) => Opacity(
            opacity: isVertical ? opacity : 1.0,
            child: Icon(
              Icons.keyboard_arrow_up_rounded,
              color: arrowColor,
              size: 16,
            ),
          ),
        ),
      ),
    );
  }
}

class _LockShacklePainter extends CustomPainter {
  final Color color;
  const _LockShacklePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const wf = 0.4;
    const hf = 0.03;
    const ih = 0.09;
    path.moveTo(size.width * wf, size.height * ih);
    path.lineTo(size.width * wf, size.height * hf);
    path.arcToPoint(
      Offset(size.width * (1 - wf), size.height * hf),
      clockwise: true,
      radius: Radius.circular(size.width * 0.1),
    );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LockShacklePainter old) => old.color != color;
}

// ─────────────────────────────────────────────────────────────────────────────
// RECORD / SEND BUTTON
// ─────────────────────────────────────────────────────────────────────────────

class _RecordOrSendButton extends StatefulWidget {
  final _RecordState state;
  final _AnimationEngine engine;
  final AnimatedChatRecordButton widget;
  final bool hasContent;
  final VoidCallback onRecordStart;
  final void Function({required bool isLocked, required bool isCanceled})
  onRecordEnd;

  const _RecordOrSendButton({
    required this.state,
    required this.engine,
    required this.widget,
    required this.hasContent,
    required this.onRecordStart,
    required this.onRecordEnd,
  });

  @override
  State<_RecordOrSendButton> createState() => _RecordOrSendButtonState();
}

class _RecordOrSendButtonState extends State<_RecordOrSendButton> {
  bool _didCancelDuringDrag = false;

  double _buttonScale() {
    if (widget.state.isMovingVertical) return widget.state.verticalScale;
    if (widget.state.isHorizontalMoving) {
      return widget.state.onHorizontalButtonScale;
    }
    return widget.engine.scaleAnimation.value;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.widget.config.slideUpContainerWidth,
      child: Center(child: _buildButton()),
    );
  }

  Widget _buildButton() {
    if (widget.widget.loading) {
      return _CircleButton.loading(config: widget.widget.config);
    }

    if (widget.hasContent) {
      return _CircleButton.send(
        config: widget.widget.config,
        onTap: () {
          widget.widget.onSend(widget.widget.textEditingController?.text ?? '');
          widget.widget.textEditingController?.clear();
        },
      );
    }

    return GestureDetector(
      onPanStart: (details) {
        _didCancelDuringDrag = false;
        widget.onRecordStart();
      },
      onPanUpdate: (details) {
        if (!widget.state.startRecording) return;
        widget.engine.onPanUpdate(details);
        // Cancel immediately when the drag reaches cancel threshold.
        if (!_didCancelDuringDrag && widget.engine.isReachedCancel.value) {
          _didCancelDuringDrag = true;
          widget.onRecordEnd(isLocked: false, isCanceled: true);
          widget.engine.onImmediateCancel();
        }
      },
      onPanEnd: (details) {
        if (_didCancelDuringDrag) {
          _didCancelDuringDrag = false;
          widget.engine.onPanEnd(details);
          return;
        }
        widget.onRecordEnd(
          isLocked: widget.state.isReachedLock,
          isCanceled: widget.state.isReachedCancel,
        );
        widget.engine.onPanEnd(details);
      },
      onPanCancel: () {
        widget.engine.reverseAnimation();
        widget.onRecordEnd(isLocked: false, isCanceled: true);
      },
      child: AnimatedOpacity(
        opacity: widget.state.isReachedLock ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Transform.translate(
          offset: Offset(
            widget.state.xAxisVal,
            widget.state.dyOffsetVerticalUpdate,
          ),
          child: Transform.scale(
            scale: _buttonScale(),
            child: _CircleButton.mic(config: widget.widget.config),
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final Widget child;
  final Color color;
  final double size;
  final VoidCallback? onTap;

  const _CircleButton({
    required this.child,
    required this.color,
    required this.size,
    this.onTap,
  });

  factory _CircleButton.mic({required RecordButtonConfig config}) =>
      _CircleButton(
        color: config.recordButtonColor,
        size: config.recordButtonSize,
        child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
      );

  factory _CircleButton.send({
    required RecordButtonConfig config,
    required VoidCallback onTap,
  }) => _CircleButton(
    color: config.sendButtonColor,
    size: config.recordButtonSize,
    onTap: onTap,
    child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
  );

  factory _CircleButton.loading({required RecordButtonConfig config}) =>
      _CircleButton(
        color: config.recordButtonColor,
        size: config.recordButtonSize,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: size - 2,
      height: size - 2,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(child: child),
    );

    return onTap != null
        ? GestureDetector(onTap: onTap, child: circle)
        : circle;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LOCKED RECORDING BAR
// ─────────────────────────────────────────────────────────────────────────────

class _LockedRecordingBar extends StatelessWidget {
  final _AnimationEngine engine;
  final RecordingContainerConfig config;
  final Future<void> Function(File?, [List<double>?]) onRecordingEnd;
  final void Function(bool)? onLockedRecording;
  final void Function(bool)? onStartRecording;

  const _LockedRecordingBar({
    required this.engine,
    required this.config,
    required this.onRecordingEnd,
    this.onLockedRecording,
    this.onStartRecording,
  });

  void _delete() {
    unawaited(engine.stopAmplitudeCapture());
    engine.toggleLock();
    engine.stopTimer();
    engine.startRecording.value = false;
    engine.amplitudes.clear();
    engine.shouldStartVisualizer.value = false;
    onLockedRecording?.call(false);
  }

  Future<void> _send() async {
    engine.toggleLock();
    engine.stopTimer();
    engine.startRecording.value = false;

    final file = await engine.audio.stopRecording();
    await engine.stopAmplitudeCapture();
    if (file != null) {
      final amps = List<double>.from(engine.amplitudes);
      await onRecordingEnd(file, amps.isNotEmpty ? amps : null);
    }

    engine.amplitudes.clear();
    engine.shouldStartVisualizer.value = false;
    onLockedRecording?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    const sidePad = 8.0;
    const gap = 8.0;
    return Material(
      elevation: 4,
      color: config.backgroundColor,
      child: ValueListenableBuilder<int>(
        valueListenable: engine.secondsElapsed,
        builder: (_, secs, __) => Padding(
          padding: const EdgeInsets.fromLTRB(sidePad, 10, sidePad, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 4),
                  Text(
                    _formatTime(secs),
                    style: TextStyle(
                      color: config.durationColor,
                      fontSize: 15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    child: _LiveWaveform(
                      engine: engine,
                      activeColor: config.waveformActiveColor,
                      baseColor: config.waveformBaseColor,
                    ),
                  ),
                  const SizedBox(width: gap),
                  const SizedBox(
                    width: 18,
                    child: Center(child: _PulsingDot(color: Colors.red)),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: _delete,
                    icon: Icon(
                      Icons.delete_rounded,
                      color: config.deleteIconColor,
                      size: 26,
                    ),
                    tooltip: 'Delete',
                  ),
                  GestureDetector(
                    onTap: _send,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: config.sendButtonColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }
}

/// Animated mic icon that pulses while recording
class _PulsingMic extends StatefulWidget {
  final Color color;
  const _PulsingMic({required this.color});

  @override
  State<_PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<_PulsingMic>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _anim = Tween(
      begin: 0.8, // thoda chhota start
      end: 1.2, // thoda bada scale
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _anim,
      child: Icon(
        Icons.mic, // mic icon instead of dot
        color: widget.color,
        size: 28,
      ),
    );
  }
}

/// Animated red dot that pulses while recording
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _anim = Tween(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _anim,
    child: SizedBox(width: 10, child: Icon(Icons.mic, size: 22)),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// LIVE WAVEFORM
// ─────────────────────────────────────────────────────────────────────────────
class _LiveWaveform extends StatefulWidget {
  final _AnimationEngine engine;
  final Color activeColor;
  final Color baseColor;

  const _LiveWaveform({
    required this.engine,
    required this.activeColor,
    required this.baseColor,
  });

  @override
  State<_LiveWaveform> createState() => _LiveWaveformState();
}

class _LiveWaveformState extends State<_LiveWaveform> {
  final List<double> _bars = [];
  double _smoothedAmp = 0.0;
  double _dynamicPeak = 0.18;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!mounted) return;
      // Smooth jittery mic updates and normalize against moving peak so
      // loud voice produces visibly larger bars than soft voice.
      final latestAmp = widget.engine.audio.currentAmplitude.value.clamp(
        0.0,
        1.0,
      );
      _smoothedAmp = (_smoothedAmp * 0.64) + (latestAmp * 0.36);
      _dynamicPeak = math.max(_smoothedAmp, _dynamicPeak * 0.988);
      final normalized = (_smoothedAmp / (_dynamicPeak + 1e-6)).clamp(0.0, 1.0);
      final gated = normalized < 0.02 ? 0.0 : normalized;

      setState(() {
        _bars.add(gated);
        const max = 60;
        if (_bars.length > max) _bars.removeAt(0);
      });
    });
  }

  @override
  void didUpdateWidget(covariant _LiveWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Visualizer ko yahan mat stop karo agar locked mode mein ho
    // stop sirf jab recording completely end ho (_send ya _delete mein)
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.engine.shouldStartVisualizer,
      builder: (_, active, __) {
        if (!active || _bars.isEmpty) {
          return const SizedBox(
            height: 40,
            child: Center(
              child: Text(
                'typingEllipsis',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        return SizedBox(
          height: 40,
          child: LayoutBuilder(
            builder: (_, constraints) {
              final maxH = constraints.maxHeight / 3.5;
              const perBarWidth = 4.4;
              final barsToShow = (constraints.maxWidth / perBarWidth)
                  .floor()
                  .clamp(20, 80);
              final recent = _bars.length <= barsToShow
                  ? _bars
                  : _bars.sublist(_bars.length - barsToShow);
              return ClipRect(
                child: SizedBox(
                  height: constraints.maxHeight,
                  width: constraints.maxWidth,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: recent.reversed.toList().asMap().entries.map((
                      entry,
                    ) {
                      final index = entry.key;
                      final amp = entry.value;
                      final h = (math.pow(amp, 0.62) * maxH).clamp(2.0, maxH);
                      final fade = (1.0 - (index / (recent.length + 1)) * 0.55)
                          .clamp(0.45, 1.0);
                      return _WaveBar(
                        height: h,
                        color: Color.lerp(
                          widget.baseColor,
                          widget.activeColor,
                          (1.0 - index / (recent.length + 1)).clamp(0.0, 1.0),
                        )!.withValues(alpha: fade),
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _WaveBar extends StatelessWidget {
  final double height;
  final Color color;

  const _WaveBar({required this.height, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      margin: const EdgeInsets.symmetric(horizontal: 0.7),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Bar(height: height, color: color, top: true),
          _Bar(height: height, color: color, top: false),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double height;
  final Color color;
  final bool top;
  const _Bar({required this.height, required this.color, required this.top});

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: 3,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.vertical(
        top: top ? const Radius.circular(3) : Radius.zero,
        bottom: top ? Radius.zero : const Radius.circular(3),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// ANIMATION ENGINE  (replaces AnimationGlop, now a proper ChangeNotifier)
// ─────────────────────────────────────────────────────────────────────────────
class _AnimationEngine extends ChangeNotifier {
  // ── animation controllers ─────────────────────────────────────────────────
  late AnimationController _mainCtrl;
  late AnimationController _vertContainerCtrl;
  late AnimationController _vertContainerHightCtrl;
  late AnimationController _arrowCtrl;
  late AnimationController _colorCtrl;
  late AnimationController _micFadeCtrl;
  late AnimationController _shackleCtrl;
  final ValueNotifier<bool> startRecording = ValueNotifier(false);
  final ValueNotifier<bool> showSlideToCancel = ValueNotifier(false);
  // ── animations ────────────────────────────────────────────────────────────
  late Animation<double> _scaleAnim;
  late Animation<double> _vertContainerAnim;
  late Animation<double> _vertContainerHightAnim;
  late Animation<double> _arrowAnim;
  late Animation<Color?> colorAnimation;
  late Animation<double> shackleAnimation;

  Animation<double> get scaleAnimation => _scaleAnim;
  Animation<double> get roundedVerticalContainerAnimation => _vertContainerAnim;
  Animation<double> get roundedVerticalContainerAnimationHight =>
      _vertContainerHightAnim;
  Animation<double> get slideUpArrowAnimation => _arrowAnim;

  // ── value notifiers (kept for compatibility) ──────────────────────────────
  final ValueNotifier<bool> isReachedLock = ValueNotifier(false);
  final ValueNotifier<bool> isReachedCancel = ValueNotifier(false);
  final ValueNotifier<bool> isMoving = ValueNotifier(false);
  final ValueNotifier<bool> isMovingVertical = ValueNotifier(false);
  final ValueNotifier<bool> isHorizontalMoving = ValueNotifier(false);
  final ValueNotifier<double> onHorizontalButtonScale = ValueNotifier(1.9);
  final ValueNotifier<double> roundedOpacity = ValueNotifier(1.0);
  final ValueNotifier<double> shackleLock = ValueNotifier(0.0);
  final ValueNotifier<double> xAxisVal = ValueNotifier(0.0);
  final ValueNotifier<double> dyOffsetVerticalUpdate = ValueNotifier(0.0);
  final ValueNotifier<double> roundedContainerVal = ValueNotifier(0.0);
  final ValueNotifier<double> roundedContainerHorizontal = ValueNotifier(0.0);
  final ValueNotifier<double> verticalScale = ValueNotifier(1.0);
  final ValueNotifier<int> secondsElapsed = ValueNotifier(0);
  final ValueNotifier<bool> shouldStartVisualizer = ValueNotifier(false);
  final ValueNotifier<double> arrowOpacity = ValueNotifier(0.0);

  // ── state ─────────────────────────────────────────────────────────────────
  double containerHeight = 170;
  double containerWidth = 55;
  double buttonSize = 42;
  double buttonScale = 2.0;
  double lockValue = 0;
  Timer? _timer;
  Timer? _ampTimer;
  double _smoothedAmp = 0.0;
  double _dynamicPeak = 0.18;
  List<double> amplitudes = [];
  final AudioHandlers audio = AudioHandlers();

  _AnimationEngine({required TickerProvider vsync}) : _vsync = vsync;
  final TickerProvider _vsync;

  // ── snapshot for build ────────────────────────────────────────────────────
  _RecordState get snapshot => _RecordState(
    isReachedCancel: isReachedCancel.value,
    isReachedLock: isReachedLock.value,
    isMoving: isMoving.value,
    isMovingVertical: isMovingVertical.value,
    isHorizontalMoving: isHorizontalMoving.value,
    roundedOpacity: roundedOpacity.value,
    roundedContainerHorizontal: roundedContainerHorizontal.value,
    onHorizontalButtonScale: onHorizontalButtonScale.value,
    verticalScale: verticalScale.value,
    roundedContainerVal: roundedContainerVal.value,
    xAxisVal: xAxisVal.value,
    dyOffsetVerticalUpdate: dyOffsetVerticalUpdate.value,
    startRecording: startRecording.value,
    showSlideToCancel: showSlideToCancel.value,
  );

  void _notify() => notifyListeners();

  void hideSlideToCancel() {
    showSlideToCancel.value = false;
    roundedOpacity.value = 1.0;
    _notify();
  }

  // ── initialization ────────────────────────────────────────────────────────
  void initialize({
    double containerHeight = 170,
    required double buttonSize,
    double buttonScale = 2.0,
    double containerWidth = 55,
    required Color lockColorFirst,
    required Color lockColorSecond,
  }) {
    this.containerHeight = containerHeight;
    this.buttonSize = buttonSize;
    this.buttonScale = buttonScale;
    this.containerWidth = containerWidth;
    onHorizontalButtonScale.value = buttonScale;
    lockValue = -(containerHeight - 50).toDouble();

    _mainCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 350),
    );
    _vertContainerCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 200),
    );
    _vertContainerHightCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 700),
    );
    _arrowCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 300),
    );
    _colorCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 500),
    );
    _micFadeCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 300),
    );
    _shackleCtrl = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 700),
    );

    _scaleAnim =
        Tween(
            begin: 1.0,
            end: buttonScale,
          ).chain(CurveTween(curve: Curves.elasticOut)).animate(_mainCtrl)
          ..addListener(_notify);

    _vertContainerAnim = Tween(begin: 1.0, end: 1.6).animate(
      CurvedAnimation(parent: _vertContainerCtrl, curve: Curves.easeInOut),
    );

    _vertContainerHightAnim =
        Tween(begin: containerHeight, end: containerHeight + 10).animate(
          CurvedAnimation(
            parent: _vertContainerHightCtrl,
            curve: Curves.easeInOut,
          ),
        );

    _arrowAnim = Tween(
      begin: -10.0,
      end: 10.0,
    ).animate(CurvedAnimation(parent: _arrowCtrl, curve: Curves.easeInOut));

    colorAnimation = ColorTween(begin: lockColorFirst, end: lockColorSecond)
        .animate(
          CurvedAnimation(
            parent: _colorCtrl,
            curve: Curves.easeInOutCubicEmphasized,
          ),
        );

    shackleAnimation = Tween(
      begin: containerWidth * 0.3,
      end: containerWidth * 0.18,
    ).animate(CurvedAnimation(parent: _shackleCtrl, curve: Curves.easeInOut));

    // When vertical container animation finishes reversing, collapse
    _vertContainerCtrl.addStatusListener((status) {
      if (status == AnimationStatus.dismissed &&
          !_vertContainerCtrl.isAnimating) {
        roundedContainerVal.value = 0;
        isMoving.value = false;
        shouldStartVisualizer.value = true;
        _notify();
      }
    });

    // Forward all value notifier changes to notifyListeners
    for (final n in [
      isReachedLock,
      isReachedCancel,
      isMoving,
      isMovingVertical,
      isHorizontalMoving,
      onHorizontalButtonScale,
      roundedOpacity,
      shackleLock,
      xAxisVal,
      dyOffsetVerticalUpdate,
      roundedContainerVal,
      roundedContainerHorizontal,
      verticalScale,
      startRecording,
      showSlideToCancel,
    ]) {
      n.addListener(_notify);
    }
  }

  // ── animation helpers ─────────────────────────────────────────────────────
  void startAnimation() {
    _mainCtrl.forward();
    _vertContainerHightCtrl.repeat(reverse: true);
    _arrowCtrl.repeat(reverse: true);
    _shackleCtrl.repeat(reverse: true);
    isMoving.value = true;
    showSlideToCancel.value = true;
  }

  void reverseAnimation() {
    _mainCtrl.reverse();
    _arrowCtrl.reverse();
    _shackleCtrl.reverse();
    isMoving.value = false;
  }

  void startMicFade() => _micFadeCtrl.repeat(reverse: true);
  void stopMicFade() => _micFadeCtrl.reverse();

  void startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      secondsElapsed.value++;
    });
  }

  void stopTimer() {
    _timer?.cancel();
    secondsElapsed.value = 0;
  }

  Future<void> startAmplitudeCapture() async {
    amplitudes.clear();
    _smoothedAmp = 0.0;
    _dynamicPeak = 0.18;
    shouldStartVisualizer.value = true;
    await audio.startVisualizer();
    _ampTimer?.cancel();
    _ampTimer = Timer.periodic(const Duration(milliseconds: 60), (_) {
      final latestAmp = audio.currentAmplitude.value.clamp(0.0, 1.0);
      _smoothedAmp = (_smoothedAmp * 0.64) + (latestAmp * 0.36);
      _dynamicPeak = math.max(_smoothedAmp, _dynamicPeak * 0.988);
      final normalized = (_smoothedAmp / (_dynamicPeak + 1e-6)).clamp(0.0, 1.0);
      final gated = normalized < 0.02 ? 0.0 : normalized;
      amplitudes.add(gated);
      if (amplitudes.length > 2048) {
        amplitudes.removeRange(0, amplitudes.length - 2048);
      }
    });
  }

  Future<void> stopAmplitudeCapture() async {
    _ampTimer?.cancel();
    _ampTimer = null;
    await audio.stopVisualizer();
    shouldStartVisualizer.value = false;
  }

  void toggleLock() {
    isReachedLock.value = !isReachedLock.value;
    _colorCtrl.reverse();
  }

  void _startLockAnimation() {
    _vertContainerCtrl.repeat(reverse: true, count: 3);
  }

  // ── pan handling ──────────────────────────────────────────────────────────
  String _gestureDirection = 'none';
  double _initialDx = 0.0;
  double _initialDy = 0.0;
  void onPanUpdate(DragUpdateDetails details) {
    final dx = details.delta.dx;
    final dy = details.delta.dy;
    if (_gestureDirection == 'none') {
      _initialDx += dx;
      _initialDy += dy;
      // Faster, smoother axis lock so horizontal cancel feels responsive.
      if (_initialDx.abs() > 4 || _initialDy.abs() > 4) {
        if (_initialDx.abs() >= _initialDy.abs() && _initialDx < 0) {
          _gestureDirection = 'horizontal';
        } else if (_initialDy.abs() > _initialDx.abs()) {
          _gestureDirection = 'vertical';
        }
      }
      return;
    }
    if (_gestureDirection == 'horizontal') {
      _onHorizontalUpdate(dx);
    } else if (_gestureDirection == 'vertical') {
      _onVerticalUpdate(dy);
    }
  }

  void onPanEnd(DragEndDetails details) {
    _gestureDirection = 'none';
    _initialDx = 0.0;
    _initialDy = 0.0;
    _onVerticalEnd();
    _onHorizontalEnd();
    hideSlideToCancel();
  }

  void onImmediateCancel() {
    // Fully reset all gesture related values immediately.
    _gestureDirection = 'none';
    _initialDx = 0.0;
    _initialDy = 0.0;
    xAxisVal.value = 0.0;
    roundedContainerHorizontal.value = 0.0;
    roundedContainerVal.value = 0.0;
    dyOffsetVerticalUpdate.value = 0.0;
    roundedOpacity.value = 1.0;
    verticalScale.value = 1.0;
    isHorizontalMoving.value = false;
    isMovingVertical.value = false;
    isMoving.value = false;
    isReachedCancel.value = false;
    hideSlideToCancel();
    reverseAnimation();
  }

  void _onHorizontalUpdate(double dx) {
    isMoving.value = true;
    isHorizontalMoving.value = true;
    xAxisVal.value = (xAxisVal.value + dx * 1.1).clamp(
      -containerHeight * 1.1,
      0.0,
    );
    roundedContainerHorizontal.value = xAxisVal.value;
    final cancelThreshold = -containerHeight * 0.65;
    isReachedCancel.value = xAxisVal.value <= cancelThreshold;
    roundedOpacity.value =
        (1.0 - (xAxisVal.value.abs() / (containerHeight * 0.85))).clamp(
          0.2,
          1.0,
        );
    showSlideToCancel.value = true;

    // If user comes back close to origin while still holding,
    // allow re-deciding direction (lock/cancel) from origin again.
    if (xAxisVal.value.abs() <= 2) {
      xAxisVal.value = 0.0;
      roundedContainerHorizontal.value = 0.0;
      isReachedCancel.value = false;
      isHorizontalMoving.value = false;
      roundedOpacity.value = 1.0;
      _gestureDirection = 'none';
      _initialDx = 0.0;
      _initialDy = 0.0;
    }
  }

  void _onHorizontalEnd() {
    xAxisVal.value = 0.0;
    roundedContainerHorizontal.value = 0.0;
    roundedOpacity.value = 1.0;
    isReachedCancel.value = false;
    isHorizontalMoving.value = false;
    _gestureDirection = 'none';
    hideSlideToCancel();
  }

  void _onVerticalUpdate(double dy) {
    isMovingVertical.value = true;
    isMoving.value = true;
    dyOffsetVerticalUpdate.value = (dyOffsetVerticalUpdate.value + dy * 0.95)
        .clamp(lockValue, 0.0);
    roundedContainerVal.value = dyOffsetVerticalUpdate.value;
    if (dyOffsetVerticalUpdate.value <= lockValue + 10) {
      isReachedLock.value = true;
      if (!_colorCtrl.isAnimating) _colorCtrl.forward();
      _shackleCtrl.reverse();
      _startLockAnimation();
    }
    final progress = (dyOffsetVerticalUpdate.value.abs() / containerHeight)
        .clamp(0.0, 1.0);
    verticalScale.value = (buttonScale - progress * buttonScale * 3.2).clamp(
      0.35,
      buttonScale,
    );
    arrowOpacity.value = (1.0 - progress * 1.8).clamp(0.0, 1.0);

    // If user moves up a little (towards lock) but comes back to origin
    // without locking, release vertical lock so they can cancel horizontally.
    if (!isReachedLock.value && dyOffsetVerticalUpdate.value >= -2) {
      dyOffsetVerticalUpdate.value = 0.0;
      roundedContainerVal.value = 0.0;
      isMovingVertical.value = false;
      verticalScale.value = 1.0;
      arrowOpacity.value = 1.0;
      _gestureDirection = 'none';
      _initialDx = 0.0;
      _initialDy = 0.0;
    }
  }

  void _onVerticalEnd() {
    dyOffsetVerticalUpdate.value = 0;
    isMovingVertical.value = false;
    _resolveVerticalContainer(roundedContainerVal.value);
  }

  void _resolveVerticalContainer(double val) {
    if (val == lockValue) {
      isMoving.value = true;
      _startLockAnimation();
    } else {
      roundedContainerVal.value = 0;
      isMoving.value = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ampTimer?.cancel();
    _mainCtrl.dispose();
    _vertContainerCtrl.dispose();
    _vertContainerHightCtrl.dispose();
    _arrowCtrl.dispose();
    _colorCtrl.dispose();
    _micFadeCtrl.dispose();
    _shackleCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) => throw UnimplementedError();
}

// ─────────────────────────────────────────────────────────────────────────────
// AUDIO HANDLERS  (unchanged interface, cleaner internals)
// ─────────────────────────────────────────────────────────────────────────────

class AudioHandlers {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _ampSubscription;
  final ValueNotifier<double> currentAmplitude = ValueNotifier(0.0);

  static Future<String> _defaultPath() async {
    Directory dir;
    try {
      if (Platform.isAndroid) {
        dir =
            (await getExternalStorageDirectory()) ??
            await getTemporaryDirectory();
      } else {
        dir = await getApplicationDocumentsDirectory();
      }
    } catch (_) {
      // Fallback for platforms where a specific provider can be unsupported.
      dir = await getTemporaryDirectory();
    }
    final ts = DateTime.now().millisecondsSinceEpoch;
    return '${dir.path}/rec_$ts.m4a';
  }

  Future<bool> startRecording({String? filePath}) async {
    final path = filePath ?? await _defaultPath();
    await File(path).parent.create(recursive: true);
    try {
      if (!await _recorder.hasPermission()) return false;
      await _recorder.start(const RecordConfig(), path: path);
      return true;
    } catch (e) {
      log('startRecording error: $e');
      return false;
    }
  }

  Future<File?> stopRecording() async {
    try {
      final path = await _recorder.stop();
      if (path == null || path.isEmpty) return null;
      return File(path);
    } catch (e) {
      log('stopRecording error: $e');
      return null;
    }
  }

  Future<void> startVisualizer() async {
    await _ampSubscription?.cancel();
    _ampSubscription = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 60))
        .listen(
          (amp) {
            // record package gives dB, usually in a negative range.
            final db = amp.current;
            final linear = math.pow(10.0, db / 20.0).toDouble().clamp(0.0, 1.0);
            currentAmplitude.value = linear;
          },
          onError: (_) {
            currentAmplitude.value = 0.0;
          },
        );
  }

  Future<void> stopVisualizer() async {
    await _ampSubscription?.cancel();
    _ampSubscription = null;
    currentAmplitude.value = 0.0;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STAGGERED SLIDE-IN  (kept, minor clean-up)
// ─────────────────────────────────────────────────────────────────────────────

/// Enum for slide directions
enum SlideDirection { left, right, up, down }

/// Staggered Slide-In Widget
class StaggeredSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final SlideDirection direction;

  const StaggeredSlideIn({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 80),
    this.duration = const Duration(milliseconds: 450),
    required this.direction,
  });

  @override
  State<StaggeredSlideIn> createState() => _StaggeredSlideInState();
}

class _StaggeredSlideInState extends State<StaggeredSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _animation;

  @override
  void initState() {
    super.initState();

    // Animation controller with the provided duration
    _controller = AnimationController(vsync: this, duration: widget.duration);

    // Determine the slide direction offset
    Offset beginOffset;
    switch (widget.direction) {
      case SlideDirection.left:
        beginOffset = const Offset(-1, 0);
        break;
      case SlideDirection.right:
        beginOffset = const Offset(1, 0);
        break;
      case SlideDirection.up:
        beginOffset = const Offset(0, -1);
        break;
      case SlideDirection.down:
        beginOffset = const Offset(0, 1);
        break;
    }

    _animation = Tween<Offset>(
      begin: beginOffset,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    // Start animation after the delay
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(position: _animation, child: widget.child);
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────────────────────

String formatTime(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class _SlideToCancelWidget extends StatelessWidget {
  final double opacity;
  final bool isReachedCancel;

  const _SlideToCancelWidget({
    required this.opacity,
    required this.isReachedCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 12,
      left: 70,
      right: 80,
      child: Opacity(
        opacity: opacity,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(
              Icons.arrow_back_rounded,
              color: isReachedCancel ? Colors.red : Colors.grey.shade600,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              isReachedCancel ? "Release to cancel" : "Slide to cancel",
              style: TextStyle(
                color: isReachedCancel ? Colors.red : Colors.grey.shade600,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class VoiceMessageBubble extends StatefulWidget {
  final String? audioPath;
  final List<double>? amplitudes;
  final bool isSentByMe;

  /// Color of the duration text. When null, it is white for sent messages and
  /// black for received ones.
  final Color? durationColor;

  const VoiceMessageBubble({
    super.key,
    required this.audioPath,
    required this.amplitudes,
    required this.isSentByMe,
    this.durationColor,
  });

  @override
  State<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends State<VoiceMessageBubble> {
  /// The player of the voice message started last, shared by all bubbles so
  /// only one plays at a time.
  static AudioPlayer? _activePlayer;

  late final AudioPlayer _player;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _ready = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _init();
    _player.positionStream.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });
    _player.durationStream.listen((dur) {
      if (!mounted || dur == null) return;
      setState(() => _duration = dur);
    });
    _player.playerStateStream.listen((state) async {
      if (!mounted) return;
      // Redraws the play/pause icon when another bubble pauses this one.
      setState(() {});
      if (state.processingState == ProcessingState.completed) {
        await _player.pause();
        await _player.seek(Duration.zero);
        if (!mounted) return;
        setState(() => _position = Duration.zero);
      }
    });
  }

  Future<void> _init() async {
    final path = widget.audioPath;
    if (path == null || path.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      await _player.setFilePath(path);
      if (!mounted) return;
      setState(() {
        _ready = true;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _ready = false;
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_activePlayer == _player) _activePlayer = null;
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  List<double> get _bars {
    final source = widget.amplitudes ?? const <double>[];
    if (source.isEmpty) return List<double>.filled(32, 0.08);
    return source.map((e) => e.clamp(0.0, 1.0)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.isSentByMe ? Colors.black : Colors.white;
    final inactive = widget.isSentByMe
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.25);

    final totalMs = (_duration.inMilliseconds <= 0)
        ? 1
        : _duration.inMilliseconds;
    final progress = (_position.inMilliseconds / totalMs)
        .clamp(0.0, 1.0)
        .toDouble();

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 160, maxWidth: 230),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: !_ready
                ? null
                : () async {
                    if (_player.playing) {
                      await _player.pause();
                    } else {
                      final previous = _activePlayer;
                      _activePlayer = _player;
                      if (previous != _player) await previous?.pause();
                      // Skipped if another bubble was tapped in the meantime.
                      if (_activePlayer != _player) return;
                      await _player.play();
                    }
                    if (mounted) setState(() {});
                  },
            child: Container(
              padding: EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: widget.isSentByMe ? Colors.white : Colors.black,
                shape: BoxShape.circle,
              ),
              child: _loading
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: widget.isSentByMe ? Colors.white : Colors.black,
                      ),
                    )
                  : Icon(
                      _player.playing ? Icons.pause : Icons.play_arrow_rounded,
                      color: active,
                      size: 18,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 24,
              child: _WavePreview(
                bars: _bars,
                progress: progress,
                activeColor: active,
                inactiveColor: inactive,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _fmt(_position > Duration.zero ? _position : _duration),
            style: TextStyle(
              fontSize: 12,
              color:
                  widget.durationColor ??
                  (widget.isSentByMe ? Colors.white : Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePreview extends StatelessWidget {
  final List<double> bars;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;

  const _WavePreview({
    required this.bars,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const barWidth = 2.2;
        const barSpacing = 1.6; // same as horizontal margin (0.8 + 0.8)
        const perBar = barWidth + barSpacing;
        final targetCount = (constraints.maxWidth / perBar).floor().clamp(
          18,
          72,
        );
        final fittedBars = _fitBarsToCount(bars, targetCount);
        final playedCount = (fittedBars.length * progress).floor().clamp(
          0,
          fittedBars.length,
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(fittedBars.length, (i) {
            final h = (6 + fittedBars[i] * 18).clamp(6.0, 24.0);
            return Container(
              width: barWidth,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: barSpacing / 2),
              decoration: BoxDecoration(
                color: i < playedCount ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        );
      },
    );
  }

  List<double> _fitBarsToCount(List<double> source, int targetCount) {
    if (source.isEmpty) return List<double>.filled(targetCount, 0.08);
    if (source.length == targetCount) return source;
    if (source.length > targetCount) {
      // Compress long recordings using bucket max so spoken peaks stay visible.
      final out = <double>[];
      final bucket = source.length / targetCount;
      for (var i = 0; i < targetCount; i++) {
        final start = (i * bucket).floor().clamp(0, source.length - 1);
        final end = ((i + 1) * bucket).ceil().clamp(start + 1, source.length);
        var m = 0.0;
        for (var j = start; j < end; j++) {
          if (source[j] > m) m = source[j];
        }
        out.add(m);
      }
      return out;
    }

    // Expand short recordings by linear interpolation so bars still fill width.
    final out = <double>[];
    for (var i = 0; i < targetCount; i++) {
      final pos = i * (source.length - 1) / math.max(1, targetCount - 1);
      final left = pos.floor();
      final right = pos.ceil().clamp(0, source.length - 1);
      final t = pos - left;
      final value = source[left] * (1 - t) + source[right] * t;
      out.add(value.clamp(0.0, 1.0));
    }
    return out;
  }
}
