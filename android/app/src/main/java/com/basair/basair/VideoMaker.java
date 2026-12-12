package com.basair.basair;

import android.content.Context;
import android.graphics.Bitmap;
import android.media.Image;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.media.MediaMuxer;
import android.text.Layout;
import android.text.StaticLayout;
import android.text.TextPaint;
import android.view.Surface;

import java.io.File;
import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;

/**
 * يرمّز MP4 (H.264) من نص عربي مرسوم على Canvas الجهاز، ومعاه صوت اختياري من
 * ملف mp3 (بيتفك ويترمّز AAC على الجهاز). كل حاجة محلية: مفيش أي مكتبة خارجية
 * ومفيش رفع لأي خادم.
 */
final class VideoMaker {
    private static final int FPS = 24;
    private static final int SECONDS = 6;
    /** مفيش حد أقصى للطول: الفيديو بيطول بطول التلاوة زي الموقع. */
    private static final long MAX_AUDIO_US = Long.MAX_VALUE / 4;
    private static final int GOLD = 0xFFC5A66A;
    private static final int NAVY = 0xFF172B46;

    private VideoMaker() {}

    /** عيّنة مرمّزة جاهزة للكتابة في الملف. */
    private static final class Sample {
        final byte[] data;
        final long ptsUs;
        final int flags;

        Sample(byte[] data, long ptsUs, int flags) {
            this.data = data;
            this.ptsUs = ptsUs;
            this.flags = flags;
        }
    }

    static File render(Context ctx, int width, int height, String text,
                       float fontScale, int color, boolean goldFrame,
                       int effect, String header, String scenePath,
                       float sceneOpacity, String credit,
                       String audioPath, long audioStartUs,
                       Progress progress) throws Exception {
        // ١) مكان الحفظ: مجلد التطبيق الخاص على التخزين الخارجي (مفيش صلاحية
        // مطلوبة على أندرويد ١١+ لأنه مساحة التطبيق نفسه)، وبعده مساحة داخلية.
        File dir = null;
        try {
            dir = ctx.getExternalFilesDir(android.os.Environment.DIRECTORY_MOVIES);
        } catch (Exception ignored) {
        }
        if (dir == null) dir = ctx.getFilesDir();
        if (dir == null) dir = ctx.getCacheDir();
        if (!dir.exists() && !dir.mkdirs()) {
            throw new IllegalStateException("ما قدرتش أعمل مجلد الحفظ: " + dir);
        }
        File out = new File(dir, "rashad-" + System.currentTimeMillis() + ".mp4");
        if (out.exists() && !out.delete()) {
            throw new IllegalStateException("مش قادر أستبدل الملف القديم: " + out);
        }

        Bitmap scene = null;
        if (scenePath != null && !scenePath.isEmpty()) {
            scene = BitmapFactory.decodeFile(scenePath);
            if (scene == null) {
                throw new IllegalStateException("تعذّر قراءة صورة الخلفية: " + scenePath);
            }
        }

        // ٢) الصوت الأول (عيّناته صغيرة: AAC ١٢٨ ك.ب/ث) عشان نعرف صيغته قبل
        // ما نبدأ نكتب، والـmuxer لازم ياخد كل المسارات قبل start().
        List<Sample> audioSamples = new ArrayList<>();
        MediaFormat audioFormat = null;
        long durationUs = SECONDS * 1_000_000L;
        if (audioPath != null && !audioPath.isEmpty()) {
            try {
                audioFormat = encodeAudio(audioPath, MAX_AUDIO_US, audioSamples, audioStartUs);
            } catch (Exception e) {
                throw new IllegalStateException("الصوت: " + e.getMessage(), e);
            }
            long last = 0;
            for (Sample s : audioSamples) last = Math.max(last, s.ptsUs);
            if (last > 200_000) durationUs = last + 100_000;
            List<Sample> keep = new ArrayList<>();
            for (Sample s : audioSamples) {
                if (s.ptsUs < durationUs) keep.add(s);
            }
            audioSamples = keep;
        }

        // ٣) الفيديو: نرسم كل إطار في Bitmap ونغذّي المُرمِّز بYUV420 مباشرة
        // (ByteBuffer). الطريقة القديمة كانت بترسم على Surface المُرمِّز نفسه،
        // وده مش مدعوم على أجهزة كتير — وده اللي كان بيوقف الإنشاء على الموبايل.
        MediaFormat videoFormat = MediaFormat.createVideoFormat("video/avc", width, height);
        videoFormat.setInteger(MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible);
        videoFormat.setInteger(MediaFormat.KEY_BIT_RATE, 6_000_000);
        videoFormat.setInteger(MediaFormat.KEY_FRAME_RATE, FPS);
        videoFormat.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);

