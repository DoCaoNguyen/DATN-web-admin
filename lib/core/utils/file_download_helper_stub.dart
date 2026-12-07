/// Hàm tải file dự phòng trên môi trường non-web (VM, Desktop, Unit test)
void triggerBrowserDownload(
  List<int> bytes,
  String fileName, {
  String mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
}) {
  throw UnsupportedError(
    'Tải file qua trình duyệt không được hỗ trợ trên nền tảng này.',
  );
}

