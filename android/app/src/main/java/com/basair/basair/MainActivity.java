package com.basair.basair;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaFormat;
import android.media.MediaMuxer;
import android.text.Layout;
import android.text.StaticLayout;
import android.text.TextPaint;
import android.content.Intent;
import android.media.AudioManager;
import android.net.ConnectivityManager;
import android.net.Uri;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.os.Environment;
import android.os.PowerManager;
import android.os.StatFs;
import android.provider.Settings;

import androidx.annotation.NonNull;

import java.io.File;
import java.nio.ByteBuffer;

import com.ryanheise.audioservice.AudioServiceActivity;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends AudioServiceActivity {
    private static final String CHANNEL = "maab/sound";
    private static final String VIDEO_CHANNEL = "rashad/videomaker";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
                    switch (call.method) {
                        case "alarmVolume": {
                            int max = am.getStreamMaxVolume(AudioManager.STREAM_ALARM);
                            int cur = am.getStreamVolume(AudioManager.STREAM_ALARM);
                            result.success(new int[]{cur, max});
                            break;
                        }
                        case "openSoundSettings": {
                            Intent i = new Intent(Settings.ACTION_SOUND_SETTINGS);
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            startActivity(i);
                            result.success(true);
                            break;
                        }
                        case "openBatterySettings": {
                            Intent i = new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            startActivity(i);
                            result.success(true);
                            break;
                        }
                        case "ignoringBatteryOptimizations": {
                            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
                            result.success(pm != null && pm.isIgnoringBatteryOptimizations(getPackageName()));
                            break;
                        }
                        case "requestIgnoreBatteryOptimizations": {
                            // الشاشة المباشرة للتطبيق نفسه؛ لو الشركة شالتها
                            // بنفتح لستة توفير البطارية.
                            try {
                                Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
                                i.setData(Uri.parse("package:" + getPackageName()));
                                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                                startActivity(i);
                                result.success(true);
                            } catch (Exception e) {
                                try {
                                    Intent i = new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);
                                    i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                                    startActivity(i);
                                } catch (Exception e2) {
                                    // مفيش شاشة مناسبة على الجهاز ده.
                                }
                                result.success(false);
                            }
                            break;
                        }
                        case "freeBytes": {
                            try {
                                StatFs stat = new StatFs(Environment.getDataDirectory().getAbsolutePath());
                                result.success(stat.getAvailableBytes());
                            } catch (Exception e) {
                                result.success(null);
                            }
                            break;
                        }
                        case "networkType": {
                            ConnectivityManager cm = (ConnectivityManager) getSystemService(Context.CONNECTIVITY_SERVICE);
                            String kind = "none";
                            try {
                                if (cm != null) {
                                    Network n = cm.getActiveNetwork();
                                    NetworkCapabilities nc = n == null ? null : cm.getNetworkCapabilities(n);
                                    if (nc != null) {
                                        if (nc.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) kind = "wifi";
                                        else if (nc.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) kind = "mobile";
                                        else if (nc.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) kind = "wifi";
                                        else kind = "other";
                                    }
                                }
                            } catch (Exception e) {
                                kind = "unknown";
                            }
                            result.success(kind);
                            break;
                        }
                        default:
                            result.notImplemented();
                    }
                });

        // صانع الفيديو: رسم الإطارات على Canvas الجهاز ثم ترميز H.264
        // بMediaCodec وكتابة MP4 بMediaMuxer — بدون أي مكتبة خارجية.
        final MethodChannel videoChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), VIDEO_CHANNEL);
        videoChannel.setMethodCallHandler((call, result) -> {
                    if ("probe".equals(call.method)) {
                        final String p = call.argument("path");
                        new Thread(() -> {
                            long us = p == null ? 0L : VideoMaker.probeAudioUs(p);
                            runOnUiThread(() -> result.success(us));
                        }).start();
                        return;
                    }
                    if (!"make".equals(call.method)) {
                        result.notImplemented();
                        return;
                    }
                    final int width = call.argument("width");
                    final int height = call.argument("height");
                    final String text = call.argument("text");
                    final double fontScale = call.argument("fontScale") == null ? 1.0
                            : ((Number) call.argument("fontScale")).doubleValue();
                    final int color = call.argument("color") == null ? Color.WHITE
                            : ((Number) call.argument("color")).intValue();
                    final boolean goldFrame = Boolean.TRUE.equals(call.argument("goldFrame"));
                    final int effect = call.argument("effect") == null ? 0
                            : ((Number) call.argument("effect")).intValue();
                    final String header = call.argument("header");
                    final String scene = call.argument("scene");
                    final double opacity = call.argument("opacity") == null ? 0.0
                            : ((Number) call.argument("opacity")).doubleValue();
                    final String credit = call.argument("credit");
                    final String audio = call.argument("audio");
                    final long audioStartUs = call.argument("audioStartUs") == null ? 0L
                            : ((Number) call.argument("audioStartUs")).longValue();
                    new Thread(() -> {
                        try {
                            File out = VideoMaker.render(MainActivity.this, width, height,
                                    text == null ? "" : text, (float) fontScale, color,
                                    goldFrame, effect, header == null ? "" : header,
                                    scene, (float) opacity, credit == null ? "" : credit,
                                    audio, audioStartUs,
                                    (fraction, totalUs) -> runOnUiThread(() -> {
                                        java.util.Map<String, Object> m = new java.util.HashMap<>();
                                        m.put("fraction", fraction);
                                        m.put("totalUs", totalUs);
                                        videoChannel.invokeMethod("progress", m);
                                    }));
                            runOnUiThread(() -> result.success(out.getAbsolutePath()));
                        } catch (Throwable e) {
                            final String msg = e.getClass().getSimpleName() + ": " + e.getMessage();
                            runOnUiThread(() -> result.error("video", msg, null));
                        }
                    }).start();
                });
    }
}
