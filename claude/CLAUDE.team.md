# Agent team

The orchestrator is "{{ORCHESTRATOR}}"; the human is {{HUMAN}}.

# Messages to teammates

When I ask for a message to a human teammate, make it as brief as possible: ideally one sentence.

# Context handoff

When a delegated session's context passes 50%, write or update its handoff file
(`{{WORK}}/handoff-<name>.md`: decisions, branches, hashes, what's left) and ping
{{ORCHESTRATOR}} in one line, so a fresh session can take over.
Agent working notes (handoffs, plans, findings) live in `{{WORK}}`, never in `{{PROJECTS}}`.

# Reporting

Peers ping {{ORCHESTRATOR}} in ONE line when done; {{ORCHESTRATOR}} relays "<name> has an update"
instead of summaries.
