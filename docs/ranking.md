# Ranking reference

MergeReady ranks GitHub issues with a single pure-Ruby weighted score in the
range `0..100`. No AI is involved in scoring.

The weights live in `app/services/ranking/weights.rb`. Changing them is expected.

## Factors

| Factor      | Max | How it's computed |
|---          |---  |---|
| Language    | 25  | Exact match = 25. Related language (e.g. `typescript` ↔ `javascript`) = 15. Otherwise 0. |
| Freshness   | 20  | Linear decay: 20 for issues created <7 days ago, 0 for >90 days. |
| Activity    | 20  | Linear decay on `repo.pushed_at`: 20 at <7 days, 0 at >60 days. |
| Label       | 15  | `good first issue` = 15, `help wanted` = 10, otherwise ~5. |
| Difficulty  | 10  | Heuristic based on body length + comment count, mapped to the requested experience level. |
| Maintainer  | 10  | Based on `open_issues_count / stars`. Lower ratios score higher. |

Total = sum. Scores above 75 show as **Easy/High**, 50–74 as **Medium**, below
50 as **Hard/Low**. These bands live in `app/presenters/recommendation_presenter.rb`.

## Proposing a change

If you think a weight is wrong, open a "Ranking feedback" issue first. Include:

1. The query you tested (language / experience / time commitment).
2. The before/after top 5 when you changed the weights.
3. A short rationale.

Small, evidence-backed tweaks are much more valuable than wholesale rewrites.

## Debugging in development

In development mode every recommendation card renders a collapsible `score N`
block that shows the full breakdown for that issue. Use it to understand why a
given issue surfaced.
