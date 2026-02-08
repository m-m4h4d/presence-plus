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
    private var advertiser: BluetoothLeAdvertiser? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
