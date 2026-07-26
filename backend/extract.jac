"""Stub fact extraction -- keyword/regex matching, no LLM yet.

Produces the same fact shape `pathfinder` evaluates against, plus a couple
of display-only fields (`year`, `current_status`) the frontend's fact chips
show. Replace the body of `extract` with a `by llm()` call in the next
phase; the output contract stays the same.
"""

import re;

glob PROP47_CATEGORIES: dict[str, list[str]] = {
    "drug_possession": ["drug possession", "possession of a controlled substance", "possession"],
    "theft": ["petty theft", "theft"],
    "shoplifting": ["shoplifting"],
    "receiving_stolen_property": ["receiving stolen property", "stolen property"],
    "check_forgery": ["check forgery", "forged check", "forging a check"],
    "bad_checks": ["bad check", "insufficient funds check"]
};

def guess_offense_category(text: str) -> str {
    for (category, phrases) in PROP47_CATEGORIES.items() {
        for phrase in phrases {
            if phrase in text {
                return category;
            }
        }
    }
    if "dui" in text or "driving under the influence" in text {
        return "dui";
    }
    return "other";
}

def guess_dollar_value(text: str) -> any {
    m = re.search(r"\$\s?([\d,]+)", text);
    if m {
        return float(m.group(1).replace(",", ""));
    }
    return None;
}

def guess_year(text: str) -> any {
    m = re.search(r"\b(19|20)\d{2}\b", text);
    if m {
        return int(m.group(0));
    }
    return None;
}

"""True if a positive phrase appears without a covering negative phrase.
Negative phrases win first since a positive phrase's substring (e.g. "new
charge") appears inside its own negation ("no new charges since").
"""
def negated_phrase_flag(t: str, positive: list[str], negative: list[str]) -> bool {
    if any(phrase in t for phrase in negative) {
        return False;
    }
    return any(phrase in t for phrase in positive);
}

walker:pub extract {
    has text: str = "";

    can run with Root entry {
        t = self.text.lower();

        currently_charged = negated_phrase_flag(
            t,
            positive=["new charge", "currently charged", "pending charge", "recently arrested"],
            negative=["no new charge", "no charges since", "no pending charge", "without new charge"]
        );
        probation_status = "current" if negated_phrase_flag(
            t,
            positive=["still on probation", "currently on probation", "active probation", "on probation now"],
            negative=["completed probation", "finished probation", "off probation"]
        ) else "completed";
        sentence_type = "state_prison" if negated_phrase_flag(
            t,
            positive=["state prison", "prison sentence", "served prison time"],
            negative=["no state prison", "no prison sentence", "never served prison", "did not serve prison"]
        ) else "probation";
        priors_serious_violent_sex = negated_phrase_flag(
            t,
            positive=["prior violent", "prior serious felony", "prior sex offense", "violent priors"],
            negative=["no prior violent", "no prior serious", "no violent priors", "no priors"]
        );
        if "felony" in t {
            current_offense_level = "felony";
        } elif "misdemeanor" in t {
            current_offense_level = "misdemeanor";
        } else {
            current_offense_level = "felony";
        }

        facts = {
            "probation_status": probation_status,
            "fines_paid": not ("unpaid fine" in t or "owes restitution" in t or "outstanding fine" in t),
            "sentence_type": sentence_type,
            "currently_charged": currently_charged,
            "current_offense_level": current_offense_level,
            "offense_category": guess_offense_category(t),
            "offense_value_usd": guess_dollar_value(t),
            "priors_serious_violent_sex": priors_serious_violent_sex,
            "year": guess_year(t),
            "current_status": "Currently facing new charges" if currently_charged else "No new charges"
        };
        report facts;
    }
}
