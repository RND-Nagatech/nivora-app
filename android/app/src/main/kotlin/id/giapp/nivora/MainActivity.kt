package id.giapp.nivora

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothSocket
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Timer
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var socket: BluetoothSocket? = null
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.giapp.nivora/printer")
            .setMethodCallHandler { call, result ->
                if (call.method == "permissions") {
                    if (Build.VERSION.SDK_INT >= 31) {
                        val permissions = arrayOf(Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN)
                        if (permissions.all { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }) {
                            result.success(true)
                        } else if (permissionResult != null) {
                            result.error("BUSY", "Permintaan izin sedang berjalan.", null)
                        } else {
                            permissionResult = result
                            requestPermissions(permissions, 7401)
                        }
                    } else if (Build.VERSION.SDK_INT >= 23 && checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
                        if (permissionResult != null) {
                            result.error("BUSY", "Permintaan izin sedang berjalan.", null)
                        } else {
                            permissionResult = result
                            requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION), 7401)
                        }
                    } else result.success(true)
                    return@setMethodCallHandler
                }
                worker.execute {
                    try {
                        val adapter = BluetoothAdapter.getDefaultAdapter()
                        val value: Any? = when (call.method) {
                            "bonded" -> {
                                check(adapter != null && adapter.isEnabled) { "Bluetooth belum aktif." }
                                adapter.bondedDevices.map { mapOf("id" to it.address, "name" to (it.name ?: it.address)) }
                            }
                            "connect" -> {
                                check(adapter != null && adapter.isEnabled) { "Bluetooth belum aktif." }
                                val device = adapter.getRemoteDevice(call.argument<String>("id")!!)
                                check(device.bondState == android.bluetooth.BluetoothDevice.BOND_BONDED) { "Pasangkan printer di pengaturan Bluetooth dahulu." }
                                socket?.close()
                                val next = device.createRfcommSocketToServiceRecord(UUID.fromString("00001101-0000-1000-8000-00805f9b34fb"))
                                adapter.cancelDiscovery()
                                val timeout = Timer("printer-connect-timeout", true)
                                timeout.schedule(object : java.util.TimerTask() {
                                    override fun run() { try { next.close() } catch (_: Exception) {} }
                                }, 15000)
                                try { next.connect() } catch (e: Exception) { next.close(); throw e }
                                finally { timeout.cancel() }
                                socket = next
                                true
                            }
                            "write" -> {
                                val active = socket ?: error("Printer belum terhubung.")
                                check(active.isConnected) { "Koneksi printer terputus." }
                                active.outputStream.write(call.arguments as ByteArray)
                                active.outputStream.flush()
                                true
                            }
                            "disconnect" -> { socket?.close(); socket = null; true }
                            else -> null
                        }
                        runOnUiThread { result.success(value) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("PRINTER", e.message ?: "Koneksi printer gagal.", null) }
                    }
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7401) {
            permissionResult?.success(grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
            permissionResult = null
        }
    }

    override fun onDestroy() {
        worker.execute { try { socket?.close() } catch (_: Exception) {} }
        worker.shutdown()
        super.onDestroy()
    }
}
