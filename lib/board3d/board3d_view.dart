import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme/wood_theme.dart';
import 'board_protocol.dart';

/// ¿Esta plataforma puede mostrar el tablero 3D (WebView)?
bool get board3dSupported =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Envía mensajes al tablero 3D y espera el fin de sus animaciones.
class Board3DController {
  WebViewController? _web;
  bool ready = false;
  int _nextId = 1;
  final Map<int, Completer<void>> _pending = {};

  void send(Map<String, dynamic> msg) {
    if (!ready || _web == null) return;
    _web!.runJavaScript(jsCallFor(msg)).catchError((_) {});
  }

  /// Envía una animación (roll / move) y espera `animDone`.
  /// Nunca bloquea la partida: a los 6 s sigue igualmente.
  Future<void> animate(Map<String, dynamic> Function(int id) build) {
    if (!ready || _web == null) return Future.value();
    final id = _nextId++;
    final c = Completer<void>();
    _pending[id] = c;
    send(build(id));
    return c.future.timeout(const Duration(seconds: 6), onTimeout: () {
      _pending.remove(id);
    });
  }

  void _complete(int id) => _pending.remove(id)?.complete();

  /// Completa las esperas de animación cuando se reinicia una partida.
  void cancelPendingAnimations() {
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete();
    }
    _pending.clear();
  }

  void _reset() {
    ready = false;
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete();
    }
    _pending.clear();
  }
}

class Board3DView extends StatefulWidget {
  const Board3DView({
    super.key,
    required this.controller,
    required this.onEvent,
    required this.onUnavailable,
  });

  final Board3DController controller;
  final void Function(BoardEvent event) onEvent;
  final void Function(String reason) onUnavailable;

  @override
  State<Board3DView> createState() => _Board3DViewState();
}

class _Board3DViewState extends State<Board3DView> {
  late final WebViewController _web;
  Timer? _readyTimeout;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    widget.controller._reset();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Wood.bg)
      ..addJavaScriptChannel('PoleanaBridge', onMessageReceived: (m) {
        _handle(decodeBoardEvent(m.message));
      })
      ..setNavigationDelegate(NavigationDelegate(
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) _fail('carga: ${e.description}');
        },
      ))
      ..loadFlutterAsset('assets/board3d/index.html');
    widget.controller._web = _web;
    _readyTimeout = Timer(const Duration(seconds: 12), () {
      if (!widget.controller.ready) _fail('tiempo de carga agotado');
    });
  }

  void _handle(BoardEvent e) {
    switch (e) {
      case BoardReady():
        _readyTimeout?.cancel();
        widget.controller.ready = true;
      case BoardAnimDone(:final id):
        widget.controller._complete(id);
        return;
      case BoardError(:final reason):
        _fail(reason);
        return;
      default:
        break;
    }
    widget.onEvent(e);
  }

  void _fail(String reason) {
    if (_failed) return;
    _failed = true;
    _readyTimeout?.cancel();
    widget.controller._reset();
    widget.onUnavailable(reason);
  }

  @override
  void dispose() {
    _readyTimeout?.cancel();
    widget.controller._reset();
    widget.controller._web = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      key: const ValueKey('board-3d-webview'),
      controller: _web,
      gestureRecognizers: {
        Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
  }
}
