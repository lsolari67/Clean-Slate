"""Clean Slate backend driver.

Builds the shared criterion/mechanism graph once, then runs the pathfinder
walker against three hardcoded fact sets and prints (and saves) each
traversal log as JSON matching the frontend's mock contract:

    { "steps": [ {node_id, type, status, detail, citation, next_step}, ... ] }

No LLM calls, no user input yet -- facts are hardcoded per milestone 1-3
scope. Run with:

    jac run main.jac
"""

import from graph { build_graph, pathfinder }
import from extract { extract }
import json;

glob FACTS_ELIGIBLE: dict[str, any] = {
    "probation_status": "completed",
    "fines_paid": True,
    "sentence_type": "probation",
    "currently_charged": False,
    "current_offense_level": "misdemeanor",
    "offense_category": "dui",
    "offense_value_usd": None,
    "priors_serious_violent_sex": False,
    "year": 2016
};

glob FACTS_BLOCKED: dict[str, any] = {
    "probation_status": "current",
    "fines_paid": True,
    "sentence_type": "probation",
    "currently_charged": False,
    "current_offense_level": "misdemeanor",
    "offense_category": "dui",
    "offense_value_usd": None,
    "priors_serious_violent_sex": False,
    "year": 2016
};

glob FACTS_CASCADE: dict[str, any] = {
    "probation_status": "completed",
    "fines_paid": True,
    "sentence_type": "probation",
    "currently_charged": False,
    "current_offense_level": "felony",
    "offense_category": "drug_possession",
    "offense_value_usd": None,
    "priors_serious_violent_sex": False,
    "year": 2016
};

"""Adult (18-20) minor-in-possession: fine paid, no probation granted.
Path: 1203.4 blocked (no probation to complete) -> 1203.4a fires on the
one-year clock -> cascade marks the conviction dismissed -> employment
application relief fires."""
glob FACTS_MIP: dict[str, any] = {
    "probation_status": "none",
    "fines_paid": True,
    "sentence_type": "fine",
    "currently_charged": False,
    "current_offense_level": "misdemeanor",
    "offense_category": "minor_in_possession",
    "offense_value_usd": None,
    "priors_serious_violent_sex": False,
    "year": 2022
};

def run_scenario(name: str, facts: dict[str, any]) -> None {
    result = root spawn pathfinder(facts=dict(facts));
    payload = {"steps": result.steps};
    print("\n=== " + name + " ===");
    print(json.dumps(payload, indent=2));
    with open("output/" + name + ".json", "w") as f {
        json.dump(payload, f, indent=2);
    }
}

with entry:__main__ {
    # Explicit rebuild: the persisted store may hold a graph encoded by an
    # older version of graph.jac; build_graph resets and rewires it.
    build_graph();
    run_scenario("eligible", FACTS_ELIGIBLE);
    run_scenario("blocked", FACTS_BLOCKED);
    run_scenario("cascade", FACTS_CASCADE);
    run_scenario("mip", FACTS_MIP);
}
