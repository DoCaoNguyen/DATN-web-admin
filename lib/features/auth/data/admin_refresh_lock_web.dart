import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<T> withAdminRefreshLock<T>(Future<T> Function() action) async {
  late Future<T> task;
  final callback = ((web.Lock? _) {
    task = action();
    return task.then<JSAny?>((_) => null).toJS;
  }).toJS;

  await web.window.navigator.locks
      .request(
        'ewallet-admin-session-refresh',
        web.LockOptions(mode: 'exclusive'),
        callback,
      )
      .toDart;
  return task;
}
