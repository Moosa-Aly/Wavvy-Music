package com.wavvy.music.metadata

import org.jaudiotagger.audio.AudioFileIO
import org.jaudiotagger.tag.FieldKey
import org.jaudiotagger.tag.images.ArtworkFactory
import java.io.File
import java.nio.file.Files
import java.nio.file.StandardCopyOption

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

    fun readCoverArt(filePath: String): ByteArray? {
        return try {
            val file = File(filePath)
            if (!file.exists()) return null
            val audioFile = AudioFileIO.read(file)
            val tag = audioFile.tag ?: return null
            val artwork = tag.firstArtwork ?: return null
            artwork.binaryData
        } catch (e: Exception) {
            null
        }
    }

    fun writeTags(filePath: String, tags: Map<String, String>): Boolean {
        return safeModify(filePath) { file ->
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
        }
    }

    fun writeCoverArt(filePath: String, coverFilePath: String): Boolean {
        return safeModify(filePath) { file ->
            val coverFile = File(coverFilePath)
            if (!coverFile.exists()) return@safeModify false

            val audioFile = AudioFileIO.read(file)
            val tag = audioFile.tag ?: audioFile.createDefaultTag()

            val artwork = ArtworkFactory.createArtworkFromFile(coverFile)
            tag.deleteArtworkField()
            tag.setField(artwork)

            audioFile.tag = tag
            AudioFileIO.write(audioFile)
            true
        }
    }

    private fun safeModify(originalPath: String, modifier: (File) -> Boolean): Boolean {
        val originalFile = File(originalPath)
        if (!originalFile.exists()) return false

        return try {
            // Try modifying directly first (works on older Androids or if app owns the file)
            if (modifier(originalFile)) {
                return true
            }
            false
        } catch (e: Exception) {
            // Fallback: Copy to cache, modify, copy back (helps bypass some Scoped Storage restrictions)
            try {
                val tempFile = File.createTempFile("wavvy_temp_", ".mp3")
                Files.copy(originalFile.toPath(), tempFile.toPath(), StandardCopyOption.REPLACE_EXISTING)

                if (modifier(tempFile)) {
                    Files.copy(tempFile.toPath(), originalFile.toPath(), StandardCopyOption.REPLACE_EXISTING)
                    tempFile.delete()
                    true
                } else {
                    tempFile.delete()
                    false
                }
            } catch (fallbackEx: Exception) {
                false
            }
        }
    }
}
