/// Returns the generated appLoadingAction template.
String appLoadingActionTemplate() => r'''
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';

class AppLoadingActionOverlay extends StatefulWidget {
  const AppLoadingActionOverlay({
    super.key,
    required this.isLoading,
    required this.child,
  });

  final bool isLoading;
  final Widget child;

  @override
  State<AppLoadingActionOverlay> createState() =>
      _AppLoadingActionOverlayState();
}

class _AppLoadingActionOverlayState extends State<AppLoadingActionOverlay> {
  Timer? _initialTimer;
  Timer? _cycleTimer;
  String? _currentMessage;
  int _messageIndex = 0;

  List<String> get _waitingMessages {
    final texts = AppTexts.of(context);
    return [
      texts.processing,
      texts.stillProcessing,
      texts.almostDone,
      texts.thanksForWaiting,
    ];
  }

  @override
  void initState() {
    super.initState();
    // Mounted already loading: didUpdateWidget only sees a false-to-true change.
    if (widget.isLoading) _startTimers();
  }

  @override
  void didUpdateWidget(AppLoadingActionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isLoading && !oldWidget.isLoading) {
      _startTimers();
    } else if (!widget.isLoading && oldWidget.isLoading) {
      _clearTimers();
    }
  }

  @override
  void dispose() {
    _clearTimers();
    super.dispose();
  }

  void _startTimers() {
    _messageIndex = 0;
    _currentMessage = null;

    _initialTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _currentMessage = _waitingMessages[_messageIndex]);

      _cycleTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        _messageIndex = (_messageIndex + 1) % _waitingMessages.length;
        setState(() => _currentMessage = _waitingMessages[_messageIndex]);
      });
    });
  }

  void _clearTimers() {
    _initialTimer?.cancel();
    _cycleTimer?.cancel();
    _initialTimer = null;
    _cycleTimer = null;
    _currentMessage = null;
    _messageIndex = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.isLoading) ...[
          ModalBarrier(
            dismissible: false,
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.54),
          ),
          Center(
            child: Card(
              margin: AppDesign.padding24,
              child: Padding(
                padding: AppDesign.padding24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppDesign.space16,
                  children: [
                    const CircularProgressIndicator(),
                    if (_currentMessage != null)
                      AnimatedSwitcher(
                        duration: AppDesign.duration300,
                        child: Text(
                          _currentMessage!,
                          key: ValueKey(_currentMessage),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
''';
