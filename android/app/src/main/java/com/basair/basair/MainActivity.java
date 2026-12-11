package com.basair.basair;

import android.content.Context;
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

import com.ryanheise.audioservice.AudioServiceActivity;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends AudioServiceActivity {
    private static final String CHANNEL = "maab/sound";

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
    }
}
