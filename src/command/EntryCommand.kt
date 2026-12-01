package command

import com.github.ajalt.clikt.command.SuspendingCliktCommand
import com.github.ajalt.clikt.parameters.options.versionOption

class EntryCommand : SuspendingCliktCommand("astrid") {
    init {
        versionOption(EntryCommand::class.java.`package`?.implementationVersion ?: "dev")
    }
    override suspend fun run() = Unit
}
