"""Clean Slate graph core: criterion-first eligibility model.

Mechanisms (statutory relief pathways) do not own their own decision trees.
Instead every mechanism points back at a shared pool of `criterion` nodes
via `eligibility` edges, and a mechanism that fires can rewrite a criterion
via a `cascade` edge -- which is what lets granting one mechanism reopen
eligibility for another.
"""

node criterion {
    has id: str,
        label: str,
        kind: str,
        satisfied: str = "unknown";
}

node mechanism {
    has id: str,
        label: str,
        citation: str,
        next_step: str,
        status: str = "unreached";
}

edge eligibility {
    has requirement: str = "";
}

edge cascade {
    has effect: str = "";
}

"""Map a raw fact dict to a criterion's tri-state satisfaction."""
def evaluate_criterion(kind: str, facts: dict[str, any]) -> str {
    if kind == "probation_completed" {
        v = facts.get("probation_status");
        if v is None { return "unknown"; }
        return "true" if v == "completed" else "false";
    } elif kind == "fines_restitution_paid" {
        v = facts.get("fines_paid");
        if v is None { return "unknown"; }
        return "true" if v else "false";
    } elif kind == "sentence_type" {
        v = facts.get("sentence_type");
        if v is None { return "unknown"; }
        return "true" if v != "state_prison" else "false";
    } elif kind == "currently_charged" {
        v = facts.get("currently_charged");
        if v is None { return "unknown"; }
        return "false" if v else "true";
    } elif kind == "current_offense_level" {
        v = facts.get("current_offense_level");
        if v is None { return "unknown"; }
        return "true" if v == "misdemeanor" else "false";
    } elif kind == "offense_category" {
        v = facts.get("offense_category");
        if v is None { return "unknown"; }
        eligible_categories = [
            "drug_possession",
            "theft",
            "receiving_stolen_property",
            "shoplifting",
            "check_forgery",
            "bad_checks"
        ];
        return "true" if v in eligible_categories else "false";
    } elif kind == "dollar_threshold" {
        v = facts.get("offense_value_usd");
        # TODO: verify the $950 threshold against the official Courts
        # Prop 47 PDF before demo -- not yet confirmed.
        if v is None { return "true"; }
        return "true" if v < 950 else "false";
    } elif kind == "prior_serious_violent_sex_flag" {
        v = facts.get("priors_serious_violent_sex");
        if v is None { return "unknown"; }
        return "false" if v else "true";
    }
    return "unknown";
}

def criterion_detail(c: criterion) -> str {
    if c.satisfied == "true" {
        return f"{c.label} -- confirmed.";
    } elif c.satisfied == "false" {
        return f"{c.label} -- not met.";
    }
    return f"{c.label} -- insufficient information.";
}

"""Mark each mechanism eligible/blocked from its incoming eligibility
edges, then follow cascade edges of newly-fired mechanisms and
re-evaluate downstream mechanisms. Capped at 3 passes since cascade
edges create cycles by design.
"""
def evaluate_mechanisms(facts: dict[str, any]) -> list[dict[str, any]] {
    log: list[dict[str, any]] = [];
    changed = True;
    passes = 0;
    while changed and passes < 3 {
        changed = False;
        passes += 1;
        mechanisms = [root-->[?:mechanism]];
        for m in mechanisms {
            sources = [m<-:eligibility:<-[?:criterion]];
            unmet = [c for c in sources if c.satisfied != "true"];
            if not unmet {
                if m.status != "eligible" {
                    m.status = "eligible";
                    log.append({
                        "node_id": m.id,
                        "type": "mechanism",
                        "status": "fired",
                        "detail": f"All {len(sources)} criteria satisfied.",
                        "citation": m.citation,
                        "next_step": m.next_step
                    });
                    cascade_targets = [m->:cascade:->[?:criterion]];
                    for target in cascade_targets {
                        edges = [edge m->:cascade:->target];
                        effect_desc = edges[0].effect if edges else "";
                        if m.id == "m_prop_47" and target.kind == "current_offense_level" {
                            facts["current_offense_level"] = "misdemeanor";
                        }
                        target.satisfied = evaluate_criterion(target.kind, facts);
                        log.append({
                            "node_id": target.id,
                            "type": "criterion",
                            "status": "fired",
                            "detail": f"Cascade from {m.label}: {effect_desc}",
                            "citation": None,
                            "next_step": None
                        });
                        changed = True;
                    }
                }
            } else {
                if m.status != "blocked" {
                    m.status = "blocked";
                    blocker = unmet[0];
                    log.append({
                        "node_id": m.id,
                        "type": "mechanism",
                        "status": "blocked",
                        "detail": f"Blocked by unmet criterion: {blocker.label} (currently {blocker.satisfied}).",
                        "citation": m.citation,
                        "next_step": None
                    });
                }
            }
        }
    }
    return log;
}

