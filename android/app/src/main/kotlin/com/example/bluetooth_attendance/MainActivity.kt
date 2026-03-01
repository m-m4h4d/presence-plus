package com.example.bluetooth_attendance

import android.bluetooth.*
import android.bluetooth.le.*
import android.content.Context
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val ADVERTISER_CHANNEL = "ble_advertiser"
    private val BLUETOOTH_CHANNEL = "com.example.bluetooth_attendance/bluetooth"
    private val TAG = "MainActivity"
    private val CHANNEL = "ble_advertiser"
    private var advertiser: BluetoothLeAdvertiser? = null
    private var advertiseCallback: AdvertiseCallback? = null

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

                        val macAddress = try {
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
            ADVERTISER_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startAdvertising" -> {
                    try {
                        val studentId = call.argument<String>("studentId")
                        if (studentId == null) {
                            result.error("INVALID_ARGUMENT", "Student ID is required", null)
                            return@setMethodCallHandler
                        }

                        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
                        if (manager == null) {
                            result.error("NO_BLUETOOTH", "Bluetooth manager not found", null)
                            return@setMethodCallHandler
                        }

                        val adapter = manager.adapter
                        if (adapter == null || !adapter.isEnabled) {
                            result.error("BLUETOOTH_OFF", "Bluetooth is not enabled", null)
                            return@setMethodCallHandler
                        }

                        advertiser = adapter.bluetoothLeAdvertiser
                        if (advertiser == null) {
                            result.error("NOT_SUPPORTED", "BLE advertising not supported", null)
                            return@setMethodCallHandler
                        }

                        // Convert student ID to hash
                        val studentIdHash = studentId.hashCode()
                        val studentIdBytes = ByteArray(4)
                        studentIdBytes[0] = (studentIdHash shr 24).toByte()
                        studentIdBytes[1] = (studentIdHash shr 16).toByte()
                        studentIdBytes[2] = (studentIdHash shr 8).toByte()
                        studentIdBytes[3] = studentIdHash.toByte()
                        Log.d(TAG, "Starting BLE advertising for student: $studentId (hash: $studentIdHash)")

                        // Build advertise settings
                        val settings = AdvertiseSettings.Builder()
                            .setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY)
                            .setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH)
                            .setConnectable(false)
                            .setTimeout(0)
                            .build()

                        // Use manufacturer data
                        val manufacturerId = 0xFFFF
                        val data = AdvertiseData.Builder()
                            .setIncludeDeviceName(false)
                            .setIncludeTxPowerLevel(false)
                            .addManufacturerData(manufacturerId, studentIdBytes)
                            .build()

                        val scanResponse = AdvertiseData.Builder()
                            .setIncludeDeviceName(false)
                            .build()

                        // Create callback
                        advertiseCallback = object : AdvertiseCallback() {
                            override fun onStartSuccess(settingsInEffect: AdvertiseSettings?) {
                                super.onStartSuccess(settingsInEffect)
                                Log.d(TAG, "BLE advertising started successfully")
                                result.success(true)
                            }

                            override fun onStartFailure(errorCode: Int) {
                                super.onStartFailure(errorCode)
                                val errorMessage = when (errorCode) {
                                    ADVERTISE_FAILED_DATA_TOO_LARGE -> "Data too large"
                                    ADVERTISE_FAILED_TOO_MANY_ADVERTISERS -> "Too many advertisers"
                                    ADVERTISE_FAILED_ALREADY_STARTED -> "Already started"
                                    ADVERTISE_FAILED_INTERNAL_ERROR -> "Internal error"
                                    ADVERTISE_FAILED_FEATURE_UNSUPPORTED -> "Feature unsupported"
                                    else -> "Unknown error: $errorCode"
                                }
                                Log.e(TAG, "BLE advertising failed: $errorMessage")
                                result.error("ADVERTISING_FAILED", errorMessage, errorCode)
                            }
                        }

                        // Start advertising
                        advertiser?.startAdvertising(settings, data, scanResponse, advertiseCallback)

                    } catch (e: Exception) {
                        Log.e(TAG, "Error starting BLE advertising", e)
                        result.error("ERROR", "Error: ${e.message}", null)
                    }
                }

                "stopAdvertising" -> {
                    try {
                        advertiseCallback?.let {
                            advertiser?.stopAdvertising(it)
                            Log.d(TAG, "BLE advertising stopped")
                        }
                        advertiseCallback = null
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Error stopping BLE advertising", e)
                        result.error("ERROR", "Error: ${e.message}", null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            advertiseCallback?.let {
                advertiser?.stopAdvertising(it)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping advertising on destroy", e)
        }
    }
}
