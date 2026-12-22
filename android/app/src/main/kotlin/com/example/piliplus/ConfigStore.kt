package com.example.piliplus

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.provider.MediaStore

/// 通过 MediaStore 在公共 Download 目录读写配置文件。
/// 文件由本应用创建，Android 10+ 无需任何存储权限。
object ConfigStore {
    private fun collection() = MediaStore.Files.getContentUri("external")

    private fun findUri(context: Context, name: String, dir: String): Uri? {
        val selection =
            "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.RELATIVE_PATH} = ?"
        context.contentResolver.query(
            collection(),
            arrayOf(MediaStore.MediaColumns._ID),
            selection,
            arrayOf(name, "$dir/"),
            null,
        ).use { c ->
            if (c != null && c.moveToFirst()) {
                return ContentUris.withAppendedId(collection(), c.getLong(0))
            }
        }
        return null
    }

    private fun pathOf(context: Context, uri: Uri): String? {
        context.contentResolver.query(
            uri,
            arrayOf(MediaStore.MediaColumns.DATA),
            null,
            null,
            null,
        ).use { c ->
            if (c != null && c.moveToFirst()) {
                return c.getString(0)
            }
        }
        return null
    }

    /// 确保文件存在（不存在则创建并写入默认内容），返回绝对路径。
    fun ensure(context: Context, name: String, dir: String, defaultContent: String): String? {
        var uri = findUri(context, name, dir)
        if (uri == null) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, "text/plain")
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$dir/")
            }
            uri = context.contentResolver.insert(collection(), values) ?: return null
            context.contentResolver.openOutputStream(uri)?.use {
                it.write(defaultContent.toByteArray())
            }
        }
        return pathOf(context, uri)
    }

    fun read(context: Context, name: String, dir: String): String? {
        val uri = findUri(context, name, dir) ?: return null
        return context.contentResolver.openInputStream(uri)?.use {
            String(it.readBytes())
        }
    }
}
