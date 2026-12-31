import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/printer_repository.dart';

class BluetoothPrinterRepository implements PrinterRepository {
  final FlutterReactiveBle ble;
  final FlutterSecureStorage storage;
  static const _channel = MethodChannel('id.giapp.nivora/printer');
  static const _key = 'preferred_bluetooth_printer';
  static const _widthKey = 'printer_paper_width';

  @override
  Future<int> paperWidth() async =>
      await storage.read(key: _widthKey) == '80' ? 80 : 58;

  @override
  Future<void> setPaperWidth(int millimeters) async {
    if (millimeters != 58 && millimeters != 80) {
      throw ArgumentError.value(millimeters, 'millimeters');
    }
    await storage.write(key: _widthKey, value: '$millimeters');
  }

  StreamSubscription<ConnectionStateUpdate>? _connection;
  PrinterDevice? _connected;
  QualifiedCharacteristic? _characteristic;
  bool _withResponse = true;
  bool _writing = false;
  final _changes = StreamController<PrinterDevice?>.broadcast();

  @override
  Stream<PrinterDevice?> get connectionChanges => _changes.stream;

  BluetoothPrinterRepository(this.ble, this.storage);

  @override
  PrinterDevice? get connected => _connected;

  @override
  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      return await _channel.invokeMethod<bool>('permissions') ?? false;
    }
    return Platform.isIOS;
  }

  @override
  Future<bool> bluetoothOn() async {
    try {
      final status = await ble.statusStream.first.timeout(
        const Duration(seconds: 3),
      );
      return status != BleStatus.poweredOff;
    } catch (_) {
      // Status tidak diketahui; biarkan scan/connect mencoba dan
      // menyampaikan error-nya sendiri.
      return true;
    }
  }

  @override
  Future<List<PrinterDevice>> bonded() async {
    if (!Platform.isAndroid) return [];
    final list = await _channel.invokeListMethod<dynamic>('bonded') ?? [];
    return [
      for (final item in list)
        PrinterDevice(
          item['id'] as String,
          item['name'] as String,
          PrinterTransport.classic,
        ),
    ];
  }

  @override
  Stream<PrinterDevice> scan() => ble
      .scanForDevices(withServices: [])
      .map(
        (device) => PrinterDevice(
          device.id,
          device.name.isEmpty ? 'Perangkat BLE' : device.name,
          PrinterTransport.ble,
        ),
      );

  @override
  Future<PrinterDevice?> saved() async {
    final raw = await storage.read(key: _key);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return PrinterDevice(
        data['id'] as String,
        data['name'] as String,
        PrinterTransport.values.byName(data['transport'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> connect(PrinterDevice device) async {
    await disconnect();
    try {
      if (device.transport == PrinterTransport.classic) {
        if (!Platform.isAndroid) {
          throw StateError('Printer serial hanya didukung di Android.');
        }
        await _channel.invokeMethod<void>('connect', {'id': device.id});
      } else {
        final ready = Completer<void>();
        _connection = ble
            .connectToDevice(
              id: device.id,
              connectionTimeout: const Duration(seconds: 15),
            )
            .listen(
              (update) {
                if (update.connectionState == DeviceConnectionState.connected &&
                    !ready.isCompleted) {
                  ready.complete();
                }
                if (update.connectionState ==
                    DeviceConnectionState.disconnected) {
                  if (_connected != null) _changes.add(null);
                  _connected = null;
                  _characteristic = null;
                  if (!ready.isCompleted) {
                    ready.completeError(StateError('Printer terputus.'));
                  }
                }
              },
              onError: (Object error) {
                if (_connected != null) _changes.add(null);
                _connected = null;
                _characteristic = null;
                if (!ready.isCompleted) ready.completeError(error);
              },
              onDone: () {
                if (_connected != null) _changes.add(null);
                _connected = null;
                _characteristic = null;
                if (!ready.isCompleted) {
                  ready.completeError(StateError('Koneksi printer berakhir.'));
                }
              },
            );
        await ready.future.timeout(const Duration(seconds: 20));
        await ble.discoverAllServices(device.id);
        final services = await ble.getDiscoveredServices(device.id);
        final candidates = [
          for (final service in services)
            if (!service.id.toString().startsWith('00001800') &&
                !service.id.toString().startsWith('00001801'))
              for (final c in service.characteristics)
                if (c.isWritableWithResponse || c.isWritableWithoutResponse) c,
        ];
        const preferred = [
          '000018f0',
          '0000ff00',
          '49535343',
          '6e400001',
          '0000ffe0',
        ];
        candidates.sort((a, b) {
          int score(Characteristic c) {
            final serviceRank = _rank(c.service.id.toString(), preferred);
            final id = c.id.toString().toLowerCase();
            final preferredWrite =
                id.startsWith('00002af1') ||
                id.startsWith('6e400002') ||
                id.startsWith('49535343-8841');
            return serviceRank * 10 + (preferredWrite ? 0 : 1);
          }

          return score(a).compareTo(score(b));
        });
        if (candidates.isEmpty) {
          throw StateError('Layanan cetak BLE tidak ditemukan.');
        }
        final selected = candidates.first;
        if (_rank(selected.service.id.toString(), preferred) ==
                preferred.length &&
            candidates.length > 1) {
          throw StateError('Layanan cetak BLE tidak dikenali.');
        }
        _characteristic = QualifiedCharacteristic(
          serviceId: selected.service.id,
          characteristicId: selected.id,
          deviceId: device.id,
        );
        _withResponse = !selected.isWritableWithoutResponse;
      }
      _connected = device;
      await storage.write(
        key: _key,
        value: jsonEncode({
          'id': device.id,
          'name': device.name,
          'transport': device.transport.name,
        }),
      );
      _changes.add(device);
    } catch (_) {
      await disconnect();
      rethrow;
    }
  }

  int _rank(String uuid, List<String> preferred) {
    final index = preferred.indexWhere(
      (prefix) => uuid.toLowerCase().startsWith(prefix),
    );
    return index < 0 ? preferred.length : index;
  }

  @override
  Future<void> disconnect({bool forget = false}) async {
    final wasClassic = _connected?.transport == PrinterTransport.classic;
    if (_connected != null) _changes.add(null);
    _connected = null;
    _characteristic = null;
    await _connection?.cancel();
    _connection = null;
    if (Platform.isAndroid && wasClassic) {
      await _channel.invokeMethod<void>('disconnect');
    }
    if (forget) await storage.delete(key: _key);
  }

  @override
  Future<void> write(List<int> bytes) async {
    final device = _connected;
    if (device == null) throw StateError('Printer belum terhubung.');
    if (_writing) throw StateError('Pengiriman struk masih berlangsung.');
    _writing = true;
    try {
      if (device.transport == PrinterTransport.classic) {
        await _channel.invokeMethod<void>('write', Uint8List.fromList(bytes));
        return;
      }
      final characteristic = _characteristic;
      if (characteristic == null) throw StateError('Koneksi printer terputus.');
      for (var i = 0; i < bytes.length; i += 20) {
        final chunk = bytes.sublist(
          i,
          i + 20 < bytes.length ? i + 20 : bytes.length,
        );
        if (_withResponse) {
          await ble.writeCharacteristicWithResponse(
            characteristic,
            value: chunk,
          );
        } else {
          await ble.writeCharacteristicWithoutResponse(
            characteristic,
            value: chunk,
          );
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
      }
    } catch (_) {
      // A partial write may already have reached the printer. Never resend it
      // automatically, since that could duplicate a receipt.
      try {
        await disconnect();
      } catch (_) {
        // Preserve the original failure if closing the transport also fails.
      }
      throw StateError(
        'Pengiriman terputus. Periksa hasil printer sebelum mencoba lagi.',
      );
    } finally {
      _writing = false;
    }
  }
}
