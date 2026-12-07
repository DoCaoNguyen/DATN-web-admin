/// Phiên bản Web lưu phiên theo từng tab bằng `sessionStorage`,
/// nên không lắng nghe sự kiện `localStorage.onStorage` giữa các tab.
Stream<void> get adminSessionChanges => const Stream<void>.empty();
