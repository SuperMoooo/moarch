import '../../utils/dart_source.dart';

/// Templates for the optional services the checklist's *Security* and
/// *Product features* lists add under `lib/core/` — one file each, listed in
/// `utils/service_options.dart`.
class ProductTemplates {
  ProductTemplates._();

  // ── On-device AI ──────────────────────────────────────────────────────────

  /// `core/services/edge_ai.dart`: the one `FlutterEdgeAi.initialize` call.
  ///
  /// flutter_edge_ai is initialized once per process, with every engine the
  /// app uses, so the services that use it share this rather than each
  /// calling it with only their own.
  static String edgeAiRuntime({
    bool withSpeech = false,
    bool withSearch = false,
  }) =>
      '''
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
${withSpeech ? "import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';\n" : ''}
Future<void>? _ready;

/// Registers every on-device engine this app uses, once.
Future<void> ensureEdgeAi() => _ready ??= FlutterEdgeAi.initialize(
  inferenceEngines: const [LiteRtLmEngine()],${withSearch ? '\n  embeddingBackends: const [LiteRtEmbeddingBackend()],' : ''}${withSpeech ? '\n  sttBackends: const [LiteRtSttBackend()],\n  ttsBackends: const [LiteRtTtsBackend()],' : ''}
);
''';

  /// `core/services/voice_service.dart`: on-device speech to text and text
  /// to speech (Whisper and Matcha, through flutter_edge_ai_speech).
  static String voiceService() => r'''
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:record/record.dart';

import 'edge_ai.dart';

/// Speech to text and text to speech, both on the device.
class VoiceService {
  /// The recognizer: Whisper tiny, which hears up to 30 s at a time.
  static final LiteRtSttVariant recognizer = LiteRtSpeechModels.whisperTiny.f32;

  /// The voice [speak] uses.
  static final voice = LiteRtSpeechModels.matchaTts.bundle;

  final AudioRecorder _recorder = AudioRecorder();
  final BytesBuilder _heard = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _micSubscription;

  /// Downloads both models, reporting the recognizer's 0–100 to [onProgress].
  Future<void> install({void Function(int percent)? onProgress}) async {
    await ensureEdgeAi();
    await FlutterEdgeAi.installStt()
        .fromCatalog(recognizer)
        .withProgress((percent) => onProgress?.call(percent))
        .install();
    await FlutterEdgeAi.installTts().fromCatalog(voice).install();
  }

  /// Starts recording.
  Future<bool> startListening() async {
    if (!await _recorder.hasPermission()) return false;
    // What the recognizer takes: 16 kHz mono 16-bit PCM.
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    _heard.clear();
    _micSubscription = stream.listen(_heard.add);
    return true;
  }

  /// Stops recording and returns what was said.
  Future<String> stopListening() async {
    await _recorder.stop();
    await _micSubscription?.cancel();
    _micSubscription = null;
    return transcribe(_heard.takeBytes());
  }

  /// [pcm] as text: 16 kHz mono 16-bit little-endian PCM, not a WAV file.
  Future<String> transcribe(Uint8List pcm) async {
    await ensureEdgeAi();
    final recognizer = await FlutterEdgeAi.getActiveStt();
    return recognizer.transcribe(pcm);
  }

  /// [text] as 16-bit PCM.
  Future<Uint8List> speak(String text) async {
    await ensureEdgeAi();
    final synthesizer = await FlutterEdgeAi.getActiveTts();
    return synthesizer.synthesize(text);
  }

  /// Releases the microphone.
  Future<void> dispose() => _recorder.dispose();
}
''';