        MediaCodec codec;
        try {
            codec = MediaCodec.createEncoderByType("video/avc");
            codec.configure(videoFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
            codec.start();
        } catch (Exception e) {
            throw new IllegalStateException("ترميز الفيديو (تهيئة): " + e.getMessage(), e);
        }

        MediaMuxer muxer = null;
        boolean started = false;
        int vTrack = -1;
        int aTrack = -1;
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        Bitmap frame = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(frame);
        int[] argb = new int[width * height];
        byte[] yuv = new byte[width * height * 3 / 2];
        final int total = Math.max(FPS, (int) (durationUs * FPS / 1_000_000L));
        final long frameUs = 1_000_000L / FPS;
        List<Sample> pending = new ArrayList<>();

        try {
            muxer = new MediaMuxer(out.getAbsolutePath(),
                    MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            for (int i = 0; i < total; i++) {
                drawFrame(canvas, width, height, text, fontScale, color, goldFrame,
                        effect, header, i / (float) total, scene, sceneOpacity, credit);
                frame.getPixels(argb, 0, width, 0, 0, width, height);
                rgbToYuv420(argb, yuv, width, height);

                int inIndex;
                try {
                    inIndex = codec.dequeueInputBuffer(20_000);
                } catch (Exception e) {
                    throw new IllegalStateException("ترميز الفيديو (طلب مدخل): " + e.getMessage(), e);
                }
                if (inIndex >= 0) {
                    Image img = codec.getInputImage(inIndex);
                    if (img == null) {
                        ByteBuffer buf = codec.getInputBuffer(inIndex);
                        if (buf == null) throw new IllegalStateException("ترميز الفيديو: مفيش مدخل");
                        buf.clear();
                        buf.put(yuv);
                        codec.queueInputBuffer(inIndex, 0, yuv.length, i * frameUs, 0);
                    } else {
                        fillImage(img, yuv, width, height);
                        codec.queueInputBuffer(inIndex, 0, width * height * 3 / 2,
                                i * frameUs, 0);
                    }
                }

                // اسحب المخرجات. أول ما الصيغة تبان: نضيف المسارين ونبدأ الـmuxer.
                while (true) {
                    int status = codec.dequeueOutputBuffer(info, 0);
                    if (status == MediaCodec.INFO_TRY_AGAIN_LATER) break;
                    if (status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        if (!started) {
                            vTrack = muxer.addTrack(codec.getOutputFormat());
                            if (audioFormat != null) aTrack = muxer.addTrack(audioFormat);
                            muxer.start();
                            started = true;
                            for (Sample s : pending) writeSample(muxer, vTrack, s);
                            pending.clear();
                        }
                        continue;
                    }
                    if (status < 0) continue;
                    ByteBuffer ob = codec.getOutputBuffer(status);
                    if (ob != null && info.size > 0) {
                        byte[] data = new byte[info.size];
                        ob.position(info.offset);
                        ob.limit(info.offset + info.size);
                        ob.get(data);
                        Sample s = new Sample(data, info.presentationTimeUs, info.flags);
                        if (started) {
                            writeSample(muxer, vTrack, s);
                        } else {
                            pending.add(s);
                        }
                    }
                    codec.releaseOutputBuffer(status, false);
                }
                if (progress != null && (i % 12 == 0 || i == total - 1)) {
                    progress.onProgress(0.05f + 0.90f * (i / (float) total), durationUs);
                }
            }

            // ٤) نهاية الإدخال وباقي المخرجات.
            codec.signalEndOfInputStream();
            boolean eos = false;
            while (!eos) {
                int status = codec.dequeueOutputBuffer(info, 10_000);
                if (status == MediaCodec.INFO_TRY_AGAIN_LATER) continue;
                if (status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    if (!started) {
                        vTrack = muxer.addTrack(codec.getOutputFormat());
                        if (audioFormat != null) aTrack = muxer.addTrack(audioFormat);
                        muxer.start();
                        started = true;
                        for (Sample s : pending) writeSample(muxer, vTrack, s);
                        pending.clear();
                    }
                    continue;
                }
                if (status < 0) continue;
                ByteBuffer ob = codec.getOutputBuffer(status);
                if (ob != null && info.size > 0) {
                    byte[] data = new byte[info.size];
                    ob.position(info.offset);
                    ob.limit(info.offset + info.size);
                    ob.get(data);
                    if (started) writeSample(muxer, vTrack, new Sample(data, info.presentationTimeUs, info.flags));
                }
                codec.releaseOutputBuffer(status, false);
                if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) eos = true;
            }

            if (!started) throw new IllegalStateException("ترميز الفيديو: المُرمِّز ما رجّعش أي إطار");
            if (aTrack >= 0) writeSamples(muxer, aTrack, audioSamples);
        } finally {
            try {
                codec.stop();
            } catch (Exception ignored) {
            }
            codec.release();
            frame.recycle();
            if (scene != null) scene.recycle();
            if (muxer != null) {
                try {
                    if (started) muxer.stop();
                } catch (Exception ignored) {
                }
                muxer.release();
            }
        }
        if (out.length() < 1024) {
            throw new IllegalStateException("الملف طلع فاضي — الترميز فشل");
        }
        return out;
    }

