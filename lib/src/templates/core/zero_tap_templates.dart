/// Zero-tap sign-in for the REST auth feature: a restore key made after
/// sign-in, which signs the user back in on a new Android phone.
///
/// The Kotlin side is moarch's own rather than a plugin's: when these were
/// written no first-party plugin covered Android's Restore Credentials
/// (https://github.com/flutter/flutter/issues/199482).
abstract final class ZeroTapTemplates {
  /// Where [restoreKeyChannel] goes. A package of its own rather than the
  /// app's, so the path is the same in every project and survives
  /// `moarch package-name`.
  static const String channelPath =
      'android/app/src/main/kotlin/restorekey/RestoreKeyChannel.kt';

  /// `core/security/restore_key_store.dart`: the restore key on this device.
  static String restoreKeyStore() => r'''
import 'dart:io';

import 'package:flutter/services.dart';

/// This phone's restore key, which Android carries over to the user's next one.
class RestoreKeyStore {
  static const _channel = MethodChannel('restore_key');

  /// Whether the device has restore keys: Android 9 and up.
  Future<bool> isSupported() => _ask('isSupported');

  /// Whether no key was saved from this phone yet.
  Future<bool> needsKey() => _ask('needsKey');

  /// Whether this install has not looked for a key from the user's last phone.
  Future<bool> needsRestore() => _ask('needsRestore');

  /// Makes a key from the backend's options; returns what the backend verifies.
  Future<String> create(String optionsJson) async =>
      (await _channel.invokeMethod<String>('create', optionsJson))!;

  /// Answers the backend's challenge, or null when there is no key.
  Future<String?> read(String optionsJson) =>
      _channel.invokeMethod<String>('read', optionsJson);

  /// Records that the backend has the key [create] made.
  Future<void> markSaved() => _channel.invokeMethod<void>('markSaved');

  /// Records that [read] has had its answer, so it is not asked again.
  Future<void> markRestoreChecked() =>
      _channel.invokeMethod<void>('markRestoreChecked');

  /// Deletes the key.
  Future<void> clear() async {
    if (Platform.isAndroid) await _channel.invokeMethod<void>('clear');
  }

  Future<bool> _ask(String question) async =>
      Platform.isAndroid &&
      (await _channel.invokeMethod<bool>(question) ?? false);
}
''';

  /// `features/auth/data/datasources/restore_key_remote_datasource.dart`: the
  /// four calls the backend serves for restore keys.
  static String remoteDatasource() => r'''
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/safe_api_call.dart';
import '../models/auth_tokens_model.dart';

/// The backend's side of a restore key. The JSON is WebAuthn's (docs/AUTH.md).
class RestoreKeyRemoteDataSource {
  const RestoreKeyRemoteDataSource(this._dio);

  final Dio _dio;

  /// What to make the signed-in user's key from.
  Future<String> creationOptions() {
    return _options(ApiConstants.authRestoreKeyOptions);
  }

  /// Hands over the new key's public half.
  Future<void> register(String credentialJson) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authRestoreKey,
          data: jsonDecode(credentialJson),
        );
      },
    );
  }

  /// The challenge a key from the user's last phone has to sign.
  Future<String> requestOptions() => _options(ApiConstants.authRestoreOptions);

  /// Trades the signed challenge for a session.
  Future<AuthTokensModel> signIn(String credentialJson) {
    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authRestore,
          data: jsonDecode(credentialJson),
        );
        return AuthTokensModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }

  Future<String> _options(String path) {
    return safeApiCall<String>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(path);
        return jsonEncode(response.data);
      },
    );
  }
}
''';