  /// `core/services/knowledge_index.dart`: on-device semantic search over
  /// the app's own text, for grounding the model's answers (RAG).
  static String knowledgeIndex() => r'''
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_edge_ai_rag/flutter_edge_ai_rag.dart';
import 'package:flutter_edge_ai_sqlite/flutter_edge_ai_sqlite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'edge_ai.dart';

/// Search by meaning over the app's own text, on the device: [add] what the
/// model should know, then [search] for the passages that answer a question and
/// put them in the prompt.
class KnowledgeIndex {
  /// The embedding model: EmbeddingGemma 2, text only (270M).
  static final LiteRtEmbedderVariant embedder =
      LiteRtEmbedders.embeddinggemma2Text270m.generic;

  final FlutterEdgeAiRag _ragEngine = FlutterEdgeAiRag(
    providers: [const SqliteVectorStoreProvider()],
  );
  RagIndex? _index;

  /// Downloads the embedding model once, reporting 0–100 to [onProgress].
  Future<void> install({void Function(int percent)? onProgress}) async {
    await ensureEdgeAi();
    await FlutterEdgeAi.installEmbedder()
        .fromCatalog(embedder)
        .withProgress((percent) => onProgress?.call(percent))
        .install();
  }

  Future<RagIndex> _open() async {
    if (_index case final index?) return index;
    await ensureEdgeAi();
    final documentsDirectory = await getApplicationDocumentsDirectory();
    return _index = await _ragEngine.open(
      spec: VectorStoreSpec(
        providerId: 'sqlite',
        location: p.join(documentsDirectory.path, 'knowledge.db'),
      ),
      embedder: FlutterEdgeAiActiveEmbedder.forActiveModel(
        namespace: 'knowledge',
      ),
    );
  }

  /// Stores [text] under [id]; the same id replaces it.
  Future<void> add(String id, String text) async {
    final index = await _open();
    await index.add(id: id, document: EmbeddingInput.text(text));
    await index.flush();
  }

  /// The [topK] stored passages closest in meaning to [query].
  Future<List<String>> search(String query, {int topK = 4}) async {
    final index = await _open();
    final hits = await index.search(
      query: EmbeddingInput.text(query),
      topK: topK,
    );
    return [for (final hit in hits) hit.content];
  }

  /// Closes the index file.
  Future<void> dispose() async {
    await _index?.dispose();
    _index = null;
  }
}
''';

  // ── Device ────────────────────────────────────────────────────────────────

  /// `core/services/share_service.dart`: the system share sheet.
  static String shareService() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// The system share sheet.
class ShareService {
  /// Shares [text] and [link].
  Future<bool> share({
    String? text,
    Uri? link,
    String? subject,
    BuildContext? origin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        text: [?text, ?link?.toString()].join('\n'),
        subject: subject,
        sharePositionOrigin: _originOf(origin),
      ),
    );
    return result.status == ShareResultStatus.success;
  }

  /// Shares the files at [paths], with an optional [text].
  Future<bool> shareFiles(
    List<String> paths, {
    String? text,
    BuildContext? origin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [for (final path in paths) XFile(path)],
        text: text,
        sharePositionOrigin: _originOf(origin),
      ),
    );
    return result.status == ShareResultStatus.success;
  }

  Rect? _originOf(BuildContext? context) {
    final renderBox = context?.findRenderObject() as RenderBox?;
    return renderBox == null
        ? null
        : renderBox.localToGlobal(Offset.zero) & renderBox.size;
  }
}
''';

  /// `core/services/review_service.dart`: the store's in-app rating prompt.
  ///
  /// [withPreferences] counts successes and decides when to ask; without
  /// somewhere to keep the count, the caller decides.
  static String reviewService({bool withPreferences = false}) =>
      withPreferences ? _timedReviewService : _reviewService;

  static const String _timedReviewService = r'''
import 'package:in_app_review/in_app_review.dart';

import 'preferences_service.dart';

/// The store's own rating prompt, asked for once the app has proved useful.
class ReviewService {
  ReviewService(this._preferences, {this._now = DateTime.now});

  /// Successes before the first prompt, and again before each later one.
  static const successesBeforeAsking = 5;

  /// How long after the first success the app waits.
  static const minimumUse = Duration(days: 7);

  /// The least time between two prompts. iOS shows three a year at most.
  static const cooldown = Duration(days: 120);

  static const _successesKey = 'review_successes';
  static const _firstSuccessKey = 'review_first_success';
  static const _lastPromptKey = 'review_last_prompt';

  final PreferencesService _preferences;
  final DateTime Function() _now;
  final InAppReview _review = InAppReview.instance;

