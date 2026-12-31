enum InspectionReceiptExportAction {
  save,
  share,
  print,
  bluetooth,
  bluetoothText,
}

sealed class InspectionReceiptExportEvent {
  const InspectionReceiptExportEvent();
}

class InspectionReceiptExportRequested extends InspectionReceiptExportEvent {
  final InspectionReceiptExportAction action;
  const InspectionReceiptExportRequested(this.action);
}
