# django-otp

Pluggable OTP / two-factor framework for Django. Python >= 3.8, Django >= 5.2 (test matrix: 5.2, 6.0, 6.1).

## Layout

- `src/django_otp/` — package (src layout, hatchling wheel; `**/tests*` excluded from wheel). Core: `models.py` (`Device` + mixins), `middleware.py`, `decorators.py`, `views.py`, `forms.py`, `oath.py` (HOTP/TOTP), `qr.py`, `conf.py`.
- `src/django_otp/plugins/` — bundled plugins: `otp_email`, `otp_hotp`, `otp_static`, `otp_totp`. Each has its own `models.py`, `admin.py`, `apps.py`, `migrations/`, `tests.py`.
- `test/test_project/` — the Django project used for all tests and `runserver` (settings, urls, views, `test_app`). Not a test suite itself.
- Tests live beside the code: `src/django_otp/tests.py` and `plugins/*/tests.py`.
- `docs/source/` — Sphinx docs. `CHANGES.rst` is the changelog (bumpversion edits its `Unreleased` section).

## Commands

Install `hatch` via `pipx install hatch` and `just` (>= 1.53). Prefer `just` wrappers; they forward args to `hatch run`.

```sh
just check        # hatch run check = lint + test (default env)
just lint         # flake8 src; isort --check src; black --check src
just fix          # isort src; black src
just test <label> # e.g. just test django_otp.plugins.otp_totp  (default label: django_otp)
just warn         # tests with -Wd
just cov          # coverage run + report (source=django_otp, migrations omitted)
just test-all     # hatch run test:run — full Python/Django matrix
just runserver    # test project server
just manage <cmd> # e.g. just manage migrate, makemigrations
just make-docs
```

`hatch run test <label>` is equivalent; single-test labels are Django test labels (`django_otp...`), not pytest paths.

Matrix is defined in `pyproject.toml` `[tool.hatch.envs.test.matrix]`: Python 3.10/Django 5.2, 3.12/Django 6.0, 3.14/Django 6.1, plus `lint` and `coverage` modes. When changing Python versions, update `.github/workflows/test.yaml` too (the comment in `pyproject.toml` says so). CI runs `hatch run test:run` with `DJANGO_OTP_CONFIG: test/config/github.toml` (PostgreSQL).

## Environment & configuration

- Hatch default env sets `PYTHONPATH=test` and `DJANGO_SETTINGS_MODULE=test_project.settings`, and enables `segno` + `qrcode` features. Outside hatch, set both yourself (as `sync.sh` does: `PYTHONPATH=test:src`).
- Config is TOML via `test/test_project/config.py:load()`, in priority order: `DJANGO_OTP_CONFIG` (required if set) → `test/config/env-<HATCH_ENV_ACTIVE>.toml` → none. `test/config/env-*.toml` is gitignored; copy `test/config/sample.toml` or `github.toml` as needed. Config keys: `[database]`, `plugins` (extra `INSTALLED_APPS`), `middleware` (inserted between `AuthenticationMiddleware` and `OTPMiddleware`), `[settings]` overrides.
- Default DB is SQLite; concurrency tests guarded by `skipUnlessDBFeature('has_select_for_update')` are skipped there. Use PostgreSQL (`test/config/github.toml`: user/db `postgres`/`django-otp`, password `postgres`) for full coverage.
- `test/test_project/settings.py` branches on Django version: `MAILERS` for >= 6.1, else `EMAIL_BACKEND`.

## Conventions

- Backward compatibility is paramount (`CONTRIBUTING.rst`): prefer stub methods on `Device` and new mixins over changing abstract models — adding a field to an abstract model forces migrations in every downstream project. Put functionality that fits in an external plugin there instead. Plugins must subclass `django_otp.models.Device` and implement `verify_token` (plus `generate_challenge`/`generate_is_allowed`/`verify_is_allowed` as needed).
- Formatting: black with `skip-string-normalization = true`; isort profile `black`, `force_sort_within_sections`, sections include a `DJANGO` section (`known_django = ["django"]`); flake8 ignores `W503`, `W504`, `E501`. Migrations are excluded from black and isort (`skip_glob`).
- Time-sensitive tests use `freezegun` via `src/django_otp/test_utils.py` helpers — reuse them instead of hand-rolling time mocks.
- Release: `just release <patch|minor|major>` (bumpversion + `hatch clean/build/publish` + `git push --follow-tags`). Don't hand-edit `pyproject.toml` version, `docs/source/conf.py` `release`, or `CHANGES.rst` — bumpversion owns them.
- LLM policy (`CONTRIBUTING.rst`): project is 100% human-made; LLM output (code, tests, docs) will not be merged as-is. Flag LLM-authored output for human review rather than presenting it as final.

## Fork state (v2)

Current branch is `v2` of fork `origin` = `pgoltsev/django-otp`; `upstream` = `django-otp/django-otp`. `v2` is `upstream/master` plus one i18n commit (verbose names / admin / app names localized, Russian `.po`/`.mo`, timestamp migrations). Preserve that single commit when syncing: `./sync.sh` (must run on `v2`) resets to `upstream/master`, cherry-picks the i18n commit, then regenerates with `makemessages -l ru --no-wrap`, `compilemessages`, `makemigrations --check --dry-run`, and runs `python -s -m django test django_otp`.
