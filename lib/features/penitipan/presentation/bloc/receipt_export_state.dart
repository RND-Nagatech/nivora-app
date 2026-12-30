class ReceiptExportState {
  final bool busy;
  final String? message;
  final bool needsPrinter;
  const ReceiptExportState({
    this.busy = false,
    this.needsPrinter = false,
    this.message,
  });
}
