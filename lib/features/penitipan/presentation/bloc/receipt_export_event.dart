enum ReceiptExportAction { save, share, print, bluetooth, bluetoothText }

sealed class ReceiptExportEvent {
  const ReceiptExportEvent();
}

class ReceiptExportRequested extends ReceiptExportEvent {
  final ReceiptExportAction action;
  const ReceiptExportRequested(this.action);
}
