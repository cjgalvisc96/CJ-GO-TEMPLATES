"""Estimate what a plan costs per month, and check its tags: no account, no login.

    terraform show -json plan | python infra/cost.py dev

Prices, budgets and required tags are in cost.toml. Exits with 1 over budget or without a tag.
"""

import json
import sys
import tomllib
from pathlib import Path
from typing import Any

HOURS = 730  # per month


def monthly_cost(kind: str, values: dict[str, Any], rules: dict[str, Any]) -> float | None:
    """The fixed cost of one resource; None when it has none, or it depends on use."""
    hourly, monthly = rules["hourly"], rules["monthly"]
    match kind:
        case "aws_nat_gateway":
            return HOURS * hourly["nat_gateway"]
        case "aws_eip":
            return HOURS * hourly["public_ip"]
        case "aws_lb":
            # One public address per zone.
            return HOURS * (hourly["load_balancer"] + 2 * hourly["public_ip"])
        case "aws_eks_cluster":
            return HOURS * hourly["eks_cluster"]
        case "aws_secretsmanager_secret":
            return monthly["secret"]
        case "aws_db_instance":
            copies = 2 if values.get("multi_az") else 1
            instance = hourly["database"][f"{values['engine']} {values['instance_class']}"]
            storage = values["allocated_storage"] * monthly["database_gb"]
            return copies * (HOURS * instance + storage)
        case "aws_docdb_cluster_instance":
            return HOURS * hourly["database"][f"docdb {values['instance_class']}"]
    return None


def estimate(plan: dict[str, Any], rules: dict[str, Any]) -> dict[str, float]:
    resources = [
        change
        for change in plan["resource_changes"]
        if change["mode"] == "managed" and change["change"]["after"]
    ]
    costs: dict[str, float] = {}
    for resource in resources:
        kind, values = resource["type"], resource["change"]["after"]
        if cost := monthly_cost(kind, values, rules):
            note = " (its nodes are billed on top)" if kind == "aws_eks_cluster" else ""
            costs[resource["address"] + note] = cost

    # Some costs need two resources: how many copies run, and the size of each.
    def after(kind: str, name: str | None = None) -> list[dict[str, Any]]:
        found = [r for r in resources if r["type"] == kind and (name is None or r["name"] == name)]
        return [r["change"]["after"] for r in found]

    hourly = rules["hourly"]
    for service in after("aws_ecs_service"):
        task = after("aws_ecs_task_definition", "api")[0]
        vcpu, memory = int(task["cpu"]) / 1024, int(task["memory"]) / 1024
        size = vcpu * hourly["fargate_vcpu"] + memory * hourly["fargate_gb"]
        costs["aws_ecs_service.api (at its minimum)"] = HOURS * size * service["desired_count"]
    for cluster in after("aws_rds_cluster"):
        units = cluster["serverlessv2_scaling_configuration"][0]["min_capacity"]
        copies = len(after("aws_rds_cluster_instance"))
        label = f"Aurora {cluster['cluster_identifier']} (at its minimum)"
        costs[label] = HOURS * units * copies * hourly["aurora_acu"]
    return costs


def missing_tags(plan: dict[str, Any], required: list[str]) -> list[str]:
    problems = []
    for change in plan["resource_changes"]:
        after = change["change"]["after"] or {}
        if change["mode"] == "managed" and "tags_all" in after:
            absent = [tag for tag in required if not (after["tags_all"] or {}).get(tag)]
            if absent:
                problems.append(f"{change['address']}: {', '.join(absent)}")
    return problems


def main(environment: str) -> int:
    rules = tomllib.loads(Path(__file__).with_name("cost.toml").read_text())
    plan = json.load(sys.stdin)
    try:
        costs = estimate(plan, rules)
    except KeyError as missing:
        print(f"cost.toml has no price for {missing}: add it, so the estimate is complete.")
        return 1
    for name, cost in sorted(costs.items(), key=lambda item: -item[1]):
        print(f"{cost:10.2f}  {name}")
    total, budget = sum(costs.values()), rules["budget"].get(environment)
    print(f"{total:10.2f}  USD per month, plus traffic, logs, backups and growth")

    failed = False
    if budget is not None and total > budget:
        print(f"Over the budget of {budget} for {environment} (infra/cost.toml).")
        failed = True
    for problem in missing_tags(plan, rules["tags"]["required"]):
        print(f"Missing tags on {problem}")
        failed = True
    return int(failed)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
