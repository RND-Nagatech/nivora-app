enum PrinterTransport { ble, classic }

class PrinterDevice {
  final String id;
  final String name;
  final PrinterTransport transport;
  const PrinterDevice(this.id, this.name, this.transport);
}

class PrinterConnectionRequired implements Exception {
  const PrinterConnectionRequired();
}

abstract interface class PrinterRepository {
  Future<int> paperWidth();
  Future<void> setPaperWidth(int millimeters);
  Future<bool> requestPermissions();
  Future<bool> bluetoothOn();
  Future<List<PrinterDevice>> bonded();
  Stream<PrinterDevice> scan();
  Future<PrinterDevice?> saved();
  PrinterDevice? get connected;
  Stream<PrinterDevice?> get connectionChanges;
  Future<void> connect(PrinterDevice device);
  Future<void> disconnect({bool forget = false});
  Future<void> write(List<int> bytes);
}
