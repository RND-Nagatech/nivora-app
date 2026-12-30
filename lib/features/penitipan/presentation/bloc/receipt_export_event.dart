enum ReceiptExportAction { save, share, print, bluetooth }

sealed class ReceiptExportEvent {
  const ReceiptExportEvent();
}

class ReceiptExportRequested extends ReceiptExportEvent {
  final ReceiptExportAction action;
  const ReceiptExportRequested(this.action);
}
