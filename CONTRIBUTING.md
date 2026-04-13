# Contributing to MergeReady

Thanks for your interest in contributing. MergeReady is a small Rails 8 app whose
job is simple: help developers find open source issues they can realistically finish
and merge. Contributions that make the recommendations sharper are the most valuable.

## Development setup

Everything runs in Docker Compose.

```bash
git clone https://github.com/rocketrice/MergeReady.git
cd MergeReady
cp .env.example .env   # fill in GITHUB_TOKEN and OPENAI_API_KEY
docker compose up --build
docker compose run --rm app bin/rails db:prepare
```

Then open http://localhost:3000.

## Running tests

```bash
docker compose run --rm app bin/rails test
docker compose run --rm app bin/rubocop
docker compose run --rm app bin/brakeman --no-pager
```

The suite uses WebMock to block real network traffic, so no API keys are required
for tests.

## Code style

We use `rubocop-rails-omakase`. Please run `bin/rubocop -a` before submitting.
Keep changes small and focused. Avoid introducing abstractions unless there is a
second caller that needs them.

## Commit messages

Conventional Commits are encouraged but not enforced. Example:

```
feat(ranking): lower label weight from 15 to 10
```

## Proposing ranking changes

The ranking weights live in `app/services/ranking/weights.rb`. Tuning those is
expected — please include:

1. The query you tested (language, experience, time commitment).
2. A before/after of the top 5 issues.
3. A short explanation of why the new weighting is better.

See `docs/ranking.md` for the factor reference.

## Reporting bugs

Use the "Bug report" issue template. Include the query, the recommendations you
saw, and what you expected.

## Security

Please see `SECURITY.md` for reporting security issues privately.

## Code of Conduct

By participating in this project you agree to abide by the `CODE_OF_CONDUCT.md`.