    private static void writeSample(MediaMuxer muxer, int track, Sample s) {
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        info.set(0, s.data.length, s.ptsUs, s.flags);
        muxer.writeSampleData(track, ByteBuffer.wrap(s.data), info);
    }

    /** يكتب YUV420 في مستويات الصورة اللي المُرمِّز بيدّيها (باحترام strides). */
    private static void fillImage(Image img, byte[] yuv, int w, int h) {
        Image.Plane[] planes = img.getPlanes();
        int cw = (w + 1) / 2;
        int ch = (h + 1) / 2;
        // Y
        Image.Plane py = planes[0];
        ByteBuffer by = py.getBuffer();
        int yRow = py.getRowStride();
        int yPix = py.getPixelStride();
        for (int y = 0; y < h; y++) {
            int src = y * w;
            int dst = y * yRow;
            for (int x = 0; x < w; x++) {
                by.put(dst + x * yPix, yuv[src + x]);
            }
        }
        // U/V
        int uOff = w * h;
        int vOff = uOff + cw * ch;
        Image.Plane pu = planes[1];
        Image.Plane pv = planes[2];
        ByteBuffer bu = pu.getBuffer();
        ByteBuffer bv = pv.getBuffer();
        for (int y = 0; y < ch; y++) {
            for (int x = 0; x < cw; x++) {
                bu.put(y * pu.getRowStride() + x * pu.getPixelStride(),
                        yuv[uOff + y * cw + x]);
                bv.put(y * pv.getRowStride() + x * pv.getPixelStride(),
                        yuv[vOff + y * cw + x]);
            }
        }
    }

