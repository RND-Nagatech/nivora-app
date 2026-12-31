import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/color.dart';
import '../../../printer/domain/printer_repository.dart';
import '../../../printer/presentation/printer_bloc.dart';
import '../widgets/more_components.dart';

class PrinterPage extends StatelessWidget {
  final bool returnToReceipt;
  const PrinterPage({super.key, this.returnToReceipt = false});

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Perangkat Printer',
    child: BlocConsumer<PrinterBloc, PrinterState>(
      listener: (context, state) {
        if (returnToReceipt && state.connected != null && !state.busy) {
          Navigator.of(context).pop(true);
          return;
        }
        if (state.bluetoothOff) {
          showAppDialog<void>(
            context: context,
            builder: (dialogContext) => AppDialog(
              icon: Icons.bluetooth_disabled,
              title: 'Bluetooth Belum Aktif',
              message:
                  'Nyalakan Bluetooth di pengaturan perangkat, lalu coba lagi mencari atau menghubungkan printer.',
              actions: [
                AppDialogAction(
                  label: 'Mengerti',
                  primary: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          );
          return;
        }
        if (state.message != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) {
        final bloc = context.read<PrinterBloc>();
        final connected = state.connected;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            if (state.busy || state.scanning) const LinearProgressIndicator(),
            if (connected != null) ...[
              MoreMenuGroup(
                children: [
                  MoreMenuTile(
                    icon: Icons.print_outlined,
                    title: connected.name,
                    subtitle:
                        'Terhubung · ${connected.transport == PrinterTransport.ble ? 'BLE' : 'Serial Bluetooth'}',
                    trailing: const Icon(
                      Icons.check_circle,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: state.busy ? null : () => bloc.add(PrinterTest()),
                child: const Text('Cetak tes'),
              ),
              TextButton(
                onPressed: state.busy
                    ? null
                    : () => bloc.add(PrinterDisconnect()),
                child: const Text('Putuskan printer'),
              ),
            ] else if (state.saved != null) ...[
              MoreMenuGroup(
                children: [
                  MoreMenuTile(
                    icon: Icons.print_outlined,
                    title: state.saved!.name,
                    subtitle: 'Printer tersimpan · Ketuk untuk menyambungkan',
                    onTap: state.busy
                        ? null
                        : () => bloc.add(PrinterConnect(state.saved!)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ] else if (state.devices.isEmpty &&
                !state.scanning &&
                !state.busy) ...[
              const SizedBox(height: 36),
              const AppEmptyIllustration(
                asset: AppAssets.emptyPrinter,
                semanticLabel: 'Printer Bluetooth',
              ),
              const SizedBox(height: 20),
              const Text(
                'Hubungkan Printer',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Nyalakan printer dan Bluetooth. Cari printer BLE atau printer serial yang sudah dipasangkan di Android.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 24),
            ],
            if (state.devices.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Perangkat ditemukan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              MoreMenuGroup(
                children: [
                  for (final device in state.devices)
                    MoreMenuTile(
                      icon: Icons.bluetooth,
                      title: device.name,
                      subtitle: device.transport == PrinterTransport.ble
                          ? 'Bluetooth LE'
                          : 'Sudah dipasangkan · Serial',
                      onTap: state.busy
                          ? null
                          : () => bloc.add(PrinterConnect(device)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            MorePrimaryButton(
              label: state.scanning ? 'Hentikan pencarian' : 'Cari printer',
              icon: Icons.bluetooth_searching,
              onPressed: state.busy
                  ? null
                  : () => bloc.add(
                      state.scanning ? PrinterScanStopped() : PrinterScan(),
                    ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Lebar kertas',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final width in [58, 80])
                  ChoiceChip(
                    label: Text('$width mm'),
                    selected: state.paperWidth == width,
                    onSelected: (_) =>
                        bloc.add(PrinterPaperWidthChanged(width)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Untuk printer serial Android, pasangkan dahulu di pengaturan Bluetooth. iPhone memerlukan printer BLE yang mendukung perintah ESC/POS.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        );
      },
    ),
  );
}
