"""Team settings: config.json at the repo root, or the file named by $AGENT_TEAM_CONFIG."""
import json
import os
import pathlib
import re

REPO = pathlib.Path(__file__).resolve().parent.parent
BIN = REPO / "bin"


def _load():
    path = pathlib.Path(os.environ.get("AGENT_TEAM_CONFIG") or REPO / "config.json").expanduser()
    if not path.is_file():
        raise SystemExit(f"agent-team config missing: {path} (copy config.example.json)")
    return json.loads(path.read_text())


CFG = _load()
PROJECTS = pathlib.Path(CFG["paths"]["projects"]).expanduser()
WORK = pathlib.Path(CFG["paths"]["work"]).expanduser()
STATE = pathlib.Path(CFG["paths"].get("state", "~/.config/agent-team")).expanduser()
AUTOSTART = STATE / "autostart"

TEAM = CFG["team"]
ORCHESTRATOR = TEAM["orchestrator"]
WORKERS = TEAM["workers"]
REVIEWER = TEAM["reviewer"]
ACCEPTANCE = TEAM["acceptance"]
EXPLAINER = TEAM.get("explainer", "Masters")
EXPLAINER_SKILL = TEAM.get("explainer_skill", "masters")
SELF_QA = TEAM.get("self_qa", "Taub")
SELF_QA_SKILL = TEAM.get("self_qa_skill", "taub")
HUMAN = TEAM.get("human", "you")
GROUP_NAME = TEAM.get("group_name", "Agent team")
GROUP_COLOR = TEAM.get("group_color", "blue")

BITBUCKET_WORKSPACE = CFG["bitbucket"]["workspace"]
JIRA = CFG["jira"]
JIRA_BROWSE = f"https://{JIRA['site']}/browse/"
WARP_BINARY = CFG["terminal"]["warp_binary"]

# One marker for every queued session; it names only a token, the command lives under AUTOSTART.
MARKER = ".agent-autostart"


def reviewer_name(pr, k=1):
    return f"{REVIEWER} PR-{pr}" + ("" if k == 1 else f" #{k}")


REVIEWER_RE = re.compile(rf"^{re.escape(REVIEWER)} PR-\d+( #\d+)?$")
ACCEPTANCE_RE = re.compile(rf"^{re.escape(ACCEPTANCE)} [A-Z][A-Z0-9]+-\d+( #\d+)?$")


def dir_prefix(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") + "-"


ACCEPTANCE_DIR_PREFIX = dir_prefix(ACCEPTANCE)

# Sessions opened per Jira key ("<Name> <KEY>"), each in a <name>-<KEY> folder under WORK.
KEYED = [ACCEPTANCE, EXPLAINER, SELF_QA]
_KEYED_ALT = "|".join(re.escape(n) for n in KEYED)
KEYED_RE = re.compile(rf"^(?:{_KEYED_ALT}) [A-Z][A-Z0-9]+-\d+( #\d+)?$")
KEYED_DIR_RE = re.compile(rf"^(?:{'|'.join(re.escape(dir_prefix(n)) for n in KEYED)})[A-Z][A-Z0-9]+-\d+(-\d+)?$")


def handoff_path(name):
    return WORK / f"handoff-{re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')}.md"
