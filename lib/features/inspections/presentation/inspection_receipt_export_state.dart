class InspectionReceiptExportState {
  final bool busy;
  final String? message;
  final bool needsPrinter;
  const InspectionReceiptExportState({
    this.busy = false,
    this.needsPrinter = false,
    this.message,
  });
}
