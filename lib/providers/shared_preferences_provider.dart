import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/sync/sync_server.dart';
import '../utils/utils.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

final sharedUtilityProvider = Provider<SharedUtility>((ref) {
  final sharedPrefs = ref.watch(sharedPreferencesProvider);
  return SharedUtility(sharedPreferences: sharedPrefs);
});

/// The app's settings in SharedPreferences.
class SharedUtility {
  SharedUtility({required this.sharedPreferences});

  final SharedPreferences sharedPreferences;

  /// Saved language code, null until the user picks one.
  String? getLocale() => sharedPreferences.getString(shareLocaleKey);

  void setLocale({required String locale}) {
    sharedPreferences.setString(shareLocaleKey, locale);
  }

  /// Saved theme mode name ('system', 'light', 'dark'), '' if none.
  String getMode() => sharedPreferences.getString(shareModeKey) ?? '';

  void setMode({required String mode}) {
    sharedPreferences.setString(shareModeKey, mode);
  }

  /// Id of the user the app was last used as, null if none.
  String? getCurrentUser() => sharedPreferences.getString(shareCurrentUserKey);

  void setCurrentUser(String id) {
    sharedPreferences.setString(shareCurrentUserKey, id);
    sharedPreferences.remove(shareLegacyCurrentUserKey);
  }

  /// The whole number id of the current user, saved before the ids were
  /// changed for the sync; null once [setCurrentUser] saved a new one.
  int? getLegacyCurrentUser() =>
      sharedPreferences.getInt(shareLegacyCurrentUserKey);

  /// Whether the onboarding opens at every start, not only at the first.
  /// On until it is turned off in Settings.
  bool getOnboardingAtStart() =>
      sharedPreferences.getBool(shareOnboardingKey) ?? true;

  void setOnboardingAtStart(bool value) {
    sharedPreferences.setBool(shareOnboardingKey, value);
  }

  /// Whether the missing exchange rates are downloaded at every start. On
  /// until it is turned off on the rates page.
  bool getRatesAtStart() =>
      sharedPreferences.getBool(shareRatesAtStartKey) ?? true;

  void setRatesAtStart(bool value) {
    sharedPreferences.setBool(shareRatesAtStartKey, value);
  }

  /// What the user with [userId] chose for the items of the statements
  /// imported on this device (`StatementChoice`), as JSON; null if nothing.
  String? getStatementChoices(String userId) =>
      sharedPreferences.getString('$shareStatementKey$userId');

  void setStatementChoices(String userId, String choices) {
    sharedPreferences.setString('$shareStatementKey$userId', choices);
  }

  void removeStatementChoices(String userId) {
    sharedPreferences.remove('$shareStatementKey$userId');
  }

  /// The account this device syncs with, null if the sync is off. The
  /// session itself is kept by the server's client.
  SyncAccount? getSyncAccount() {
    final id = sharedPreferences.getString(shareSyncAccountKey);
    if (id == null) return null;
    return (
      id: id,
      email: sharedPreferences.getString(shareSyncEmailKey) ?? '',
    );
  }

  /// The id of the changes collected since the sync was switched on.
  String getSyncQueue() => sharedPreferences.getString(shareSyncQueueKey) ?? '';

  /// Switched on with [account].
  void setSync(SyncAccount account, {required String queueId}) {
    sharedPreferences.setString(shareSyncEmailKey, account.email);
    sharedPreferences.setString(shareSyncQueueKey, queueId);
    sharedPreferences.setString(shareSyncAccountKey, account.id);
    sharedPreferences.remove(shareSyncPausedKey);
  }

  /// Switched off for good.
  void removeSync() {
    sharedPreferences.remove(shareSyncAccountKey);
    sharedPreferences.remove(shareSyncEmailKey);
    sharedPreferences.remove(shareSyncQueueKey);
    sharedPreferences.remove(shareSyncPausedKey);
  }

  bool getSyncPaused() =>
      sharedPreferences.getBool(shareSyncPausedKey) ?? false;

  void setSyncPaused(bool value) {
    sharedPreferences.setBool(shareSyncPausedKey, value);
  }
}
