package backend.lean

import backend.FormalisationBackend
import backend.lean.evaluation.*
import backend.lean.protocol.LeanProtocols
import backend.lean.workspace.LeanTaskWorkspaceFactory
import evaluation.TaskEvaluatorRegistry
import java.nio.file.Path

/** Wires Lean services without imposing a dataset or model provider on the runner. */
class LeanBackend(
    environmentRoot: Path,
    datasetRoot: Path,
    evaluationRoot: Path = environmentRoot.resolve("private/evaluation"),
    promptRoot: Path? = null,
) : FormalisationBackend {
    override val id = "lean"
    override val protocols = LeanProtocols.create(datasetRoot.resolve("prompts/v1"), promptRoot?.resolve("lean/v1"))
    private val sources = LeanSemanticSourceBuilder()
    override val workspaceFactory = LeanTaskWorkspaceFactory(
        environmentRoot, datasetRoot, promptRoot = promptRoot,
        evaluationRoot = evaluationRoot, semanticSources = sources
    )
    private val semantic = LeanSemanticEvaluator(
        LeanLakeProcess(environmentRoot, inheritLeanPath = false),
        LeanSemanticContractReader(evaluationRoot), sources, verifyContext = { workspaceFactory.prepare(it) })
    override val evaluators = TaskEvaluatorRegistry(
        listOf(
            LeanProofEvaluator(LeanLakeProcess(environmentRoot)),
            IsolatedLeanSemanticEvaluator(semantic, workspaceFactory)
        )
    )
}
