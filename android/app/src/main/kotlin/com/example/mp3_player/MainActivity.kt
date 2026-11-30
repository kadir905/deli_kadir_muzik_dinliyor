package com.example.mp3_player

import android.content.ContentUris
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "luma/music")
            .setMethodCallHandler { call, result ->
                if (call.method != "getSongs") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val projection = arrayOf(
                        MediaStore.Audio.Media._ID,
                        MediaStore.Audio.Media.TITLE,
                        MediaStore.Audio.Media.ARTIST,
                        MediaStore.Audio.Media.ALBUM,
                        MediaStore.Audio.Media.DURATION
                    )
                    val songs = mutableListOf<Map<String, Any>>()
                    contentResolver.query(
                        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                        projection,
                        MediaStore.Audio.Media.IS_MUSIC + " != 0",
                        null,
                        MediaStore.Audio.Media.TITLE + " COLLATE NOCASE ASC"
                    )?.use { cursor ->
                        val id = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                        val title = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                        val artist = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                        val album = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
                        val duration = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
                        while (cursor.moveToNext()) {
                            val mediaId = cursor.getLong(id)
                            val contentUri = ContentUris.withAppendedId(
                                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaId
                            ).toString()
                            songs.add(
                                mapOf(
                                    "id" to mediaId.toInt(),
                                    "title" to (cursor.getString(title)?.takeIf { it.isNotBlank() } ?: "İsimsiz müzik"),
                                    "artist" to (cursor.getString(artist)?.takeIf { it.isNotBlank() } ?: "Bilinmeyen sanatçı"),
                                    "album" to (cursor.getString(album)?.takeIf { it.isNotBlank() } ?: "Yerel müzik"),
                                    "data" to contentUri,
                                    "duration" to cursor.getLong(duration).coerceAtLeast(0L).coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
                                )
                            )
                        }
                    }
                    result.success(songs)
                } catch (_: Exception) {
                    result.error("MUSIC_QUERY_FAILED", "Müzik arşivi okunamadı.", null)
                }
            }
    }
}
