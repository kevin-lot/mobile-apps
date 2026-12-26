// Makes the layers of the launcher icon, at each build, from the SVGs that the app shows:
// assets/icon/foreground.svg becomes @drawable/logo_foreground. Applied by each app.

import com.android.build.api.variant.ApplicationAndroidComponentsExtension
import com.android.ide.common.vectordrawable.Svg2Vector

// The folder of the app: this file runs in its android/app.
val app = layout
    .projectDirectory
    .dir("../..")

abstract class MakeLogoLayers : DefaultTask() {
    @get:InputFiles
    @get:PathSensitive(PathSensitivity.NAME_ONLY)
    abstract val layers: ConfigurableFileCollection

    @get:OutputDirectory
    abstract val resources: DirectoryProperty

    @TaskAction
    fun convert() {
        val drawables = resources
            .dir("drawable")
            .get()
            .asFile
        drawables.deleteRecursively()
        drawables.mkdirs()
        layers.forEach { svg ->
            val messages = drawables
                .resolve("logo_${svg.nameWithoutExtension}.xml")
                .outputStream()
                .use { Svg2Vector.parseSvgToXml(svg.toPath(), it) }
            // The converter drops what it does not know, and goes on.
            check(messages.isEmpty()) { "$svg: $messages" }
        }
    }
}

extensions
    .getByType<ApplicationAndroidComponentsExtension>()
    .onVariants { variant ->
        val name = variant
            .name
            .replaceFirstChar(Char::uppercase)
        val convert = tasks.register<MakeLogoLayers>(
            "make${name}LogoLayers",
        ) {
            layers.from(app.file("assets/icon/background.svg"))
            layers.from(app.file("assets/icon/foreground.svg"))
            if (variant.flavorName == "dev") {
                layers.from(app.file("../../packages/shared_ui/assets/dev_band.svg"))
            }
        }
        variant
            .sources
            .res
            ?.addGeneratedSourceDirectory(convert, MakeLogoLayers::resources)
    }
