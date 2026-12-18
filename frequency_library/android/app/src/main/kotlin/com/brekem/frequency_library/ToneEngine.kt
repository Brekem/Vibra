package com.brekem.frequency_library

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * Motor de tonos senoidales estéreo con AudioTrack (modo stream).
 *
 * Cada canal tiene su propia frecuencia, lo que permite pulsos binaurales
 * (p. ej. 200 Hz en el oído izquierdo y 210 Hz en el derecho). La fase es
 * continua y frecuencia y volumen se suavizan muestra a muestra, así que los
 * cambios y el inicio/parada no producen chasquidos.
 */
class ToneEngine {
    @Volatile private var targetLeft = 440.0
    @Volatile private var targetRight = 440.0
    @Volatile private var targetAmplitude = 0.0
    @Volatile private var stopRequested = false

    private var thread: Thread? = null
    private val lock = Any()

    fun start(left: Double, right: Double, amplitude: Double) {
        synchronized(lock) {
            update(left, right, amplitude)
            if (thread?.isAlive == true && !stopRequested) return
            thread?.join(STOP_TIMEOUT_MS)
            stopRequested = false
            thread = Thread({ render() }, "ToneEngine").apply {
                priority = Thread.MAX_PRIORITY
                start()
            }
        }
    }

    fun update(left: Double, right: Double, amplitude: Double) {
        targetLeft = left.coerceIn(MIN_FREQUENCY, MAX_FREQUENCY)
        targetRight = right.coerceIn(MIN_FREQUENCY, MAX_FREQUENCY)
        targetAmplitude = amplitude.coerceIn(0.0, MAX_AMPLITUDE)
    }

    fun stop() {
        synchronized(lock) {
            stopRequested = true
            thread?.join(STOP_TIMEOUT_MS)
            thread = null
        }
    }

    private fun render() {
        val minBuffer = AudioTrack.getMinBufferSize(
            SAMPLE_RATE, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT
        )
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setSampleRate(SAMPLE_RATE)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                    .build()
            )
            .setBufferSizeInBytes(maxOf(minBuffer, FRAMES * 2 * 2 * 2))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()

        val block = ShortArray(FRAMES * 2)
        var phaseL = 0.0
        var phaseR = 0.0
        var freqL = targetLeft
        var freqR = targetRight
        var amplitude = 0.0
        // Suavizado: ~15 ms para el volumen, ~30 ms para la frecuencia.
        val ampSmoothing = 1.0 / (SAMPLE_RATE * 0.015)
        val freqSmoothing = 1.0 / (SAMPLE_RATE * 0.030)

        try {
            track.play()
            while (true) {
                val stopping = stopRequested
                val ampTarget = if (stopping) 0.0 else targetAmplitude
                val leftTarget = targetLeft
                val rightTarget = targetRight
                for (i in 0 until FRAMES) {
                    amplitude += (ampTarget - amplitude) * ampSmoothing
                    freqL += (leftTarget - freqL) * freqSmoothing
                    freqR += (rightTarget - freqR) * freqSmoothing
                    phaseL += TWO_PI * freqL / SAMPLE_RATE
                    phaseR += TWO_PI * freqR / SAMPLE_RATE
                    if (phaseL >= TWO_PI) phaseL -= TWO_PI
                    if (phaseR >= TWO_PI) phaseR -= TWO_PI
                    block[2 * i] = (sin(phaseL) * amplitude * Short.MAX_VALUE).toInt().toShort()
                    block[2 * i + 1] = (sin(phaseR) * amplitude * Short.MAX_VALUE).toInt().toShort()
                }
                track.write(block, 0, block.size)
                if (stopping && abs(amplitude) < 1e-4) break
            }
        } finally {
            try {
                track.stop()
            } catch (e: IllegalStateException) {
                // La pista ya estaba detenida.
            }
            track.release()
        }
    }

    companion object {
        private const val SAMPLE_RATE = 48000
        private const val FRAMES = 1024
        private const val TWO_PI = 2 * PI
        private const val MIN_FREQUENCY = 1.0
        private const val MAX_FREQUENCY = 20000.0
        private const val MAX_AMPLITUDE = 0.9
        private const val STOP_TIMEOUT_MS = 600L
    }
}