  /// Counts a moment that went well (an order placed, a workout finished) and
  /// asks for a rating when it is time.
  Future<void> recordSuccess() async {
    final now = _now();
    final firstSuccess = _dateAt(_firstSuccessKey) ?? now;
    final successes =
        (int.tryParse(_preferences.getString(_successesKey) ?? '') ?? 0) + 1;
    await _preferences.setString(
      _firstSuccessKey,
      firstSuccess.toIso8601String(),
    );
    await _preferences.setString(_successesKey, '$successes');

    final lastPrompt = _dateAt(_lastPromptKey);
    final isDue =
        successes >= successesBeforeAsking &&
        now.difference(firstSuccess) >= minimumUse &&
        (lastPrompt == null || now.difference(lastPrompt) >= cooldown);
    if (!isDue) return;

    await _preferences.setString(_lastPromptKey, now.toIso8601String());
    await _preferences.setString(_successesKey, '0');
    await requestReview();
  }

  /// Asks for a rating now, when the store can show the prompt. The store may
  /// show nothing, so a "Rate us" button calls [openStoreListing] instead.
  Future<void> requestReview() async {
    if (await _review.isAvailable()) await _review.requestReview();
  }

  /// Opens the app's store page, for a "Rate us" button.
  Future<void> openStoreListing({String? appStoreId}) =>
      _review.openStoreListing(appStoreId: appStoreId);

  DateTime? _dateAt(String key) =>
      DateTime.tryParse(_preferences.getString(key) ?? '');
}
''';

  static const String _reviewService = r'''
import 'package:in_app_review/in_app_review.dart';

/// The store's own rating prompt, without leaving the app.
class ReviewService {
  final InAppReview _review = InAppReview.instance;

  /// Asks for a rating when the store can show the prompt.
  Future<void> requestReview() async {
    if (await _review.isAvailable()) await _review.requestReview();
  }

  /// Opens the app's store page, for a "Rate us" button.
  Future<void> openStoreListing({String? appStoreId}) =>
      _review.openStoreListing(appStoreId: appStoreId);
}
''';

  /// `core/services/location_service.dart`: the device's position.
  static String locationService() => r'''
import 'package:geolocator/geolocator.dart';

