class InspectionReceiptExportState {
  final bool busy;
  final String? message;
  final bool needsPrinter;
  final bool textOnly;
  const InspectionReceiptExportState({
    this.busy = false,
    this.needsPrinter = false,
    this.textOnly = false,
    this.message,
  });
}
