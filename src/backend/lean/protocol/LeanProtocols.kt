package backend.lean.protocol

import prompt.PromptRenderer
import protocol.TaskProtocolRegistry
import java.nio.file.Path

/** Registers Lean protocols with separately owned backend and dataset templates. */
object LeanProtocols {
    fun create(datasetPromptDirectory: Path, promptDirectory: Path? = null): TaskProtocolRegistry {
        fun backend(name: String) = promptDirectory?.let { PromptRenderer(it.resolve(name)) }
            ?: PromptRenderer.fromResource("prompts/lean/v1/$name")
        fun dataset(name: String) = PromptRenderer(datasetPromptDirectory.resolve(name))
        return TaskProtocolRegistry(
            listOf(
                LeanProofProtocol(backend("lean-proof.md"), dataset("lean-proof.md"), backend("proof-response.md")),
                LeanDefinitionProtocol(backend("lean-definition.md"), dataset("lean-definition.md")),
                LeanDeclarationProtocol(backend("lean-declaration.md"), dataset("lean-declaration.md")),
                LeanStatementProtocol(backend("lean-statement.md"), dataset("lean-statement.md")),
            ),
        )
    }
}
