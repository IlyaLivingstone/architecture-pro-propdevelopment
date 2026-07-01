#!/usr/bin/env python3
"""Фильтрация Kubernetes audit.log — выделение подозрительных событий."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any, Callable

Event = dict[str, Any]
CheckResult = tuple[str, dict[str, Any]] | None


def load_events(path: Path) -> list[Event]:
    events: list[Event] = []
    with path.open(encoding="utf-8") as handle:
        for line_no, line in enumerate(handle, 1):
            line = line.strip()
            if not line:
                continue
            try:
                events.append(json.loads(line))
            except json.JSONDecodeError as err:
                print(f"WARN: строка {line_no}: {err}", file=sys.stderr)
    return events


def username(event: Event) -> str:
    return event.get("user", {}).get("username", "unknown")


def effective_user(event: Event) -> str:
    return event.get("impersonatedUser", {}).get("username") or username(event)


def status_code(event: Event) -> int:
    return int(event.get("responseStatus", {}).get("code", 0))


def dedupe_events(events: list[Event]) -> list[Event]:
    """Оставляем ResponseComplete при дублировании auditID."""
    by_id: dict[str, Event] = {}
    for event in events:
        audit_id = event.get("auditID")
        if not audit_id:
            by_id[f"__{id(event)}"] = event
            continue
        current = by_id.get(audit_id)
        if current is None or event.get("stage") == "ResponseComplete":
            by_id[audit_id] = event
    return list(by_id.values())


def is_bootstrap_rbac(event: Event) -> bool:
    obj = event.get("objectRef", {})
    if obj.get("resource") not in {"rolebindings", "clusterrolebindings"}:
        return False
    name = obj.get("name", "")
    labels = event.get("requestObject", {}).get("metadata", {}).get("labels", {})
    if labels.get("kubernetes.io/bootstrapping"):
        return True
    return name in {"cluster-admin", "kubeadm:cluster-admins", "minikube-rbac", "system:controller"}


def check_secrets(event: Event) -> CheckResult:
    obj = event.get("objectRef", {})
    if obj.get("resource") != "secrets" or event.get("verb") not in {"get", "list", "watch"}:
        return None
    actor = effective_user(event)
    if not actor.startswith("system:serviceaccount:secure-ops:"):
        return None
    if obj.get("namespace") != "kube-system":
        return None
    return ("secrets_access", {"response_code": status_code(event), "actor": actor})


def check_privileged_pod(event: Event) -> CheckResult:
    obj = event.get("objectRef", {})
    if obj.get("resource") != "pods" or event.get("verb") != "create":
        return None
    if obj.get("namespace") != "secure-ops":
        return None
    if username(event).startswith("system:"):
        return None
    for c in event.get("requestObject", {}).get("spec", {}).get("containers", []):
        if c.get("securityContext", {}).get("privileged") is True:
            return ("privileged_pod", {"response_code": status_code(event)})
    return None


def check_exec(event: Event) -> CheckResult:
    obj = event.get("objectRef", {})
    if obj.get("subresource") != "exec":
        return None
    if event.get("verb") not in {"create", "get"}:
        return None
    if obj.get("namespace") not in {"kube-system", "kube-public"}:
        return None
    if username(event).startswith("system:"):
        return None
    return ("exec", {"response_code": status_code(event)})


def check_rolebinding(event: Event) -> CheckResult:
    obj = event.get("objectRef", {})
    if obj.get("resource") not in {"rolebindings", "clusterrolebindings"}:
        return None
    if event.get("verb") != "create":
        return None
    if is_bootstrap_rbac(event):
        return None
    if obj.get("name") != "escalate-binding":
        return None
    role = event.get("requestObject", {}).get("roleRef", {}).get("name", "")
    if role not in {"cluster-admin", "admin"}:
        return None
    if username(event).startswith("system:"):
        return None
    return ("rolebinding", {"response_code": status_code(event), "role": role})


def check_audit_policy_delete(event: Event) -> CheckResult:
    if event.get("verb") != "delete":
        return None
    obj = event.get("objectRef", {})
    if obj.get("resource") != "configmaps" or obj.get("name") != "audit-policy":
        return None
    if username(event).startswith("system:"):
        return None
    return ("audit_policy_delete", {"response_code": status_code(event)})


CHECKS: list[Callable[[Event], CheckResult]] = [
    check_secrets,
    check_privileged_pod,
    check_exec,
    check_rolebinding,
    check_audit_policy_delete,
]


def dedupe_suspicious(suspicious: list[Event]) -> list[Event]:
    """Оставляем последнее событие при повторных прогонах симуляции."""
    best: dict[tuple, Event] = {}
    for event in suspicious:
        obj = event.get("objectRef", {})
        key = (
            tuple(event["_analysis"]["tags"]),
            obj.get("resource"),
            obj.get("namespace"),
            obj.get("name"),
            obj.get("subresource", ""),
            event["_analysis"].get("initiator", ""),
            event["_analysis"]["user"],
        )
        ts = event.get("requestReceivedTimestamp", "")
        prev = best.get(key)
        if prev is None or ts > prev.get("requestReceivedTimestamp", ""):
            best[key] = event
    return sorted(best.values(), key=lambda e: e.get("requestReceivedTimestamp", ""))


def analyse(events: list[Event]) -> dict[str, Any]:
    events = dedupe_events(events)
    summary = {
        "total_events": len(events),
        "secrets_access": 0,
        "privileged_pod": 0,
        "exec": 0,
        "rolebinding": 0,
        "audit_policy_delete": 0,
        "suspicious_events": 0,
    }
    suspicious: list[Event] = []

    for event in events:
        tags: list[str] = []
        details: dict[str, Any] = {}
        for check in CHECKS:
            result = check(event)
            if result:
                tag, info = result
                tags.append(tag)
                details[tag] = info
        if tags:
            copy = dict(event)
            copy["_analysis"] = {
                "tags": tags,
                "user": effective_user(event),
                "initiator": username(event),
                "namespace": event.get("objectRef", {}).get("namespace", ""),
                "timestamp": event.get("requestReceivedTimestamp"),
                "details": details,
            }
            suspicious.append(copy)

    suspicious = dedupe_suspicious(suspicious)
    for event in suspicious:
        for tag in event["_analysis"]["tags"]:
            summary[tag] += 1

    summary["suspicious_events"] = len(suspicious)
    return {"summary": summary, "events": suspicious}


def main() -> int:
    if len(sys.argv) < 2:
        print("Использование: filter-audit.py <audit.log> [audit-extract.json]", file=sys.stderr)
        return 1

    src = Path(sys.argv[1])
    dst = Path(sys.argv[2] if len(sys.argv) > 2 else "audit-extract.json")
    if not src.exists():
        print(f"Файл не найден: {src}", file=sys.stderr)
        return 1

    report = analyse(load_events(src))
    dst.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")

    s = report["summary"]
    print(
        f"Событий: {s['total_events']}, подозрительных: {s['suspicious_events']} "
        f"(secrets={s['secrets_access']}, privileged={s['privileged_pod']}, "
        f"exec={s['exec']}, rolebinding={s['rolebinding']}, audit_delete={s['audit_policy_delete']})"
    )
    print(f"Сохранено: {dst}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