  /// `features/auth/data/repositories/session_restorer.dart`: when the key is
  /// made, used and deleted. Best effort throughout, since sign-in has to
  /// work without it.
  static String sessionRestorer() => r'''
import 'dart:async';

import 'package:flutter/services.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/restore_key_store.dart';
import '../../../../core/utils/app_logger.dart';
import '../datasources/restore_key_remote_datasource.dart';
import '../models/auth_tokens_model.dart';

/// Keeps a restore key in step with the session, and signs in with it on the
/// user's next Android phone. A failure is logged and never stops a sign-in.
class SessionRestorer {
  SessionRestorer(this._remote, this._keys);

  static const _restoreTimeout = Duration(seconds: 10);
  static const _clearTimeout = Duration(seconds: 5);

  final RestoreKeyRemoteDataSource _remote;
  final RestoreKeyStore _keys;

  int _signOuts = 0;

  /// Makes a key for the session that just started.
  Future<void> createKey() => _saveKeyIf(_keys.isSupported);

  /// Makes a key for a session that has none on this phone.
  Future<void> ensureKey() => _saveKeyIf(_keys.needsKey);

  /// Deletes the key, so a signed-out user stays signed out on their next phone.
  Future<void> clearKey() {
    _signOuts++;
    return _bestEffort(
      'Restore key not deleted',
      () => _keys.clear().timeout(_clearTimeout),
    );
  }

  /// A session from the key of the user's last phone, or null without one.
  Future<AuthTokensModel?> restore() async {
    AuthTokensModel? tokens;
    await _bestEffort('Session not restored', () async {
      if (!await _keys.needsRestore()) return;
      try {
        tokens = await _signInWithKey().timeout(_restoreTimeout);
      } on AuthException {
        await clearKey();
      }
      await _keys.markRestoreChecked();
    });
    return tokens;
  }

  Future<AuthTokensModel?> _signInWithKey() async {
    final credential = await _keys.read(await _remote.requestOptions());
    return credential == null ? null : _remote.signIn(credential);
  }

  Future<void> _saveKeyIf(Future<bool> Function() isWanted) {
    final signOutsBefore = _signOuts;
    return _bestEffort('Restore key not saved', () async {
      if (await isWanted()) await _saveKey(signOutsBefore: signOutsBefore);
    });
  }

  Future<void> _saveKey({required int signOutsBefore}) async {
    final options = await _remote.creationOptions();
    if (_signOuts != signOutsBefore) return;
    final credential = await _keys.create(options);
    if (_signOuts != signOutsBefore) return _keys.clear();
    await _remote.register(credential);
    if (_signOuts == signOutsBefore) await _keys.markSaved();
  }

  Future<void> _bestEffort(
    String failure,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on AppException catch (e) {
      appLogger.w(failure, error: e);
    } on PlatformException catch (e) {
      appLogger.w(failure, error: e);
    } on MissingPluginException catch (e) {
      appLogger.w(failure, error: e);
    } on TimeoutException catch (e) {
      appLogger.w(failure, error: e);
    }
  }
}
''';

