package com.brekem.frequency_library

import android.Manifest
import android.content.pm.PackageManager
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val toneEngine = ToneEngine()
    private var channel: MethodChannel? = null
    private var deviceCallback: AudioDeviceCallback? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = ch
        PlaybackService.stopListener = { ch.invokeMethod("stopRequested", null) }

        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> {
                        toneEngine.start(
                            call.argument<Double>("left") ?: 440.0,
                            call.argument<Double>("right") ?: 440.0,
                            call.argument<Double>("amplitude") ?: 0.1,
                        )
                        result.success(null)
                    }
                    "update" -> {
                        toneEngine.update(
                            call.argument<Double>("left") ?: 440.0,
                            call.argument<Double>("right") ?: 440.0,
                            call.argument<Double>("amplitude") ?: 0.1,
                        )
                        result.success(null)
                    }
                    "stop" -> {
                        toneEngine.stop()
                        result.success(null)
                    }
                    "headphonesConnected" -> result.success(headphonesConnected())
                    "startService" -> {
                        requestNotificationPermission()
                        PlaybackService.start(
                            this,
                            call.argument<String>("title") ?: "",
                            call.argument<String>("text") ?: "",
                        )
                        result.success(null)
                    }
                    "updateService" -> {
                        PlaybackService.update(
                            this,
                            call.argument<String>("title") ?: "",
                            call.argument<String>("text") ?: "",
                        )
                        result.success(null)
                    }
                    "keepScreenOn" -> {
                        if (call.argument<Boolean>("on") == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(null)
                    }
                    "stopService" -> {
                        PlaybackService.stop(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("AUDIO_ERROR", e.message, null)
            }
        }

        // Avisa a Dart cuando se conectan o desconectan audífonos.
        val callback = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) {
                ch.invokeMethod("headphonesChanged", headphonesConnected())
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) {
                ch.invokeMethod("headphonesChanged", headphonesConnected())
            }
        }
        deviceCallback = callback
        getSystemService(AudioManager::class.java)
            .registerAudioDeviceCallback(callback, Handler(Looper.getMainLooper()))
    }

    private fun headphonesConnected(): Boolean {
        val manager = getSystemService(AudioManager::class.java)
        return manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any { isHeadphones(it.type) }
    }

    private fun isHeadphones(type: Int): Boolean = when (type) {
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
        AudioDeviceInfo.TYPE_USB_HEADSET -> true
        else -> Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            type == AudioDeviceInfo.TYPE_BLE_HEADSET
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_REQUEST)
        }
    }

    override fun onDestroy() {
        deviceCallback?.let {
            getSystemService(AudioManager::class.java).unregisterAudioDeviceCallback(it)
        }
        deviceCallback = null
        PlaybackService.stopListener = null
        channel = null
        toneEngine.stop()
        PlaybackService.stop(this)
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "com.brekem.frequency_library/audio"
        private const val NOTIFICATION_REQUEST = 3001
    }
}