    /** ARGB → YUV420 (BT.601، النطاق الكامل اللي مُرمِّزات أندرويد بتقبله). */
    private static void rgbToYuv420(int[] argb, byte[] yuv, int w, int h) {
        final int frames = w * h;
        int uOff = frames;
        int vOff = frames + (w / 2) * (h / 2);
        int ui = uOff;
        int vi = vOff;
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                int c = argb[y * w + x];
                int r = (c >> 16) & 0xFF;
                int g = (c >> 8) & 0xFF;
                int b = c & 0xFF;
                int yy = ((66 * r + 129 * g + 25 * b + 128) >> 8) + 16;
                yuv[y * w + x] = (byte) (yy < 0 ? 0 : (yy > 255 ? 255 : yy));
                if ((y & 1) == 0 && (x & 1) == 0) {
                    int u = ((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128;
                    int v = ((112 * r - 94 * g - 18 * b + 128) >> 8) + 128;
                    if (ui < yuv.length) yuv[ui++] = (byte) (u < 0 ? 0 : (u > 255 ? 255 : u));
                    if (vi < yuv.length) yuv[vi++] = (byte) (v < 0 ? 0 : (v > 255 ? 255 : v));
                }
            }
        }
    }

    /** تقدير الطول من غير ترميز: بيفتح الملف ويقرأ طول المسار الصوتي. */
    static long probeAudioUs(String path) {
        android.media.MediaMetadataRetriever r = new android.media.MediaMetadataRetriever();
        try {
            r.setDataSource(path);
            String ms = r.extractMetadata(
                    android.media.MediaMetadataRetriever.METADATA_KEY_DURATION);
            return ms == null ? 0L : Long.parseLong(ms) * 1000L;
        } catch (Exception e) {
            return 0L;
        } finally {
            try {
                r.release();
            } catch (Exception ignored) {
            }
        }
    }

    /** تبليغ تقدّم الإنشاء للواجهة. */
    interface Progress {
        void onProgress(float fraction, long totalUs);
    }

    /** يسحب عيّنة من المُرمِّز ويضيفها للقائمة. */
    private static void collect(MediaCodec codec, int index, MediaCodec.BufferInfo info,
                                List<Sample> out) {
        ByteBuffer buf = codec.getOutputBuffer(index);
        if (buf != null && info.size > 0) {
            byte[] data = new byte[info.size];
            buf.position(info.offset);
            buf.limit(info.offset + info.size);
            buf.get(data);
            out.add(new Sample(data, info.presentationTimeUs, info.flags));
        }
        codec.releaseOutputBuffer(index, false);
    }

    private static void writeSamples(MediaMuxer muxer, int track, List<Sample> samples) {
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        for (Sample s : samples) {
            info.set(0, s.data.length, s.ptsUs, s.flags);
            ByteBuffer buf = ByteBuffer.wrap(s.data);
            muxer.writeSampleData(track, buf, info);
        }
    }

    /**
     * يفك mp3 ويترمّزه AAC، ويقص أول [maxUs] من الصوت بداية من [startUs].
     */
    private static MediaFormat encodeAudio(String path, long maxUs, List<Sample> out,
                                           long startUs) throws Exception {
        MediaExtractor extractor = new MediaExtractor();
        extractor.setDataSource(path);
        int audioTrack = -1;
        MediaFormat input = null;
        for (int i = 0; i < extractor.getTrackCount(); i++) {
            MediaFormat f = extractor.getTrackFormat(i);
            String mime = f.getString(MediaFormat.KEY_MIME);
            if (mime != null && mime.startsWith("audio/")) {
                audioTrack = i;
                input = f;
                break;
            }
        }
        if (audioTrack < 0 || input == null) {
            extractor.release();
            throw new IllegalStateException("ملف الصوت مافيهوش مسار صوت");
        }
        extractor.selectTrack(audioTrack);
        if (startUs > 0) {
            try {
                extractor.seekTo(startUs, MediaExtractor.SEEK_TO_CLOSEST_SYNC);
            } catch (Exception ignored) {
            }
        }

        int sampleRate = input.containsKey(MediaFormat.KEY_SAMPLE_RATE)
                ? input.getInteger(MediaFormat.KEY_SAMPLE_RATE) : 44100;
        int channels = input.containsKey(MediaFormat.KEY_CHANNEL_COUNT)
                ? input.getInteger(MediaFormat.KEY_CHANNEL_COUNT) : 2;

        MediaCodec decoder = MediaCodec.createDecoderByType(input.getString(MediaFormat.KEY_MIME));
        MediaFormat aacFormat = MediaFormat.createAudioFormat("audio/mp4a-latm",
                sampleRate, channels);
        aacFormat.setInteger(MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC);
        aacFormat.setInteger(MediaFormat.KEY_BIT_RATE, 128_000);
        aacFormat.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 32_768);
        MediaCodec encoder = MediaCodec.createEncoderByType("audio/mp4a-latm");

