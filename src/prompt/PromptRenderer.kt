package prompt

import java.nio.charset.StandardCharsets
import java.nio.file.Path
import kotlin.io.path.readText

/** Renders a versioned prompt template without expanding task content as placeholders. */
class PromptRenderer private constructor(
    private val sourceDescription: String,
    private val loadTemplate: () -> String,
) {
    constructor(templatePath: Path) : this(templatePath.toString(), { templatePath.readText() })

    fun render(values: Map<String, String>): String {
        val template = loadTemplate()

        return placeholder.replace(template) { match ->
            val name = match.groupValues[1]
            values[name]
                ?: throw IllegalArgumentException(
                    "prompt template requires a value for $name: $sourceDescription",
                )
        }
    }

    companion object {
        private val placeholder = Regex("""\{\{([A-Z][A-Z0-9_]*)}}""")

        /** Loads a runner-owned prompt template bundled on the classpath. */
        fun fromResource(
            resourcePath: String,
            classLoader: ClassLoader = PromptRenderer::class.java.classLoader,
        ): PromptRenderer {
            val normalised = resourcePath.removePrefix("/")
            return PromptRenderer("classpath:$normalised") {
                val stream = classLoader.getResourceAsStream(normalised)
                    ?: throw IllegalStateException("bundled prompt resource not found: $normalised")
                stream.bufferedReader(StandardCharsets.UTF_8).use { it.readText() }
            }
        }
    }
}
