# Contributing

How work reaches this repository. The process across Moneta's repositories, its issue statuses and stage gates, is
the [Development Workflow Document](docs/requirements/Development%20Workflow%20Document.md).

## What lives here

- `docs/initial/` and `docs/requirements/`: the specifications. A change to what Moneta does starts here, in its
  own pull request, before the code repositories follow it.
- `README.md`: the roadmap and the backlog. A use case's pull request in this repository marks it done there.
- `content/en/` and `content/pt-br/`: the website. Every page exists in both languages, under the same path; a use
  case that changes what customers, sellers or developers see adds or changes its pages in both.
- `static/api/openapi/moneta.json`: a copy of moneta-api's `docs/openapi/moneta.json`, never edited here.
  yggdrasil's sync copies it on every push to moneta-api's `main` (IR-20) with a commit straight to this
  repository's `main`, so never change it on `develop` either: a release would carry an older copy into `main`.
  `develop`'s copy is `main`'s as of moneta-api 0.1.0; since `develop` leaves it alone, `main`'s newer copies win
  at every release. If the two branches ever add or change it separately, copy `main`'s version to `develop`
  (`git checkout origin/main -- static/api/openapi/moneta.json` in a `fix/` branch), or the release conflicts.

## Build and check the site

Requires Hugo 0.173.2 (extended), Go 1.27 and Node.js LTS, the versions of the
[Technology Stack Document](docs/requirements/Technology%20Stack%20Document.md). An older Go works down to
1.26.7, the floor `go.mod` sets.

```bash
npm ci
PATH=$PWD/node_modules/.bin:$PATH hugo server
```

The `build` check (`ci/build.sh`, run by Jenkins through `yggdrasil.yml`, or with `ci-check build .`) builds the
site's image, which runs `scripts/check_site.py` on the built site: every page in `scripts/required_pages.txt` must
exist, every internal link and anchor must resolve, Hugo must warn about nothing unexpected, and no page may carry
placeholder text. Add a new page's address to `scripts/required_pages.txt` in the pull request that adds the page.
The checker's own tests run with `python3 -m unittest discover -s scripts -p "test_*.py"`.

## Branches and pull requests

- `develop` and `main` are protected: nothing is pushed to them directly.
- Branch from `develop` as `feature/<topic>` (a use case uses its issue's name, the same in every repository it
  touches) or `fix/<topic>`, and open a pull request into `develop`.
- Commits are lowercase [Conventional Commits](https://www.conventionalcommits.org/) (`feat`, `fix`, `docs`,
  `chore`, `build`, `test`, `refactor`), with a subject of at most 50 characters and a body that says why.
- A pull request says what changes and why, how it was checked, and what must be done after merging. It merges with
  a merge commit once the `build` check is green.
- A pull request that changes `yggdrasil.yml` is merged by the owner.

## Publishing

The site is published from `main` (IR-26): what reaches `main` is deployed. It gets there through a `release/*`
branch and its pull request into `main`, as the
[Development Workflow Document](docs/requirements/Development%20Workflow%20Document.md) §6 says: an agent may push
the branch and open the pull request, and never merges `main` or creates tags. This repository has no version and
no CHANGELOG; the code repositories' CHANGELOGs say what each release changed.

## License

By contributing you agree that your contributions are licensed under the [LICENSE](LICENSE).
