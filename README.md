# MergeReady

> Find an open source issue you can actually merge.

MergeReady is a small Rails 8 app that helps developers — especially juniors,
self-taught engineers, and people returning after a break — find real, achievable
open source issues they can finish and get merged. It is a decision engine, not
a job board or a learning platform.

You tell it your language, experience, and how much time you have. It queries
GitHub, filters unhealthy repos, ranks the survivors with a transparent six-factor
score, and uses an LLM to turn the top 5 issues into plain-English starting points.

## Quick start (Docker Compose)

```bash
git clone https://github.com/<your-fork>/MergeReady.git
cd MergeReady
cp .env.example .env   # fill in GITHUB_TOKEN and OPENAI_API_KEY
docker compose up --build
docker compose run --rm app bin/rails db:prepare
```

Then open [http://localhost:3000](http://localhost:3000).

The `.env` keys are only needed when you want real recommendations from a running
app. The test suite uses WebMock and never touches the network, so you can run it
without any credentials.

## Running tests

```bash
docker compose run --rm app bin/rails test
docker compose run --rm app bin/rubocop
docker compose run --rm app bin/brakeman --no-pager
```

## How it works

```
form submit
  → RecommendationsController#create
    → Recommendations::Build
        → Github::IssueSearch      (GitHub /search/issues)
        → Github::RepoHealth       (filter archived / stale / abandoned)
        → Ranking::Scorer          (6-factor transparent weighted score)
        → top 5 by score
        → Ai::IssueExplainer       (OpenAI gpt-4o-mini, parallel, cached, fallback)
    → Query.create! (telemetry)
  → render 5 cards
```

The ranker is intentionally simple and debuggable. See [docs/ranking.md](docs/ranking.md)
for the factor reference. The weights live in one constant hash at
`app/services/ranking/weights.rb` — tuning them is expected.

AI is used for **explanation only**, never scoring. If the OpenAI call fails or
times out, each card falls back to the repo's GitHub description and the first
280 characters of the issue body. The system test enforces this.

## Architecture

See [docs/architecture.md](docs/architecture.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The most valuable contributions are
ranking-quality improvements — file a "Ranking feedback" issue if a recommendation
was off.

## License

MIT — see [LICENSE](LICENSE).
