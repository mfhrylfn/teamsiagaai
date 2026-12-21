package com.akubantu.app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val CONFIG_CHANNEL = "com.akubantu/config"
        private const val AUDIO_METHOD_CHANNEL = "com.akubantu/live_audio"
        private const val AUDIO_MIC_EVENT_CHANNEL = "com.akubantu/live_audio_mic"
        private const val PREFS_NAME = "akubantu_gemini_prefs"
        private const val KEY_GEMINI_API_KEY = "gemini_api_key"
        private const val KEY_PRIVACY_CONSENT = "privacy_consent_accepted"
        private const val REQUEST_RECORD_AUDIO = 4102
        private const val INPUT_SAMPLE_RATE = 16000
        private const val OUTPUT_SAMPLE_RATE = 24000
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var micEventSink: EventChannel.EventSink? = null

    private var audioRecord: AudioRecord? = null
    private var echoCanceler: AcousticEchoCanceler? = null
    private var audioTrack: AudioTrack? = null
    private var previousAudioMode: Int? = null
    private var previousSpeakerphoneOn: Boolean? = null
    private val isRecording = AtomicBoolean(false)
    private val isMuted = AtomicBoolean(false)
    private var recordThread: Thread? = null
    private val playbackExecutor = Executors.newSingleThreadExecutor()
    private val playbackLock = Any()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONFIG_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApiKey" -> {
                        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val savedKey = prefs.getString(KEY_GEMINI_API_KEY, "")?.trim() ?: ""
                        result.success(savedKey)
                    }
                    "setApiKey" -> {
                        val apiKey = (call.argument<String>("apiKey") ?: "").trim()
                        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        prefs.edit().apply {
                            if (apiKey.isEmpty()) {
                                remove(KEY_GEMINI_API_KEY)
                            } else {
                                putString(KEY_GEMINI_API_KEY, apiKey)
                            }
                            apply()
                        }
                        result.success(true)
                    }
                    "getPrivacyConsent" -> {
                        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        result.success(prefs.getBoolean(KEY_PRIVACY_CONSENT, false))
                    }
                    "setPrivacyConsent" -> {
                        val accepted = call.argument<Boolean>("accepted") ?: false
                        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        prefs.edit().putBoolean(KEY_PRIVACY_CONSENT, accepted).apply()
                        result.success(true)
                    }
                    "dialNumber" -> {
                        val number = (call.argument<String>("number") ?: "").trim()
                        if (number.isEmpty()) {
                            result.success(false)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$number"))
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Throwable) {
                                result.success(false)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startAudioSession" -> {
                        val muted = call.argument<Boolean>("muted") ?: false
                        isMuted.set(muted)
                        startAudioSessionWithPermission(result)
                    }
                    "setMuted" -> {
                        val muted = call.argument<Boolean>("muted") ?: false
                        isMuted.set(muted)
                        result.success(true)
                    }
                    "playPcmChunk" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes != null && bytes.isNotEmpty()) {
                            val chunkCopy = bytes.copyOf()
                            playbackExecutor.execute {
                                writePlaybackChunk(chunkCopy)
                            }
                        }
                        result.success(true)
                    }
                    "clearPlayback" -> {
                        playbackExecutor.execute {
                            clearPlaybackBuffer()
                        }
                        result.success(true)
                    }
                    "stopAudioSession" -> {
                        stopAudioResources()
                        result.success(true)
                    }
                    "compressFrame" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val maxDim = call.argument<Int>("maxDim") ?: 768
                        val quality = call.argument<Int>("quality") ?: 70
                        if (bytes == null || bytes.isEmpty()) {
                            result.success(null)
                        } else {
                            result.success(compressJpegFrame(bytes, maxDim, quality))
                        }
                    }
                    "dialNumber" -> {
                        val number = (call.argument<String>("number") ?: "").trim()
                        if (number.isEmpty()) {
                            result.success(false)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$number"))
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Throwable) {
                                result.success(false)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_MIC_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    micEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    micEventSink = null
                }
            })
    }

    private fun startAudioSessionWithPermission(result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED

        if (granted) {
            val started = startAudioResources()
            result.success(started)
            return
        }

        if (pendingPermissionResult != null) {
            result.success(false)
            return
        }

        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            REQUEST_RECORD_AUDIO
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_RECORD_AUDIO) {
            val result = pendingPermissionResult
            pendingPermissionResult = null
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                result?.success(startAudioResources())
            } else {
                result?.success(false)
            }
        }
    }

    private fun configureSpeakerRouting(audioManager: AudioManager) {
        if (previousAudioMode == null) {
            previousAudioMode = audioManager.mode
        }
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val speaker = audioManager.availableCommunicationDevices
                .firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
            if (speaker != null) {
                audioManager.setCommunicationDevice(speaker)
            }
        } else {
            @Suppress("DEPRECATION")
            if (previousSpeakerphoneOn == null) {
                @Suppress("DEPRECATION")
                previousSpeakerphoneOn = audioManager.isSpeakerphoneOn
            }
            @Suppress("DEPRECATION")
            audioManager.isSpeakerphoneOn = true
        }
    }

    private fun restoreAudioRouting() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                audioManager.clearCommunicationDevice()
            } catch (_: Throwable) {
            }
        } else if (previousSpeakerphoneOn != null) {
            @Suppress("DEPRECATION")
            audioManager.isSpeakerphoneOn = previousSpeakerphoneOn!!
        }
        previousSpeakerphoneOn = null

        if (previousAudioMode != null) {
            audioManager.mode = previousAudioMode!!
            previousAudioMode = null
        }
    }

    private fun compressJpegFrame(bytes: ByteArray, maxDim: Int, quality: Int): ByteArray {
        return try {
            val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return bytes
            val longest = max(decoded.width, decoded.height)
            val bitmap = if (longest > maxDim && maxDim > 0) {
                val scale = maxDim.toFloat() / longest.toFloat()
                val w = max(1, (decoded.width * scale).roundToInt())
                val h = max(1, (decoded.height * scale).roundToInt())
                Bitmap.createScaledBitmap(decoded, w, h, true).also {
                    if (it !== decoded) decoded.recycle()
                }
            } else {
                decoded
            }
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.JPEG, quality.coerceIn(30, 95), out)
            bitmap.recycle()
            out.toByteArray()
        } catch (_: Throwable) {
            bytes
        }
    }

    private fun startAudioResources(): Boolean {
        stopAudioResources()

        return try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null) {
                configureSpeakerRouting(audioManager)
            }

            val minRecBuf = AudioRecord.getMinBufferSize(
                INPUT_SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            ).coerceAtLeast(3200 * 2)

            val recorder = AudioRecord(
                MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                INPUT_SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minRecBuf
            )
            if (recorder.state != AudioRecord.STATE_INITIALIZED) {
                recorder.release()
                return false
            }

            if (AcousticEchoCanceler.isAvailable()) {
                echoCanceler = AcousticEchoCanceler.create(recorder.audioSessionId)?.apply {
                    enabled = true
                }
            }

            val minPlayBuf = AudioTrack.getMinBufferSize(
                OUTPUT_SAMPLE_RATE,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            ).coerceAtLeast(4800 * 2)

            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build()
            val format = AudioFormat.Builder()
                .setSampleRate(OUTPUT_SAMPLE_RATE)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()

            val track = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                AudioTrack.Builder()
                    .setAudioAttributes(attributes)
                    .setAudioFormat(format)
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setBufferSizeInBytes(minPlayBuf)
                    .build()
            } else {
                @Suppress("DEPRECATION")
                AudioTrack(
                    AudioManager.STREAM_VOICE_CALL,
                    OUTPUT_SAMPLE_RATE,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT,
                    minPlayBuf,
                    AudioTrack.MODE_STREAM
                )
            }

            if (track.state != AudioTrack.STATE_INITIALIZED) {
                track.release()
                recorder.release()
                return false
            }

            track.play()
            recorder.startRecording()

            audioTrack = track
            audioRecord = recorder
            isRecording.set(true)

            recordThread = thread(start = true, name = "AkuBantuMicCapture") {
                // ~100ms chunks of 16kHz 16-bit mono PCM (3200 bytes)
                val buffer = ByteArray(3200)
                while (isRecording.get()) {
                    val readCount = recorder.read(buffer, 0, buffer.size)
                    if (readCount > 0 && !isMuted.get()) {
                        val copy = buffer.copyOf(readCount)
                        mainHandler.post {
                            micEventSink?.success(copy)
                        }
                    }
                }
            }
            true
        } catch (_: Throwable) {
            stopAudioResources()
            false
        }
    }

    private fun writePlaybackChunk(bytes: ByteArray) {
        synchronized(playbackLock) {
            val track = audioTrack ?: return
            if (track.state != AudioTrack.STATE_INITIALIZED) return
            try {
                if (track.playState != AudioTrack.PLAYSTATE_PLAYING) {
                    track.play()
                }
                track.write(bytes, 0, bytes.size)
            } catch (_: Throwable) {
            }
        }
    }

    private fun clearPlaybackBuffer() {
        synchronized(playbackLock) {
            val track = audioTrack ?: return
            if (track.state != AudioTrack.STATE_INITIALIZED) return
            try {
                track.pause()
                track.flush()
                track.play()
            } catch (_: Throwable) {
            }
        }
    }

    private fun stopAudioResources() {
        isRecording.set(false)
        try {
            recordThread?.join(300)
        } catch (_: Throwable) {
        }
        recordThread = null

        try {
            echoCanceler?.release()
        } catch (_: Throwable) {
        }
        echoCanceler = null

        try {
            audioRecord?.stop()
        } catch (_: Throwable) {
        }
        try {
            audioRecord?.release()
        } catch (_: Throwable) {
        }
        audioRecord = null

        synchronized(playbackLock) {
            try {
                audioTrack?.pause()
                audioTrack?.flush()
                audioTrack?.stop()
            } catch (_: Throwable) {
            }
            try {
                audioTrack?.release()
            } catch (_: Throwable) {
            }
            audioTrack = null
        }
        restoreAudioRouting()
    }

    override fun onDestroy() {
        stopAudioResources()
        playbackExecutor.shutdownNow()
        super.onDestroy()
    }
}