        MediaFormat outFormat = null;
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        boolean sawInputEos = false;
        boolean sawOutputEos = false;
        try {
            decoder.configure(input, null, null, 0);
            decoder.start();
            encoder.configure(aacFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
            encoder.start();

            long trimUs = startUs;
            while (!sawOutputEos) {
                // 1) المقص: قراءة من الملف ودفعها للمُفكِّك.
                if (!sawInputEos) {
                    int inIndex = decoder.dequeueInputBuffer(10_000);
                    if (inIndex >= 0) {
                        ByteBuffer ib = decoder.getInputBuffer(inIndex);
                        int size = ib == null ? -1 : extractor.readSampleData(ib, 0);
                        long pts = extractor.getSampleTime();
                        if (size < 0 || pts >= trimUs + maxUs) {
                            decoder.queueInputBuffer(inIndex, 0, 0, 0,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                            sawInputEos = true;
                        } else {
                            decoder.queueInputBuffer(inIndex, 0, size, pts, 0);
                            extractor.advance();
                        }
                    }
                }

                // 2) PCM من المُفكِّك → المُرمِّز.
                int decIndex = decoder.dequeueOutputBuffer(info, 0);
                if (decIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    // إعدادات المُفكِّك بعد التغيير مش محتاجينها.
                } else if (decIndex >= 0) {
                    ByteBuffer pcm = decoder.getOutputBuffer(decIndex);
                    long pts = info.presentationTimeUs;
                    int pcmSize = info.size;
                    if (pcm != null && pcmSize > 0 && pts >= trimUs) {
                        int encIndex = encoder.dequeueInputBuffer(10_000);
                        if (encIndex >= 0) {
                            ByteBuffer encIn = encoder.getInputBuffer(encIndex);
                            if (encIn != null) {
                                encIn.clear();
                                pcm.position(info.offset);
                                pcm.limit(info.offset + pcmSize);
                                encIn.put(pcm);
                                encoder.queueInputBuffer(encIndex, 0, pcmSize, pts - trimUs, 0);
                            }
                        }
                    }
                    decoder.releaseOutputBuffer(decIndex, false);
                }

                // 3) AAC من المُرمِّز → العيّنات.
                while (true) {
                    int encOut = encoder.dequeueOutputBuffer(info, 0);
                    if (encOut == MediaCodec.INFO_TRY_AGAIN_LATER) break;
                    if (encOut == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        outFormat = encoder.getOutputFormat();
                        continue;
                    }
                    if (encOut < 0) continue;
                    if (info.size > 0 && outFormat != null && info.presentationTimeUs < maxUs) {
                        collect(encoder, encOut, info, out);
                    } else {
                        encoder.releaseOutputBuffer(encOut, false);
                    }
                    if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                        sawOutputEos = true;
                        break;
                    }
                }
                if (sawInputEos && sawOutputEos) break;
                if (sawInputEos) {
                    // خلص الإدخال: اطلب نهاية من المُرمِّز واقرأ الباقي.
                    int encIndex = encoder.dequeueInputBuffer(10_000);
                    if (encIndex >= 0) {
                        encoder.queueInputBuffer(encIndex, 0, 0, 0,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                    }
                }
            }
        } finally {
            try {
                decoder.stop();
            } catch (Exception ignored) {
            }
            decoder.release();
            try {
                encoder.stop();
            } catch (Exception ignored) {
            }
            encoder.release();
            extractor.release();
        }
        if (outFormat == null) throw new IllegalStateException("ترميز الصوت ما رجّعش إعدادات");
        if (out.isEmpty()) throw new IllegalStateException("مفيش صوت اترمّز من الملف");
        return outFormat;
    }

    private static void drawFrame(Canvas c, int w, int h, String text, float fontScale,
                                  int color, boolean goldFrame, int effect,
                                  String header, float progress,
                                  Bitmap scene, float sceneOpacity, String credit) {
        Paint bg = new Paint(Paint.ANTI_ALIAS_FLAG);
        bg.setShader(new LinearGradient(0, 0, 0, h, 0xFF0E1A2B, NAVY,
                Shader.TileMode.CLAMP));
        c.drawRect(0, 0, w, h, bg);

        if (scene != null && sceneOpacity > 0f) {
            Paint ip = new Paint(Paint.FILTER_BITMAP_FLAG | Paint.ANTI_ALIAS_FLAG);
            ip.setAlpha((int) (255 * Math.min(1f, sceneOpacity)));
            float sw = scene.getWidth(), sh = scene.getHeight();
            float scale = Math.max(w / sw, h / sh);
            float dw = sw * scale, dh = sh * scale;
            RectF dst = new RectF((w - dw) / 2f, (h - dh) / 2f, (w + dw) / 2f, (h + dh) / 2f);
            c.drawBitmap(scene, null, dst, ip);
        }

        if (goldFrame) {
            Paint frame = new Paint(Paint.ANTI_ALIAS_FLAG);
            frame.setStyle(Paint.Style.STROKE);
            frame.setStrokeWidth(Math.max(4f, w * 0.012f));
            frame.setColor(GOLD);
            float inset = w * 0.05f;
            c.drawRoundRect(new RectF(inset, inset, w - inset, h - inset),
                    w * 0.04f, w * 0.04f, frame);
        }

        if (header != null && !header.isEmpty()) {
            TextPaint hp = new TextPaint(Paint.ANTI_ALIAS_FLAG);
            hp.setColor(GOLD);
            hp.setTextSize(h * 0.035f);
            hp.setTextAlign(Paint.Align.CENTER);
            c.drawText(header, w / 2f, h * 0.09f, hp);
        }

        TextPaint tp = new TextPaint(Paint.ANTI_ALIAS_FLAG);
        tp.setColor(color);
        tp.setTextSize(h * 0.038f * fontScale);
        tp.setTypeface(Typeface.SERIF);
        float pad = w * 0.10f;
        StaticLayout layout = StaticLayout.Builder
                .obtain(text, 0, text.length(), tp, (int) (w - pad * 2))
                .setAlignment(Layout.Alignment.ALIGN_CENTER)
                .setLineSpacing(0f, 1.7f)
                .setIncludePad(true)
                .build();

        float alpha = 1f;
        float dy = 0f;
        float scale = 1f;
        float t = Math.min(1f, progress * 2f);
        switch (effect) {
            case 1:
                break;
            case 2:
                dy = (1f - t) * h * 0.08f;
                break;
            case 3:
                dy = -(1f - t) * h * 0.08f;
                break;
            case 6:
                scale = 0.9f + 0.1f * t;
                break;
            case 7:
                scale = 1.1f - 0.1f * t;
                break;
            default:
                alpha = Math.min(1f, progress * 2.5f);
                break;
        }
        tp.setAlpha((int) (255 * alpha));

        if (credit != null && !credit.isEmpty()) {
            TextPaint cp = new TextPaint(Paint.ANTI_ALIAS_FLAG);
            cp.setColor(0xFFB9C2CE);
            cp.setTextSize(h * 0.018f);
            cp.setTextAlign(Paint.Align.CENTER);
            c.drawText(credit, w / 2f, h - h * 0.035f, cp);
        }

        c.save();
        c.translate(w / 2f, h / 2f + dy);
        c.scale(scale, scale);
        c.translate(-w / 2f, -layout.getHeight() / 2f);
        layout.draw(c);
        c.restore();
    }
}