/// The device's position, asking for permission when it is needed.
class LocationService {
  /// Where the device is now, or null without permission or with location
  /// services off.
  Future<Position?> current() async {
    if (!await _ensurePermission()) return null;
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// The position every time it moves [distanceFilter] metres.
  Stream<Position> watch({int distanceFilter = 10}) =>
      Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilter,
        ),
      );

  /// Metres between two points.
  double distanceBetween(Position from, Position to) =>
      Geolocator.distanceBetween(
        from.latitude,
        from.longitude,
        to.latitude,
        to.longitude,
      );

  /// The app's settings page, for a permission refused for good.
  Future<bool> openSettings() => Geolocator.openAppSettings();

  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }
}
''';

  /// `core/services/scanner_service.dart`: a full-screen barcode and QR
  /// scanner that returns the first code it reads.
  static String scannerService() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../constants/app_texts.dart';

/// Barcodes and QR codes through the camera.
class ScannerService {
  /// Opens the scanner; [title] is its app bar.
  Future<String?> scan(BuildContext context, {String? title}) => Navigator.of(
    context,
  ).push(MaterialPageRoute<String>(builder: (_) => _ScannerPage(title: title)));
}

class _ScannerPage extends StatefulWidget {
  const _ScannerPage({required this.title});

  final String? title;

  @override
  State<_ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<_ScannerPage> {
  // The camera reports the same code many times a second.
  bool _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title ?? AppTexts.of(context).scan)),
    body: MobileScanner(
      onDetect: (capture) {
        final value = capture.barcodes.firstOrNull?.rawValue;
        if (value == null || _done) return;
        _done = true;
        Navigator.of(context).pop(value);
      },
    ),
  );
}
''';

  /// `core/services/health_service.dart`: Apple Health and Health Connect.
  static String healthService() => r'''
import 'dart:io';

import 'package:health/health.dart';

/// Apple Health on iOS, Health Connect on Android.
class HealthService {
  /// What [requestAccess] asks to read.
  static const types = [HealthDataType.STEPS];

  final Health _health = Health();
  Future<void>? _configured;

  Future<void> _configure() => _configured ??= _health.configure();

  /// Whether health data can be read here.
  Future<bool> isAvailable() async {
    await _configure();
    if (!Platform.isAndroid) return true;
    final status = await _health.getHealthConnectSdkStatus();
    return status == HealthConnectSdkStatus.sdkAvailable;
  }

  /// Asks to read [types].
  Future<bool> requestAccess() async {
    await _configure();
    return _health.requestAuthorization(types);
  }

  /// Steps since midnight, from every app that records them.
  Future<int?> stepsToday() async {
    await _configure();
    final now = DateTime.now();
    return _health.getTotalStepsInInterval(
      DateTime(now.year, now.month, now.day),
      now,
    );
  }
}
''';

  // ── Commerce ──────────────────────────────────────────────────────────────

  /// `core/services/purchase_service.dart`: App Store and Google Play
  /// purchases through in_app_purchase. [withDio] verifies each one on the
  /// backend; without it the check is a TODO that delivers nothing.
  static String purchaseService({bool withDio = false}) {
    final imports = withDio ? "import 'package:dio/dio.dart';\n" : '';
    final localImports = withDio
        ? "\nimport '../constants/api_constants.dart';"
        : '';
    final constructor = withDio
        ? '''
  PurchaseService(this._dio, {InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  final Dio _dio;
  final InAppPurchase _store;
'''
        : '''
  final InAppPurchase _store = InAppPurchase.instance;
''';
    final verify = withDio
        ? r'''
  /// Whether the store vouches for [purchase]; null when the backend gave no
  /// answer.
  Future<bool?> _verify(PurchaseDetails purchase) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.purchasesVerify,
        data: {
          'productId': purchase.productID,
          'source': purchase.verificationData.source,
          'receipt': purchase.verificationData.serverVerificationData,
        },
      );
      return switch (response.data?['valid']) {
        final bool isValid => isValid,
        _ => null,
      };
    } on DioException catch (e) {
      _log.e('Verifying ${purchase.productID} failed', error: e);
      return null;
    }
  }'''
        : r'''
  // TODO: send `purchase.verificationData.serverVerificationData` to your
  // backend, which asks the store whether it is genuine. Until then nothing
  // is delivered: a receipt checked on the device can be forged.
  Future<bool?> _verify(PurchaseDetails purchase) async {
    _log.w('No receipt check yet — ${purchase.productID} not delivered');
    return null;
  }''';
    return '''
import 'dart:async';

${imports}import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
$localImports
import '../utils/app_logger.dart';

final _log = appLogger.scoped('Purchases');

/// App Store and Google Play purchases.
class PurchaseService {
$constructor
  /// The products that can be bought again once used, such as coins.
  // TODO: your consumable product ids.
  static const Set<String> consumableIds = {};

  final _delivered = StreamController<PurchaseDetails>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// Purchases that passed verification: grant them here, once per
  /// `purchaseID`, since one that could not be finished arrives again.
  Stream<PurchaseDetails> get delivered => _delivered.stream;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  InAppPurchaseAndroidPlatformAddition get _googlePlay =>
      _store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();

  /// Starts listening to the store, and takes up the purchases an earlier run
  /// left unfinished.
  void start() {
    if (_subscription != null) return;
    _subscription = _store.purchaseStream.listen(_onPurchases);
    // The App Store sends them again by itself.
    if (_isAndroid) unawaited(_resumeUnfinished());
  }

  Future<void> _resumeUnfinished() async {
    try {
      final past = await _googlePlay.queryPastPurchases();
      await _onPurchases([
        for (final purchase in past.pastPurchases)
          if (purchase.pendingCompletePurchase) purchase,
      ]);
    } on Exception catch (e) {
      _log.w('Unfinished purchases not read', error: e);
    }
  }

  /// The store's listing of [ids] (the ids in App Store Connect and Play
  /// Console).
  Future<List<ProductDetails>> products(Set<String> ids) async {
    if (!await _store.isAvailable()) return const [];
    final response = await _store.queryProductDetails(ids);
    return response.productDetails;
  }

  /// Opens the store's purchase sheet.
  Future<bool> buy(ProductDetails product) {
    final param = PurchaseParam(productDetails: product);
    if (!consumableIds.contains(product.id)) {
      return _store.buyNonConsumable(purchaseParam: param);
    }
    // Google Play would use it up before the backend has checked it.
    return _store.buyConsumable(purchaseParam: param, autoConsume: !_isAndroid);
  }

  /// Replays past non-consumable purchases and subscriptions on [delivered].
  Future<void> restore() => _store.restorePurchases();

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final isValid = await _verify(purchase);
          // Left unfinished: the next start tries again, and Google refunds it
          // after three days.
          if (isValid == null) continue;
          if (isValid) _delivered.add(purchase);
          await _finish(purchase);
        case PurchaseStatus.error:
          _log.w('Purchase failed: \${purchase.error?.message}');
          await _finish(purchase);
        case PurchaseStatus.canceled:
          await _finish(purchase);
        case PurchaseStatus.pending:
          break;
      }
    }
  }

  Future<void> _finish(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    if (_isAndroid && consumableIds.contains(purchase.productID)) {
      await _googlePlay.consumePurchase(purchase);
    } else {
      await _store.completePurchase(purchase);
    }
  }

$verify

  /// Stops listening.
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _delivered.close();
  }
}
''';
  }

  // ── Social ────────────────────────────────────────────────────────────────

  /// `core/services/realtime_service.dart`: one WebSocket to the backend,
  /// reconnecting with backoff.
  static String realtimeService() => r'''
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../config/env/app_env.dart';
import '../constants/api_constants.dart';
import '../utils/app_logger.dart';

final _log = appLogger.scoped('Realtime');

/// One WebSocket to the backend, for chat, presence or live updates.
class RealtimeService {
  RealtimeService({Uri? url}) : _url = url ?? _defaultUrl();

  static Uri _defaultUrl() {
    final base = Uri.parse(AppEnv.baseUrl);
    return base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: ApiConstants.realtime,
    );
  }

  final Uri _url;
  final _messages = StreamController<String>.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  int _attempt = 0;
  bool _closed = true;

  /// Every message the backend sends, as text.
  Stream<String> get messages => _messages.stream;

  /// Opens the socket.
  Future<void> connect() async {
    _closed = false;
    // TODO: pass the session token as a query parameter or a first message: browsers cannot set socket headers.
    final channel = WebSocketChannel.connect(_url);
    _channel = channel;
    try {
      await channel.ready;
      _attempt = 0;
    } on Object catch (e) {
      _log.w('Could not connect: $e');
      _reconnect();
      return;
    }
    _subscription = channel.stream.listen(
      (data) =>
          _messages.add(data is String ? data : utf8.decode(data as List<int>)),
      onDone: _reconnect,
      onError: (Object _) => _reconnect(),
    );
  }

  /// Sends [message]; dropped while disconnected.
  void send(String message) => _channel?.sink.add(message);

  void _reconnect() {
    if (_closed) return;
    _subscription?.cancel();
    final delay = Duration(seconds: min(30, 1 << min(_attempt++, 5)));
    _retry = Timer(delay, connect);
  }

  /// Closes the socket and stops retrying.
  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close();
  }

  /// Closes the socket and the [messages] stream.
  Future<void> dispose() async {
    await close();
    await _messages.close();
  }
}
''';

  /// `core/services/moderation_service.dart`: report and block, which both
  /// stores require of any app where users see each other's content.
  /// Firestore when [withFirestore], the REST API otherwise.
  static String moderationService({bool withFirestore = false}) =>
      withFirestore ? _moderationFirestore : _moderationDio;

  static const _moderationHeader = r'''
/// Why something was reported.
enum ReportReason { spam, harassment, hate, nudity, violence, other }
''';

  static const String _moderationDio =
      '''
import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../network/safe_api_call.dart';

$_moderationHeader
$_moderationDioBody''';

  static const String _moderationDioBody = r'''
/// Report and block, over the REST API.
class ModerationService {
  ModerationService(this._dio);

  final Dio _dio;

  /// Reports another user.
  Future<void> reportUser(
    String userId, {
    required ReportReason reason,
    String? details,
  }) => _report('user', userId, reason, details);

  /// Reports a post, comment, message or anything else users publish.
  Future<void> reportContent(
    String contentId, {
    required ReportReason reason,
    String? details,
  }) => _report('content', contentId, reason, details);

  Future<void> _report(
    String type,
    String targetId,
    ReportReason reason,
    String? details,
  ) => safeApiCall(
    apiCall: () => _dio.post<void>(
      ApiConstants.moderationReports,
      data: {
        'type': type,
        'targetId': targetId,
        'reason': reason.name,
        'details': ?details,
      },
    ),
  );

  /// Blocks [userId] for the signed-in user.
  Future<void> block(String userId) => safeApiCall(
    apiCall: () => _dio.post<void>(
      ApiConstants.moderationBlocks,
      data: {'userId': userId},
    ),
  );

  /// Lifts a block.
  Future<void> unblock(String userId) => safeApiCall(
    apiCall: () =>
        _dio.delete<void>('${ApiConstants.moderationBlocks}/$userId'),
  );

  /// The users the signed-in user blocked, for hiding their content.
  Future<Set<String>> blockedUserIds() => safeApiCall(
    apiCall: () async {
      final response = await _dio.get<List<dynamic>>(
        ApiConstants.moderationBlocks,
      );
      return {...?response.data?.cast<String>()};
    },
  );
}
''';

  static const String _moderationFirestore =
      '''
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../network/safe_firebase_call.dart';

$_moderationHeader
$_moderationFirestoreBody''';

  static const String _moderationFirestoreBody = r'''
/// Report and block, in Firestore: reports go to `reports`, and the users a
/// user blocked to `users/{uid}/blocked/{blockedUid}`.
class ModerationService {
  ModerationService(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _signedInUserId {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw StateError('Reporting needs a signed-in user');
    return userId;
  }

  CollectionReference<Map<String, dynamic>> get _blocked =>
      _firestore.collection('users').doc(_signedInUserId).collection('blocked');

  /// Reports another user.
  Future<void> reportUser(
    String userId, {
    required ReportReason reason,
    String? details,
  }) => _report('user', userId, reason, details);

  /// Reports a post, comment, message or anything else users publish.
  Future<void> reportContent(
    String contentId, {
    required ReportReason reason,
    String? details,
  }) => _report('content', contentId, reason, details);

  Future<void> _report(
    String type,
    String targetId,
    ReportReason reason,
    String? details,
  ) => safeFirebaseCall(
    call: () => _firestore.collection('reports').add({
      'type': type,
      'targetId': targetId,
      'reason': reason.name,
      'details': ?details,
      'reporterId': _signedInUserId,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  /// Blocks [userId] for the signed-in user.
  Future<void> block(String userId) => safeFirebaseCall(
    call: () =>
        _blocked.doc(userId).set({'createdAt': FieldValue.serverTimestamp()}),
  );

  /// Lifts a block.
  Future<void> unblock(String userId) =>
      safeFirebaseCall(call: () => _blocked.doc(userId).delete());

  /// The users the signed-in user blocked, as they change.
  Stream<Set<String>> watchBlockedUserIds() => _blocked.snapshots().map(
    (snapshot) => {for (final doc in snapshot.docs) doc.id},
  );
}
''';

  // ── Security ──────────────────────────────────────────────────────────────

  /// `core/security/device_integrity_service.dart`: root and jailbreak
  /// checks on the device, and Play Integrity / App Attest verified by the
  /// backend.
  static String deviceIntegrityService() => r'''
import 'dart:io';

import 'package:app_attest/app_attest.dart';
import 'package:dio/dio.dart';
import 'package:safe_device/safe_device.dart';

import '../constants/api_constants.dart';

/// Whether the app is running on a device and a build it can trust.
class DeviceIntegrityService {
  DeviceIntegrityService(this._dio);

  final Dio _dio;

  /// The Google Cloud project number linked to the app in Play Console (Release
  /// → App integrity).
  // TODO: your project number.
  static const int googleCloudProjectNumber = 0;

  /// Rooted or jailbroken, or not a real device.
  Future<bool> isCompromised() async =>
      await SafeDevice.isJailBroken || !await SafeDevice.isRealDevice;

  /// Gets a one-time challenge from the backend, has the platform sign it, and
  /// returns whether the backend accepted the token.
  Future<bool> attest() async {
    if (!await AppAttest.isSupported()) return false;
    final challenge = await _dio.get<Map<String, dynamic>>(
      ApiConstants.integrityChallenge,
    );
    final nonce = challenge.data?['challenge'] as String?;
    if (nonce == null) return false;
    final proof = Platform.isIOS
        ? await _appAttestProof(nonce)
        : await _playIntegrityProof(nonce);
    final verdict = await _dio.post<Map<String, dynamic>>(
      ApiConstants.integrityVerify,
      data: {...proof, 'platform': Platform.operatingSystem},
    );
    return verdict.data?['valid'] == true;
  }

  Future<Map<String, String>> _appAttestProof(String challenge) async {
    final attestation = await AppAttest.attestKey(
      keyId: await AppAttest.generateKey(),
      challenge: challenge,
    );
    return {
      'token': attestation.attestationObject,
      'key_id': attestation.keyId,
    };
  }

  Future<Map<String, String>> _playIntegrityProof(String nonce) async => {
    'token': await AppAttest.requestClassicPlayIntegrityToken(
      nonce: nonce,
      cloudProjectNumber: googleCloudProjectNumber,
    ),
  };
}
''';

  /// `core/security/screen_security_service.dart`: no screenshots or screen
  /// recording, and a blurred app-switcher snapshot.
  static String screenSecurityService() => r'''
import 'package:no_screenshot/no_screenshot.dart';

/// Keeps what is on screen off screenshots, screen recordings and the
/// app-switcher snapshot.
class ScreenSecurityService {
  final NoScreenshot _plugin = NoScreenshot.instance;

  /// Blocks captures and blurs the app in the app switcher.
  Future<void> protect() async {
    await _plugin.screenshotOff();
    await _plugin.screenshotWithBlur();
  }

  /// Allows captures again.
  Future<void> release() async {
    await _plugin.screenshotOn();
    await _plugin.overlayOff();
  }
}
''';

  /// `core/security/session_lock_service.dart`: asks for the lock again
  /// after the app was away longer than a timeout. [withBiometric] unlocks
  /// with Face ID / fingerprint.
  static String sessionLockService({bool withBiometric = false}) {
    final biometricImport = withBiometric
        ? "import 'biometric_service.dart';\n"
        : '';
    final constructor = withBiometric
        ? '''
  SessionLockService(
    this._lifecycle,
    this._biometric, {
    this.timeout = const Duration(minutes: 5),
  }) {'''
        : '''
  SessionLockService(
    this._lifecycle, {
    this.timeout = const Duration(minutes: 5),
  }) {''';
    final biometricField = withBiometric
        ? '  final BiometricService _biometric;\n'
        : '';
    final unlock = withBiometric
        ? '''


  /// Face ID / fingerprint, or the device PIN.
  Future<bool> unlock() => _biometric.authenticate();'''
        : '''


  // TODO: unlock with the app's PIN or by signing in again.''';
    return DartSource.format('''
import 'dart:async';

import '../services/app_lifecycle_service.dart';
$biometricImport
/// Locks the session again once the app was in the background longer than
/// [timeout] — the banking-app rule that a phone left unlocked on a table does
/// not stay signed in.
class SessionLockService {
$constructor
    _subscription = _lifecycle.resumed.listen((away) {
      if (away >= timeout) _locks.add(null);
    });
  }

  final AppLifecycleService _lifecycle;
$biometricField
  /// How long the app may sit in the background before it locks.
  final Duration timeout;

  final _locks = StreamController<void>.broadcast();
  late final StreamSubscription<Duration> _subscription;

  /// Fires each time the app comes back after more than [timeout].
  Stream<void> get lockRequired => _locks.stream;$unlock

  /// Stops listening.
  Future<void> dispose() async {
    await _subscription.cancel();
    await _locks.close();
  }
}
''');
  }

  /// `core/network/certificate_pins.dart`: the SHA-256 fingerprints of the
  /// server certificates the Dio client accepts.
  static String certificatePins() => r'''
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// The server certificates the Dio client trusts, by the SHA-256 fingerprint of
/// their DER bytes.
abstract final class CertificatePins {
  // TODO: your fingerprints, lowercase hex without colons.
  static const Set<String> fingerprints = {};

  /// Whether [certificate] is one of the pinned ones.
  static bool allows(X509Certificate? certificate) {
    if (kDebugMode || fingerprints.isEmpty) return true;
    if (certificate == null) return false;
    return fingerprints.contains(fingerprintOf(certificate.der));
  }

  /// The fingerprint [allows] compares.
  static String fingerprintOf(List<int> derBytes) =>
      '${sha256.convert(derBytes)}';
}
''';
}
