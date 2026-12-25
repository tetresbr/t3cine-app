package org.moonfin.androidtv

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** t3cine: provider próprio, para não chocar com os dos plugins. */
class InstalarApkProvider : FileProvider()

/** t3cine: abre o instalador do Android com o APK descarregado pela app. */
class Instalador(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "pt.t3cine/instalar"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (call.method != "instalar" || path == null) {
            result.notImplemented()
            return
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !context.packageManager.canRequestPackageInstalls() &&
                abrirPermissao()
            ) {
                result.success("permissao")
                return
            }
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.instalar", File(path))
            context.startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, "application/vnd.android.package-archive")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            result.success("ok")
        } catch (e: Exception) {
            result.error("instalar", e.message, null)
        }
    }

    /** Há TVs sem este ecrã; aí segue para o instalador, que pede ele próprio. */
    private fun abrirPermissao(): Boolean = try {
        context.startActivity(
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        true
    } catch (e: Exception) {
        false
    }
}
