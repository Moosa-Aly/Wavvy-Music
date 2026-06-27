package com.wavvy.music.metadata

import org.jaudiotagger.audio.AudioFileIO
import org.jaudiotagger.tag.FieldKey
import java.io.File

class MetadataHandler {

    fun readTags(filePath: String): Map<String, String> {
        return try {
            val file = File(filePath)
            if (!file.exists()) return emptyMap()
            val audioFile = AudioFileIO.read(file)
            val tag = audioFile.tag ?: return emptyMap()

            mapOf(
                "title" to (tag.getFirst(FieldKey.TITLE) ?: ""),
                "artist" to (tag.getFirst(FieldKey.ARTIST) ?: ""),
                "album" to (tag.getFirst(FieldKey.ALBUM) ?: ""),
                "albumArtist" to (tag.getFirst(FieldKey.ALBUM_ARTIST) ?: ""),
                "genre" to (tag.getFirst(FieldKey.GENRE) ?: ""),
                "year" to (tag.getFirst(FieldKey.YEAR) ?: ""),
                "track" to (tag.getFirst(FieldKey.TRACK) ?: ""),
                "comment" to (tag.getFirst(FieldKey.COMMENT) ?: ""),
            )
        } catch (e: Exception) {
            emptyMap()
        }
    }

    fun writeTags(filePath: String, tags: Map<String, String>): Boolean {
        return try {
            val file = File(filePath)
            if (!file.exists()) return false

            val audioFile = AudioFileIO.read(file)
            val tag = audioFile.tag ?: audioFile.createDefaultTag()

            tags["title"]?.let { tag.setField(FieldKey.TITLE, it) }
            tags["artist"]?.let { tag.setField(FieldKey.ARTIST, it) }
            tags["album"]?.let { tag.setField(FieldKey.ALBUM, it) }
            tags["albumArtist"]?.let { tag.setField(FieldKey.ALBUM_ARTIST, it) }
            tags["genre"]?.let { tag.setField(FieldKey.GENRE, it) }
            tags["year"]?.let { tag.setField(FieldKey.YEAR, it) }
            tags["track"]?.let { tag.setField(FieldKey.TRACK, it) }

            audioFile.tag = tag
            AudioFileIO.write(audioFile)
            true
        } catch (e: Exception) {
            false
        }
    }
}
