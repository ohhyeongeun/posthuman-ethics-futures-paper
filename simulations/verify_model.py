"""Reproducible multi-criteria scenario scoring and sensitivity analysis.

Evaluates the four speculative 2x2 scenarios from the working paper:
  S1: Fortress Steward     (Anthropocentric, Precautionary Heritage)
  S2: Promethean Guild     (Anthropocentric, Radical Remodeling)
  S3: Garden of Plural Selves (Pluralistic, Precautionary Heritage)
  S4: Synthetic Diaspora   (Pluralistic, Radical Remodeling)

Note: Scenario scores represent structured analytical judgments on a [0, 1]
scale used strictly for exploratory sensitivity testing under the Voros Futures
Cone / Schoemaker 2x2 framework. They are NOT empirical forecasts.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from typing import Dict, List, Tuple

import numpy as np

CRITERIA: List[str] = [
    "epistemic_openness",
    "heritage_continuity",
    "rights_inclusivity",
    "technological_resilience",
    "anti_coercion_safeguard",
]

BASELINE_WEIGHTS: Dict[str, float] = {
    "epistemic_openness": 0.22,
    "heritage_continuity": 0.18,
    "rights_inclusivity": 0.22,
    "technological_resilience": 0.18,
    "anti_coercion_safeguard": 0.20,
}

# Scenario criterion matrix (rows = scenarios, cols = CRITERIA)
# Each value in [0.0, 1.0] encodes a transparent qualitative rubrics assessment.
SCENARIO_SCORES: Dict[str, Dict[str, float]] = {
    "S1_Fortress_Steward": {
        "epistemic_openness": 0.35,
        "heritage_continuity": 0.90,
        "rights_inclusivity": 0.30,
        "technological_resilience": 0.45,
        "anti_coercion_safeguard": 0.55,
    },
    "S2_Promethean_Guild": {
        "epistemic_openness": 0.55,
        "heritage_continuity": 0.25,
        "rights_inclusivity": 0.35,
        "technological_resilience": 0.80,
        "anti_coercion_safeguard": 0.30,
    },
    "S3_Garden_of_Plural_Selves": {
        "epistemic_openness": 0.78,
        "heritage_continuity": 0.82,
        "rights_inclusivity": 0.85,
        "technological_resilience": 0.62,
        "anti_coercion_safeguard": 0.80,
    },
    "S4_Synthetic_Diaspora": {
        "epistemic_openness": 0.82,
        "heritage_continuity": 0.38,
        "rights_inclusivity": 0.88,
        "technological_resilience": 0.86,
        "anti_coercion_safeguard": 0.52,
    },
}


@dataclass(frozen=True)
class AnalysisResult:
    weighted_scores: Dict[str, float]
    ranking: List[Tuple[str, float]]
    win_probabilities: Dict[str, float]
    score_std: Dict[str, float]
    entropy_balance: float


def _normalize_weights(weights: Dict[str, float]) -> np.ndarray:
    vec = np.array([weights[c] for c in CRITERIA], dtype=float)
    if np.any(vec < 0):
        raise ValueError("Weights must be non-negative.")
    total = vec.sum()
    if total <= 0:
        raise ValueError("Sum of weights must be positive.")
    return vec / total


def compute_weighted_scores(
    scores: Dict[str, Dict[str, float]] = SCENARIO_SCORES,
    weights: Dict[str, float] = BASELINE_WEIGHTS,
) -> Dict[str, float]:
    w = _normalize_weights(weights)
    out: Dict[str, float] = {}
    for name, crit_map in scores.items():
        row = np.array([crit_map[c] for c in CRITERIA], dtype=float)
        if np.any((row < 0.0) | (row > 1.0)):
            raise ValueError(f"Scores for {name} must lie in [0, 1].")
        out[name] = float(np.dot(row, w))
    return out


def run_dirichlet_sensitivity(
    scores: Dict[str, Dict[str, float]] = SCENARIO_SCORES,
    alpha: float = 1.0,
    n_samples: int = 10_000,
    seed: int = 20261219,
) -> Tuple[Dict[str, float], Dict[str, float]]:
    """Monte Carlo sensitivity analysis over the weight simplex."""
    rng = np.random.default_rng(seed)
    names = list(scores.keys())
    matrix = np.array([[scores[n][c] for c in CRITERIA] for n in names], dtype=float)
    weight_draws = rng.dirichlet(np.full(len(CRITERIA), alpha), size=n_samples)
    sim_scores = weight_draws @ matrix.T  # shape: (n_samples, n_scenarios)

    winners = np.argmax(sim_scores, axis=1)
    win_probs = {names[i]: float(np.mean(winners == i)) for i in range(len(names))}
    stds = {names[i]: float(np.std(sim_scores[:, i], ddof=1)) for i in range(len(names))}
    return win_probs, stds


def run_analysis(seed: int = 20261219, n_samples: int = 10_000) -> AnalysisResult:
    weighted = compute_weighted_scores()
    ranking = sorted(weighted.items(), key=lambda kv: kv[1], reverse=True)
    win_probs, stds = run_dirichlet_sensitivity(n_samples=n_samples, seed=seed)
    w = _normalize_weights(BASELINE_WEIGHTS)
    entropy = float(-np.sum(w * np.log(w)) / np.log(len(w)))
    return AnalysisResult(
        weighted_scores=weighted,
        ranking=ranking,
        win_probabilities=win_probs,
        score_std=stds,
        entropy_balance=entropy,
    )


# --- pytest unit tests ---


def test_weights_sum_to_one() -> None:
    assert abs(sum(BASELINE_WEIGHTS.values()) - 1.0) < 1e-12


def test_scores_in_unit_interval() -> None:
    for scenario, vals in SCENARIO_SCORES.items():
        assert set(vals.keys()) == set(CRITERIA), f"Missing criteria in {scenario}"
        for crit, score in vals.items():
            assert 0.0 <= score <= 1.0, f"{scenario}.{crit}={score} out of [0,1]"


def test_win_probabilities_sum_to_one() -> None:
    res = run_analysis(n_samples=5_000, seed=42)
    assert abs(sum(res.win_probabilities.values()) - 1.0) < 1e-9


def test_baseline_ranking_deterministic() -> None:
    res_a = run_analysis(n_samples=4_000, seed=20261219)
    res_b = run_analysis(n_samples=4_000, seed=20261219)
    assert res_a.ranking == res_b.ranking
    assert res_a.win_probabilities == res_b.win_probabilities
    assert res_a.ranking[0][0] == "S3_Garden_of_Plural_Selves"


def test_no_single_scenario_universally_dominates() -> None:
    """Confirm trade-offs exist: no scenario scores highest on every criterion."""
    max_per_criterion = {
        c: max(SCENARIO_SCORES[s][c] for s in SCENARIO_SCORES) for c in CRITERIA
    }
    dominators = [
        s
        for s, vals in SCENARIO_SCORES.items()
        if all(vals[c] == max_per_criterion[c] for c in CRITERIA)
    ]
    assert dominators == []


if __name__ == "__main__":
    result = run_analysis()
    print(
        json.dumps(
            {
                "baseline_weights": BASELINE_WEIGHTS,
                "weight_entropy_balance": round(result.entropy_balance, 4),
                "weighted_scores": {k: round(v, 4) for k, v in result.weighted_scores.items()},
                "ranking": [(k, round(v, 4)) for k, v in result.ranking],
                "win_probabilities_dirichlet_10k": {
                    k: round(v, 4) for k, v in result.win_probabilities.items()
                },
                "score_std_dirichlet_10k": {k: round(v, 4) for k, v in result.score_std.items()},
            },
            indent=2,
        )
    )
