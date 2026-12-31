import '../features/printer/domain/printer_repository.dart';

/// Browser demo has no paired thermal printer or device permissions.
class DemoPrinterRepository implements PrinterRepository {
  @override
  PrinterDevice? get connected => null;

  @override
  Stream<PrinterDevice?> get connectionChanges => const Stream.empty();

  @override
  Future<int> paperWidth() async => 58;

  @override
  Future<void> setPaperWidth(int millimeters) async {}

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<bool> bluetoothOn() async => true;

  @override
  Future<List<PrinterDevice>> bonded() async => [];

  @override
  Stream<PrinterDevice> scan() => const Stream.empty();

  @override
  Future<PrinterDevice?> saved() async => null;

  @override
  Future<void> connect(PrinterDevice device) async =>
      throw const PrinterConnectionRequired();

  @override
  Future<void> disconnect({bool forget = false}) async {}

  @override
  Future<void> write(List<int> bytes) async =>
      throw const PrinterConnectionRequired();
}