"""Wire the shared criterion/mechanism graph under root. Call once
per process -- calling twice would duplicate nodes.
"""
def build_graph {
    c_probation = criterion(
        id="c_probation_completed", label="Probation completed", kind="probation_completed"
    );
    c_fines = criterion(
        id="c_fines_paid", label="Fines and restitution paid", kind="fines_restitution_paid"
    );
    c_no_prison = criterion(
        id="c_no_state_prison",
        label="No state prison sentence for this offense",
        kind="sentence_type"
    );
    c_not_charged = criterion(
        id="c_not_currently_charged",
        label="Not currently charged with an offense",
        kind="currently_charged"
    );
    c_offense_level = criterion(
        id="c_current_offense_level",
        label="Current offense level is a misdemeanor",
        kind="current_offense_level"
    );
    c_offense_category = criterion(
        id="c_offense_category",
        label="Offense is a Prop 47-eligible category",
        kind="offense_category"
    );
    c_dollar_threshold = criterion(
        id="c_dollar_threshold",
        label="Property value under $950 (TODO: verify threshold)",
        kind="dollar_threshold"
    );
    c_no_serious_priors = criterion(
        id="c_no_serious_violent_sex_priors",
        label="No prior serious/violent/sex offense",
        kind="prior_serious_violent_sex_flag"
    );

    for c in [
        c_probation, c_fines, c_no_prison, c_not_charged, c_offense_level,
        c_offense_category, c_dollar_threshold, c_no_serious_priors
    ] {
        root ++> c;
    }

    m_1203_4 = mechanism(
        id="m_pc_1203_4",
        label="PC 1203.4 Dismissal",
        citation="Cal. Penal Code § 1203.4; Judicial Council forms CR-180/CR-181",
        next_step="File form CR-180 (Petition for Dismissal) with the superior court in the county of conviction, or contact a legal aid clinic."
    );
    m_prop47 = mechanism(
        id="m_prop_47",
        label="Prop 47 Reduction",
        citation="Cal. Penal Code § 1170.18 (Proposition 47)",
        next_step="File a Prop 47 petition for reduction to a misdemeanor with the superior court in the county of conviction."
    );
    root ++> m_1203_4;
    root ++> m_prop47;

    c_probation +>:eligibility(requirement="must be true"):+> m_1203_4;
    c_fines +>:eligibility(requirement="must be true"):+> m_1203_4;
    c_no_prison +>:eligibility(requirement="must not be a state prison sentence"):+> m_1203_4;
    c_not_charged +>:eligibility(requirement="must be false (not currently charged)"):+> m_1203_4;
    c_offense_level +>:eligibility(requirement="must be misdemeanor"):+> m_1203_4;

    c_offense_category +>:eligibility(requirement="must be a Prop 47-eligible category"):+> m_prop47;
    c_dollar_threshold +>:eligibility(requirement="must be under $950 or not applicable"):+> m_prop47;
    c_no_serious_priors +>:eligibility(requirement="must be true (no disqualifying priors)"):+> m_prop47;

    m_prop47 +>:cascade(effect="sets current_offense_level = misdemeanor"):+> c_offense_level;
}

walker:pub pathfinder {
    has facts: dict[str, any] = {},
        steps: list[dict[str, any]] = [];

    can start with Root entry {
        # The graph outlives a single run (repeat scenarios in main.jac,
        # served walkers via `jac start`), and evaluate_mechanisms only logs
        # status *changes* -- stale status from a prior run would suppress
        # this run's blocked/fired log entries.
        for m in [-->[?:mechanism]] {
            m.status = "unreached";
        }
        visit [-->[?:criterion]] else {
            build_graph();
            visit [-->[?:criterion]];
        }
    }

    can stamp with criterion entry {
        here.satisfied = evaluate_criterion(here.kind, self.facts);
        self.steps.append({
            "node_id": here.id,
            "type": "criterion",
            "status": "fired" if here.satisfied == "true" else "blocked",
            "detail": criterion_detail(here),
            "citation": None,
            "next_step": None
        });
    }

    can deliver with Root exit {
        self.steps += evaluate_mechanisms(self.facts);
        report self.steps;
    }
}
