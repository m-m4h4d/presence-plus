package com.example.bluetooth_attendance

import android.bluetooth.*
import android.bluetooth.le.*
import android.content.Context
import android.os.ParcelUuid
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.*

class MainActivity : FlutterActivity() {

    private val CHANNEL = "ble_advertiser"
    private val BLUETOOTH_CHANNEL = "com.example.bluetooth_attendance/bluetooth"
    private var advertiser: BluetoothLeAdvertiser? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Bluetooth MAC address channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLUETOOTH_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBluetoothMac" -> {
                    try {
                        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
                        val adapter = manager.adapter
                        
                        if (adapter == null) {
                            result.error("NO_BLUETOOTH", "Bluetooth adapter not found", null)
                            return@setMethodCallHandler
                        }

                        // Note: On Android 6.0+ (API 23+), getting the MAC address directly is restricted
                        // This will return "02:00:00:00:00:00" on most modern devices
                        // The user will need to enter it manually from Settings
                        val macAddress = try {
                            // Try to get the address (will be restricted on newer Android)
                            android.provider.Settings.Secure.getString(
                                contentResolver,
                                "bluetooth_address"
                            ) ?: "02:00:00:00:00:00"
                        } catch (e: Exception) {
                            "02:00:00:00:00:00"
                        }

                        result.success(macAddress)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to get Bluetooth MAC: ${e.message}", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // BLE Advertiser channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            val manager =
                getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
            val adapter = manager.adapter

            when (call.method) {
                "startAdvertising" -> {
                    advertiser = adapter.bluetoothLeAdvertiser

                    val settings = AdvertiseSettings.Builder()
                        .setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY)
                        .setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH)
                        .setConnectable(false)
                        .build()

                    val data = AdvertiseData.Builder()
                        .addServiceUuid(
                            ParcelUuid(
                                UUID.fromString(
                                    "0000180D-0000-1000-8000-00805F9B34FB"
                                )
                            )
                        )
                        .setIncludeDeviceName(true)
                        .build()

                    advertiser?.startAdvertising(
                        settings,
                        data,
                        object : AdvertiseCallback() {}
                    )

                    result.success(null)
                }

                "stopAdvertising" -> {
                    advertiser?.stopAdvertising(object : AdvertiseCallback() {})
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }
}
