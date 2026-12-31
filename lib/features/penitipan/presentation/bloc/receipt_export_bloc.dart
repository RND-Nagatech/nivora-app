import '../../../printer/domain/thermal_payload.dart';
import '../../../printer/domain/printer_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignment_receipt_files.dart';
import 'receipt_export_event.dart';
import 'receipt_export_state.dart';

export 'receipt_export_event.dart';
export 'receipt_export_state.dart';

class ReceiptExportBloc extends Bloc<ReceiptExportEvent, ReceiptExportState> {
  final ConsignmentReceiptFiles files;

  final ConsignmentReceipt receipt;

  ReceiptExportBloc(this.files, this.receipt)
    : super(const ReceiptExportState()) {
    on<ReceiptExportRequested>(_onRequested);
  }

  Future<void> _onRequested(
    ReceiptExportRequested event,
    Emitter<ReceiptExportState> emit,
  ) async {
    if (state.busy) return;
    emit(const ReceiptExportState(busy: true));
    try {
      String? message;
      switch (event.action) {
        case ReceiptExportAction.save:
          final saved = await files.save(receipt);
          if (saved) message = 'PDF berhasil disimpan.';
        case ReceiptExportAction.share:
          await files.share(receipt);
        case ReceiptExportAction.bluetooth:
        case ReceiptExportAction.bluetoothText:
          final result = await files.printBluetooth(
            receipt,
            textOnly: event.action == ReceiptExportAction.bluetoothText,
          );
          message = thermalSendMessage(result);
        case ReceiptExportAction.print:
          await files.print(receipt);
      }
      if (!emit.isDone) emit(ReceiptExportState(message: message));
    } on PrinterConnectionRequired {
      if (!emit.isDone) {
        emit(
          ReceiptExportState(
            needsPrinter: true,
            textOnly: event.action == ReceiptExportAction.bluetoothText,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(
          ReceiptExportState(
            message: error is StateError
                ? error.message
                : 'Struk belum dapat diproses. Silakan coba lagi.',
          ),
        );
      }
    }
  }
}
