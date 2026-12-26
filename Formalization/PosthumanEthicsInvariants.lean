/-
  PosthumanEthicsInvariants.lean
  ==============================
  Pure core Lean 4 formalization of the multi-criteria social-choice,
  simplex-weight normalization, expected-utility dominance, and scenario
  non-dominance invariants in `simulations/verify_model.py`.

  Design fidelity:
  - Exact integer-scaled weights (basis points summing to 10,000) and
    exact scenario rubric scores on `[0, 100]` (percent representation of `[0, 1]`).
  - Zero Mathlib dependency, zero floating-point approximations,
    zero `sorry`, zero custom `axiom`.

  Author: Hyeon-Geun Oh (오현근)
  Affiliation: Department of Land Management, College of Humanities and Social Sciences, Cheongju University
  ORCID: https://orcid.org/0009-0007-6327-2520
  License: MIT
-/

namespace PosthumanEthics

/-- Sum of a list of natural numbers. -/
def sumList : List Nat → Nat
  | []      => 0
  | x :: xs => x + sumList xs

/-- Exact weighted dot product `Σ w_i * s_i`. -/
def dot : List Nat → List Nat → Nat
  | [],      _       => 0
  | _,       []      => 0
  | w :: ws, s :: ss => w * s + dot ws ss

/-- Baseline weight vector (basis points summing to 10,000) from `BASELINE_WEIGHTS`. -/
def baselineWeights : List Nat := [2200, 1800, 2200, 1800, 2000]

/-- Scenario criterion matrices (percent `[0, 100]` = `[0, 1] * 100`) from `SCENARIO_SCORES`.
    Order: epistemic_openness, heritage_continuity, rights_inclusivity,
           technological_resilience, anti_coercion_safeguard. -/
def s1FortressSteward     : List Nat := [35, 90, 30, 45, 55]
def s2PrometheanGuild     : List Nat := [55, 25, 35, 80, 30]
def s3GardenOfPluralSelves: List Nat := [78, 82, 85, 62, 80]
def s4SyntheticDiaspora   : List Nat := [82, 38, 88, 86, 52]

/-- Baseline weights are exactly normalized (`Σ w_i = 1.0000`). -/
theorem baselineWeights_normalized : sumList baselineWeights = 10000 := by
  decide

/-- All elements of a list are bounded above by `M`. -/
def AllLe (M : Nat) : List Nat → Prop
  | []      => True
  | x :: xs => x ≤ M ∧ AllLe M xs

/-- Pointwise dominance `s1_i ≤ s2_i` for every criterion. -/
def PointwiseLe : List Nat → List Nat → Prop
  | [],      []      => True
  | x :: xs, y :: ys => x ≤ y ∧ PointwiseLe xs ys
  | _,       _       => False

/-! ### 1. Simplex / Expected-Utility Bounding & Dominance Invariants -/

/-- For any non-negative weight vector `w` and scores bounded in `[0, M]`,
    the weighted expected utility lies in `[0, M * Σ w_i]`. -/
theorem dot_le_mul_sum {M : Nat} : ∀ (w s : List Nat),
    AllLe M s → dot w s ≤ M * sumList w
  | [],      _,       _ => by simp [dot, sumList]
  | _ :: _,  [],      _ => by simp [dot, sumList]
  | w :: ws, s :: ss, ⟨hs, hss⟩ => by
    simp only [dot, sumList]
    have hhead : w * s ≤ M * w := by
      have := Nat.mul_le_mul_left w hs
      rw [Nat.mul_comm w M] at this
      exact this
    have htail : dot ws ss ≤ M * sumList ws := dot_le_mul_sum ws ss hss
    rw [Nat.mul_add]
    omega

/-- Convex-combination bound: when `w` is normalized (`Σ w_i = W`) and scores
    are in `[0, 100]`, the weighted score lies in `[0, 100 * W]`. -/
theorem weightedScore_bounds {w s : List Nat} {W : Nat}
    (hw : sumList w = W) (hs : AllLe 100 s) :
    0 ≤ dot w s ∧ dot w s ≤ 100 * W := by
  constructor
  · exact Nat.zero_le _
  · have h := dot_le_mul_sum w s hs
    rw [hw] at h
    exact h

