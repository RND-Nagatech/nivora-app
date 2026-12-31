import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/printer_repository.dart';

sealed class PrinterEvent {}

class PrinterOpened extends PrinterEvent {
  final bool reconnectSaved;
  PrinterOpened({this.reconnectSaved = false});
}

class PrinterScan extends PrinterEvent {}

class PrinterScanStopped extends PrinterEvent {}

class PrinterFound extends PrinterEvent {
  final PrinterDevice device;
  PrinterFound(this.device);
}

class PrinterConnect extends PrinterEvent {
  final PrinterDevice device;
  PrinterConnect(this.device);
}

class PrinterDisconnect extends PrinterEvent {}

class PrinterTest extends PrinterEvent {}

class PrinterPaperWidthChanged extends PrinterEvent {
  final int width;
  PrinterPaperWidthChanged(this.width);
}

class PrinterScanFailed extends PrinterEvent {}

class _PrinterConnectionChanged extends PrinterEvent {}

class PrinterState {
  final List<PrinterDevice> devices;
  final PrinterDevice? connected;
  final PrinterDevice? saved;
  final int paperWidth;
  final bool scanning;
  final bool busy;
  final bool bluetoothOff;
  final String? message;
  const PrinterState({
    this.devices = const [],
    this.connected,
    this.saved,
    this.paperWidth = 58,
    this.scanning = false,
    this.busy = false,
    this.bluetoothOff = false,
    this.message,
  });
}

class PrinterBloc extends Bloc<PrinterEvent, PrinterState> {
  final PrinterRepository repository;
  StreamSubscription<PrinterDevice>? _scan;
  Timer? _timer;
  late final StreamSubscription<PrinterDevice?> _connection;
  PrinterBloc(this.repository) : super(const PrinterState()) {
    on<PrinterEvent>(_handle);
    _connection = repository.connectionChanges.listen((_) {
      if (!isClosed) add(_PrinterConnectionChanged());
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await _scan?.cancel();
    _scan = null;
  }

  Future<void> _handle(PrinterEvent event, Emitter<PrinterState> emit) async {
    if (event is _PrinterConnectionChanged) {
      if (!state.busy) {
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: state.devices,
            connected: repository.connected,
            saved: state.saved,
            scanning: state.scanning,
          ),
        );
      }
      return;
    }
    if (event is PrinterFound) {
      if (!state.scanning) return;
      final devices = [...state.devices];
      if (!devices.any(
        (d) => d.id == event.device.id && d.transport == event.device.transport,
      )) {
        devices.add(event.device);
      }
      emit(
        PrinterState(
          paperWidth: state.paperWidth,
          devices: devices,
          connected: repository.connected,
          saved: state.saved,
          scanning: true,
        ),
      );
      return;
    }
    if (event is PrinterScanStopped || event is PrinterScanFailed) {
      await _stop();
      emit(
        PrinterState(
          paperWidth: state.paperWidth,
          devices: state.devices,
          connected: repository.connected,
          saved: state.saved,
          message: event is PrinterScanFailed
              ? 'Pencarian BLE gagal. Periksa izin dan Bluetooth.'
              : null,
        ),
      );
      return;
    }
    if (state.busy) return;
    if (event is PrinterOpened) {
      final saved = await repository.saved();
      emit(
        PrinterState(
          connected: repository.connected,
          saved: saved,
          paperWidth: await repository.paperWidth(),
        ),
      );
      if (event.reconnectSaved &&
          saved != null &&
          repository.connected == null) {
        add(PrinterConnect(saved));
      }
      return;
    }
    if (event is PrinterPaperWidthChanged) {
      try {
        await repository.setPaperWidth(event.width);
        emit(
          PrinterState(
            devices: state.devices,
            connected: repository.connected,
            saved: state.saved,
            scanning: state.scanning,
            paperWidth: event.width,
          ),
        );
      } catch (_) {
        emit(
          PrinterState(
            devices: state.devices,
            connected: repository.connected,
            saved: state.saved,
            scanning: state.scanning,
            paperWidth: state.paperWidth,
            message: 'Lebar kertas gagal disimpan.',
          ),
        );
      }
      return;
    }
    if (event is PrinterScan || event is PrinterConnect) {
      if (!await repository.bluetoothOn()) {
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: state.devices,
            connected: repository.connected,
            saved: state.saved,
            scanning: state.scanning,
            bluetoothOff: true,
          ),
        );
        return;
      }
    }
    await _stop();
    emit(
      PrinterState(
        paperWidth: state.paperWidth,
        devices: state.devices,
        connected: repository.connected,
        saved: state.saved,
        busy: true,
      ),
    );
    try {
      if (event is PrinterScan) {
        if (!await repository.requestPermissions()) {
          throw StateError(
            'Izinkan akses Bluetooth melalui pengaturan aplikasi.',
          );
        }
        final devices = await repository.bonded();
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: devices,
            connected: repository.connected,
            saved: state.saved,
            scanning: true,
          ),
        );
        _scan = repository.scan().listen(
          (device) {
            if (!isClosed) add(PrinterFound(device));
          },
          onError: (Object _) {
            if (!isClosed) add(PrinterScanFailed());
          },
          onDone: () {
            if (!isClosed) add(PrinterScanStopped());
          },
        );
        _timer = Timer(const Duration(seconds: 15), () {
          if (!isClosed) add(PrinterScanStopped());
        });
      } else if (event is PrinterConnect) {
        if (!await repository.requestPermissions()) {
          throw StateError('Izin Bluetooth belum diberikan.');
        }
        await repository.connect(event.device);
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: state.devices,
            connected: repository.connected,
            saved: await repository.saved(),
            message: 'Printer berhasil terhubung.',
          ),
        );
      } else if (event is PrinterDisconnect) {
        await repository.disconnect(forget: true);
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: state.devices,
            message: 'Printer diputuskan.',
          ),
        );
      } else if (event is PrinterTest) {
        await repository.write([
          27,
          64,
          ...'NIVORA\nTes printer berhasil.\n\n\n'.codeUnits,
        ]);
        emit(
          PrinterState(
            paperWidth: state.paperWidth,
            devices: state.devices,
            connected: repository.connected,
            saved: state.saved,
            message: 'Data tes dikirim ke printer.',
          ),
        );
      }
    } catch (error) {
      final message = error is StateError
          ? error.message
          : 'Koneksi gagal. Periksa Bluetooth dan pastikan printer mendukung layanan cetak.';
      emit(
        PrinterState(
          paperWidth: state.paperWidth,
          devices: state.devices,
          connected: repository.connected,
          saved: state.saved,
          message: message,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _stop();
    await _connection.cancel();
    return super.close();
  }
}
