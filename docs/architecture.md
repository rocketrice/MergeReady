# Architecture

MergeReady is a Rails 8 monolith. The entire request/response path is
synchronous — no background jobs, no queue, no external services beyond
GitHub and the OpenAI API.

## Request flow

```
           HTTP POST /recommendations
                    |
                    v
    RecommendationsController#create
                    |
                    v
         Recommendations::Build.call
        /           |              \
       v            v               v
  Github::        Github::       Ranking::
  IssueSearch   RepoHealth       Scorer
   (1 API       (N repo GETs,    (pure Ruby,
    call)        Rails.cache)     debuggable)
                                     |
                                     v
                              top 5 issues
                                     |
                                     v
                           Ai::IssueExplainer
                          (parallel via
                           Concurrent::Promises,
                           24h cache, graceful
                           fallback)
                                     |
                                     v
                        RecommendationPresenter
                                     |
                                     v
                       views/recommendations/*
                                     |
                                     v
                              Query.create!
                             (telemetry only)
```

## Persistence

Exactly one persisted model: `Query`. It logs each submission and the URLs
returned, so we can tune ranking weights against real data later.

Everything else (repos, issues, AI explanations) is cached in `Rails.cache`
(`:memory_store` in dev/test, Solid Cache in production).

## External dependencies

| Service | What we use | Where |
|---|---|---|
| GitHub REST API | `/search/issues`, `/repos/:owner/:name` | `app/services/github/client.rb` |
| OpenAI | `/v1/chat/completions` with `gpt-4o-mini` in JSON mode | `app/services/ai/client.rb` |
| PostgreSQL | Primary database (single DB in dev/test) | `config/database.yml` |

## What we explicitly did **not** build

- Auth, accounts, sessions
- Background jobs
- Multi-step search UI, saved searches, pagination
- Any persistence beyond the `Query` telemetry log
- AI-driven scoring

All of these are easy to add later. None of them are needed to answer the one
question the product exists to answer: *what issue should I work on right now?*