/-- Expected-utility monotonicity (Pareto dominance):
    if scenario `s2` weakly dominates `s1` on every criterion, then for ANY
    weight vector on the Dirichlet simplex, `dot w s1 ≤ dot w s2`. -/
theorem dot_mono_scores : ∀ (w s1 s2 : List Nat),
    PointwiseLe s1 s2 → dot w s1 ≤ dot w s2
  | [],      _,       _,       _ => by simp [dot]
  | _ :: _,  [],      [],      _ => by simp [dot]
  | _ :: _,  _ :: _,  [],      h => False.elim h
  | _ :: _,  [],      _ :: _,  h => False.elim h
  | w :: ws, x :: xs, y :: ys, ⟨hxy, htail⟩ => by
    simp only [dot]
    have hhead : w * x ≤ w * y := Nat.mul_le_mul_left w hxy
    have hrest : dot ws xs ≤ dot ws ys := dot_mono_scores ws xs ys htail
    omega

/-- Positive linear scaling of weights scales weighted utility identically. -/
theorem dot_scale_left (k : Nat) : ∀ (w s : List Nat),
    dot (w.map (k * ·)) s = k * dot w s
  | [],      _       => by simp [dot]
  | _ :: _,  []      => by simp [dot]
  | w :: ws, s :: ss => by
    simp only [List.map, dot]
    rw [dot_scale_left k ws ss, Nat.mul_add, Nat.mul_assoc]

/-! ### 2. Scenario Scores, Baseline Ranking & Trade-off Non-Dominance -/

theorem all_baseline_scores_in_unit_interval :
    AllLe 100 s1FortressSteward ∧
    AllLe 100 s2PrometheanGuild ∧
    AllLe 100 s3GardenOfPluralSelves ∧
    AllLe 100 s4SyntheticDiaspora := by
  simp [AllLe, s1FortressSteward, s2PrometheanGuild,
        s3GardenOfPluralSelves, s4SyntheticDiaspora]

/-- Exact baseline weighted score values (divided by 1,000,000 to recover `[0, 1]`). -/
theorem baseline_exact_scores :
    dot baselineWeights s1FortressSteward      = 496000 ∧
    dot baselineWeights s2PrometheanGuild      = 447000 ∧
    dot baselineWeights s3GardenOfPluralSelves = 777800 ∧
    dot baselineWeights s4SyntheticDiaspora    = 701200 := by
  decide

/-- Under `BASELINE_WEIGHTS`, `S3_Garden_of_Plural_Selves` strictly ranks first. -/
theorem s3_ranks_first_baseline :
    dot baselineWeights s3GardenOfPluralSelves > dot baselineWeights s1FortressSteward ∧
    dot baselineWeights s3GardenOfPluralSelves > dot baselineWeights s2PrometheanGuild ∧
    dot baselineWeights s3GardenOfPluralSelves > dot baselineWeights s4SyntheticDiaspora := by
  decide

/-- Per-criterion maximum across the four scenarios: `[82, 90, 88, 86, 80]`. -/
def criterionMaxima : List Nat := [82, 90, 88, 86, 80]

/-- Non-dominance invariant (matching `test_no_single_scenario_universally_dominates`):
    no single scenario attains the maximum score on all five criteria simultaneously. -/
theorem no_universal_dominator :
    s1FortressSteward      ≠ criterionMaxima ∧
    s2PrometheanGuild      ≠ criterionMaxima ∧
    s3GardenOfPluralSelves ≠ criterionMaxima ∧
    s4SyntheticDiaspora    ≠ criterionMaxima := by
  decide

/-! ### 3. Dirichlet Monte Carlo Win-Probability Simplex Bounds -/

/-- If `n_samples > 0` and win counts sum to `n_samples`, every single scenario's
    win count is bounded by `n_samples` (so its win probability lies in `[0, 1]`). -/
theorem win_count_le_total (total c1 c2 c3 c4 : Nat)
    (hsum : c1 + c2 + c3 + c4 = total) :
    c1 ≤ total ∧ c2 ≤ total ∧ c3 ≤ total ∧ c4 ≤ total := by
  omega

end PosthumanEthics
