import 'admin_refresh_lock_stub.dart'
    if (dart.library.js_interop) 'admin_refresh_lock_web.dart' as platform;

Future<T> withAdminRefreshLock<T>(Future<T> Function() action) {
  return platform.withAdminRefreshLock(action);
}
