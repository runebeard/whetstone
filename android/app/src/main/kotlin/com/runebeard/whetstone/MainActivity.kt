package com.runebeard.whetstone

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodChannel
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.util.Log

class MainActivity : FlutterActivity() {
    private var sounds: SoundPool? = null
    private var feedback: MethodChannel? = null
    private val samples = mutableMapOf<String, Int>()
    private val loaded = mutableSetOf<Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val pool = SoundPool.Builder().setMaxStreams(1).setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        ).build()
        sounds = pool
        pool.setOnLoadCompleteListener { _, sample, status ->
            if (status == 0) loaded.add(sample)
        }
        val loader = FlutterInjector.instance().flutterLoader()
        for (name in listOf("dice_roll", "natural_20", "natural_1", "fixed_effect")) {
            try {
                assets.openFd(loader.getLookupKeyForAsset("assets/sounds/$name.wav")).use {
                    samples[name] = pool.load(it, 1)
                }
            } catch (error: java.io.IOException) {
                Log.w("WhetstoneAudio", "Could not load $name", error)
            }
        }
        feedback = MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "com.runebeard.whetstone/roll_feedback").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "play") {
                    result.notImplemented()
                } else {
                    val name = call.arguments as? String
                    val sample = if (name == null) null else samples[name]
                    val audio = getSystemService(AUDIO_SERVICE) as AudioManager
                    val played = audio.ringerMode == AudioManager.RINGER_MODE_NORMAL &&
                        sample != null && loaded.contains(sample) &&
                        pool.play(sample, 1f, 1f, 1, 0, 1f) != 0
                    result.success(played)
                }
            }
        }
    }

    override fun onStop() {
        sounds?.autoPause()
        super.onStop()
    }

    override fun onDestroy() {
        feedback?.setMethodCallHandler(null)
        feedback = null
        sounds?.release()
        sounds = null
        loaded.clear()
        samples.clear()
        super.onDestroy()
    }
}
