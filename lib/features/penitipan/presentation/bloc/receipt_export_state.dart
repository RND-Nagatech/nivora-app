class ReceiptExportState {
  final bool busy;
  final String? message;
  final bool needsPrinter;
  final bool textOnly;
  const ReceiptExportState({
    this.busy = false,
    this.needsPrinter = false,
    this.textOnly = false,
    this.message,
  });
}
