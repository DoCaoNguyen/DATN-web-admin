import 'admin_session_events_stub.dart'
    if (dart.library.js_interop) 'admin_session_events_web.dart' as platform;

Stream<void> get adminSessionChanges => platform.adminSessionChanges;