  /// [channelPath]: Android's Restore Credentials behind the method channel
  /// `RestoreKeyStore` calls. The markers live in `noBackupFilesDir`, which
  /// Android never copies to the next phone.
  static String restoreKeyChannel() => r'''
package restorekey

import android.content.Context
import android.os.Build
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CreateCredentialResponse
import androidx.credentials.CreateRestoreCredentialRequest
import androidx.credentials.CreateRestoreCredentialResponse
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.GetRestoreCredentialOption
import androidx.credentials.RestoreCredential
import androidx.credentials.exceptions.ClearCredentialException
import androidx.credentials.exceptions.CreateCredentialException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.NoCredentialException
import androidx.credentials.exceptions.restorecredential.E2eeUnavailableException
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Android's Restore Credentials, for `RestoreKeyStore` in Dart (docs/AUTH.md). */
class RestoreKeyChannel private constructor(
    private val context: Context,
) : MethodChannel.MethodCallHandler {
    private val credentials by lazy { CredentialManager.create(context) }

    private val saved = marker("restore_key_saved")
    private val restoreChecked = marker("restore_key_checked")
    private val clearPending = marker("restore_key_clear_pending")

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(isSupported)
            "needsKey" -> result.success(isSupported && !saved.exists())
            "needsRestore" -> result.success(isSupported && !restoreChecked.exists())
            "markSaved" -> result.mark(saved)
            "markRestoreChecked" -> result.mark(restoreChecked)
            "create" -> create(call.arguments as String, result)
            "read" -> read(call.arguments as String, result)
            "clear" -> clear(result) { result.success(null) }
            else -> result.notImplemented()
        }
    }

    private fun create(
        optionsJson: String,
        result: MethodChannel.Result,
        cloudBackup: Boolean = true,
    ): Unit = result.guard {
        credentials.createCredentialAsync(
            context,
            CreateRestoreCredentialRequest(optionsJson, cloudBackup),
            null,
            context.mainExecutor,
            object : CredentialManagerCallback<CreateCredentialResponse, CreateCredentialException> {
                override fun onResult(response: CreateCredentialResponse) {
                    clearPending.delete()
                    result.success((response as CreateRestoreCredentialResponse).responseJson)
                }

                override fun onError(e: CreateCredentialException) {
                    // Without a screen lock or cloud backup, a key can still move phone to phone.
                    if (e is E2eeUnavailableException && cloudBackup) {
                        create(optionsJson, result, cloudBackup = false)
                    } else {
                        result.error("create_failed", e.message, e.type)
                    }
                }
            },
        )
    }

    private fun read(optionsJson: String, result: MethodChannel.Result) {
        if (clearPending.exists()) return clear(result) { result.success(null) }
        result.guard {
            credentials.getCredentialAsync(
                context,
                GetCredentialRequest(listOf(GetRestoreCredentialOption(optionsJson))),
                null,
                context.mainExecutor,
                object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                    override fun onResult(response: GetCredentialResponse) {
                        val key = response.credential as? RestoreCredential
                        result.success(key?.authenticationResponseJson)
                    }

                    override fun onError(e: GetCredentialException) {
                        if (e is NoCredentialException) {
                            result.success(null)
                        } else {
                            result.error("read_failed", e.message, e.type)
                        }
                    }
                },
            )
        }
    }

    private fun clear(result: MethodChannel.Result, onCleared: () -> Unit) {
        if (!isSupported) return onCleared()
        result.guard {
            clearPending.createNewFile()
            saved.delete()
            // The default request leaves the restore key, and the restore request the rest.
            clearState(ClearCredentialStateRequest()) {
                val restoreKey = ClearCredentialStateRequest(
                    ClearCredentialStateRequest.TYPE_CLEAR_RESTORE_CREDENTIAL,
                )
                clearState(restoreKey) { error ->
                    if (error == null) {
                        clearPending.delete()
                        onCleared()
                    } else {
                        result.error("clear_failed", error.message, error.type)
                    }
                }
            }
        }
    }

    private fun clearState(
        request: ClearCredentialStateRequest,
        onDone: (ClearCredentialException?) -> Unit,
    ) {
        credentials.clearCredentialStateAsync(
            request,
            null,
            context.mainExecutor,
            object : CredentialManagerCallback<Void?, ClearCredentialException> {
                override fun onResult(response: Void?) = onDone(null)

                override fun onError(e: ClearCredentialException) = onDone(e)
            },
        )
    }

    private val isSupported get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P

    private fun marker(name: String) = File(context.noBackupFilesDir, name)

    private fun MethodChannel.Result.mark(marker: File) = guard {
        marker.createNewFile()
        success(null)
    }

    private inline fun MethodChannel.Result.guard(action: () -> Unit) {
        try {
            action()
        } catch (e: Exception) {
            error("restore_key_failed", e.message, null)
        }
    }

    companion object {
        /** Called from `MainActivity.configureFlutterEngine`. */
        fun register(engine: FlutterEngine, context: Context) {
            MethodChannel(engine.dartExecutor.binaryMessenger, "restore_key")
                .setMethodCallHandler(RestoreKeyChannel(context.applicationContext))
        }
    }
}
''';
}
