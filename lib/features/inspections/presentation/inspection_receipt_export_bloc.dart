import '../../printer/domain/thermal_payload.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../printer/domain/printer_repository.dart';
import '../domain/inspection.dart';
import '../domain/repositories/inspection_receipt_files.dart';
import 'inspection_receipt_export_event.dart';
import 'inspection_receipt_export_state.dart';

class InspectionReceiptExportBloc
    extends Bloc<InspectionReceiptExportEvent, InspectionReceiptExportState> {
  final InspectionReceiptFiles files;
  final InspectionReceipt receipt;

  InspectionReceiptExportBloc(this.files, this.receipt)
    : super(const InspectionReceiptExportState()) {
    on<InspectionReceiptExportRequested>(_onRequested);
  }

  Future<void> _onRequested(
    InspectionReceiptExportRequested event,
    Emitter<InspectionReceiptExportState> emit,
  ) async {
    if (state.busy) return;
    emit(const InspectionReceiptExportState(busy: true));
    try {
      String? message;
      switch (event.action) {
        case InspectionReceiptExportAction.save:
          final saved = await files.save(receipt);
          if (saved) message = 'PDF berhasil disimpan.';
        case InspectionReceiptExportAction.share:
          await files.share(receipt);
        case InspectionReceiptExportAction.bluetooth:
        case InspectionReceiptExportAction.bluetoothText:
          final result = await files.printBluetooth(
            receipt,
            textOnly:
                event.action == InspectionReceiptExportAction.bluetoothText,
          );
          message = thermalSendMessage(result);
        case InspectionReceiptExportAction.print:
          await files.print(receipt);
      }
      if (!emit.isDone) {
        emit(InspectionReceiptExportState(message: message));
      }
    } on PrinterConnectionRequired {
      if (!emit.isDone) {
        emit(
          InspectionReceiptExportState(
            needsPrinter: true,
            textOnly:
                event.action == InspectionReceiptExportAction.bluetoothText,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(
          InspectionReceiptExportState(
            message: error is StateError
                ? error.message
                : 'Struk belum dapat diproses. Silakan coba lagi.',
          ),
        );
      }
    }
  }
}
