# The docs site of Moneta (the catalog's moneta-docs, once the `moneta` system of IR-26 adds it, with its host and path): a Hugo site
# with the Docsy theme, built with a pinned Hugo release, checked, and served by static-web-server. It is the
# templates/site-hugo Dockerfile of yggdrasil, with the differences marked below. It is fortuna-docs' Dockerfile with the
# names changed. The repository has no other image, so this is the `Dockerfile` its stack builds by default.
#
# The build arguments are the stack file's (templates/stacks/site.yml), which scripts/deploy.sh feeds:
#   PUBLIC_HOST, PUBLIC_PATH   the address the site is served at: Hugo's baseURL is https://<host><path>/ (just
#                    <path>/ when there is no host). The proxy does not strip the path, so the files are put under it
#                    too. The baseURL of hugo.toml is only what `hugo server` uses: this overrides it.
#   GIT_COMMIT, YGG_ENVIRONMENT   the commit and the environment this image is built for ({{ getenv
#                    "HUGO_GIT_COMMIT" }} and {{ getenv "HUGO_YGG_ENVIRONMENT" }} in a Hugo template: Hugo's getenv
#                    only allows names that start with HUGO_). The site does not read them today.
#
# Different from the template:
#   1. Hugo is the release from github.com/gohugoio/hugo (the extended build), fetched by version and checked against
#      the release's checksum, on the pinned Node image. The template's hugomods/hugo images stopped at Hugo 0.165.0
#      (their last tag is from 2026-08), and Docsy 0.19 needs Hugo 0.173.1 or newer. Hugo's own image
#      (ghcr.io/gohugoio/hugo) is Alpine: its bundled Dart Sass (1.79.3) is too old for Docsy's SCSS, and the sass-
#      embedded of package.json does not run there. Renovate follows the version (the comment above it), not the
#      checksums: when it moves Hugo, copy the sha256 of the release's two linux archives into this file by hand.
#
#      The theme (Docsy) is a Hugo Module (go.mod, github.com/docsy/docsy/theme), so the build needs the Go toolchain,
#      copied from the pinned golang image (go.mod asks for Go 1.26.7 or newer). Hugo fetches the module from
#      proxy.golang.org (HUGO_MODULE_PROXY), which needs no git, and go.sum pins its hash. Nothing in the site reads the
#      git history (enableGitInfo is off), so .git is not in the build context.
#
#      Bootstrap and Font Awesome are npm packages of the theme, which `hugo mod npm pack` writes into the
#      packages/hugoautogen workspace of package.json, and Docsy compiles its SCSS with Dart Sass, which Hugo runs as
#      `sass` from the PATH: the sass-embedded package of package.json. `npm ci` installs them all from
#      package-lock.json, and the build puts node_modules/.bin on the PATH.
#   2. The site is checked before it is served, as fortuna-docs' is: the checker's own tests,
#      then scripts/check_site.py (required pages, internal links and anchors, unexpected Hugo warnings, placeholder
#      text), given the build log and the address the site is built for. A site that fails the check is not built into
#      an image, so it is not deployed. Python is the python image's: the checker needs 3.11 or newer.

FROM golang:1.27.5-bookworm@sha256:d545147393d9f53226bb60624f0f53a6173493c9d3eb456ec800e15b9152036e AS go

FROM node:26.15.1-bookworm@sha256:46b1474ea201f33d5e7e48161021d9951de265d886ec0e638ebfb430ac3e84be AS build

# renovate: datasource=github-releases depName=gohugoio/hugo
ARG HUGO_VERSION=v0.173.2
ARG HUGO_SHA256_AMD64=39c0e752107a8c38249cc44d5202c702b449a691619f977c4d011bec052c8d02
ARG HUGO_SHA256_ARM64=403364b52817f753c4e14915b3f847e6ec4ece5c8628b21b8801c0cf1f7c7048
ARG TARGETARCH
RUN set -eu; \
    case "$TARGETARCH" in \
        amd64) sha256=$HUGO_SHA256_AMD64 ;; \
        arm64) sha256=$HUGO_SHA256_ARM64 ;; \
        *) echo "no pinned Hugo build for $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl --fail --silent --show-error --location --retry 3 -o /tmp/hugo.tar.gz \
        "https://github.com/gohugoio/hugo/releases/download/${HUGO_VERSION}/hugo_extended_${HUGO_VERSION#v}_linux-${TARGETARCH}.tar.gz"; \
    echo "$sha256  /tmp/hugo.tar.gz" | sha256sum --check --strict -; \
    tar -xzf /tmp/hugo.tar.gz -C /usr/local/bin hugo; \
    rm /tmp/hugo.tar.gz; \
    hugo version

COPY --from=go /usr/local/go /usr/local/go
ENV PATH="/usr/local/go/bin:${PATH}"
# Hugo downloads modules with git unless told to use a module proxy (its default is "direct"): the proxy it is.
ENV HUGO_MODULE_PROXY=https://proxy.golang.org

WORKDIR /src

# The npm packages on their own, so a change to a page does not install them again.
COPY package.json package-lock.json ./
COPY packages/ packages/
RUN npm ci --no-audit --no-fund
ENV PATH="/src/node_modules/.bin:${PATH}"

COPY . .

ARG PUBLIC_HOST=
ARG PUBLIC_PATH=
ARG GIT_COMMIT=
ARG YGG_ENVIRONMENT=
ENV HUGO_GIT_COMMIT=${GIT_COMMIT} \
    HUGO_YGG_ENVIRONMENT=${YGG_ENVIRONMENT}

# The build log is kept for the checker. A build that writes no output does not fail the Hugo command (Docsy v0.16.0 as
# a module did that), hence the test of index.html.
RUN set -eu; \
    if [ -n "$PUBLIC_HOST" ]; then base="https://$PUBLIC_HOST$PUBLIC_PATH/"; else base="$PUBLIC_PATH/"; fi; \
    printf '%s' "$base" > /tmp/base-url; \
    if ! hugo --environment production --minify --gc --baseURL "$base" --destination /out > /tmp/hugo.log 2>&1; then \
        cat /tmp/hugo.log; exit 1; \
    fi; \
    cat /tmp/hugo.log; \
    test -s /out/index.html

FROM python:3.15.3-slim-bookworm@sha256:d774b04182cb28e408cc2857045ca7de23fcd4e813e901ea7c7038c0f43c8017 AS verify

WORKDIR /src
COPY scripts/ scripts/
COPY content/ content/
COPY --from=build /out/ public/
COPY --from=build /tmp/hugo.log /tmp/base-url /tmp/

RUN python -m unittest discover -s scripts -p "test_*.py" \
    && python scripts/check_site.py --public public --build-log /tmp/hugo.log --base-url "$(cat /tmp/base-url)"

FROM joseluisq/static-web-server:2.44.4@sha256:9816c7236b4ff2b591f0866870943efd56887803bf6fd4e7d7195790933b58d9

# Declared again: an argument lives in the stage that declares it.
ARG PUBLIC_PATH=
ARG GIT_COMMIT=
ARG YGG_ENVIRONMENT=

# The server has no shell, so nothing is run here: the checked site is copied under its path, and /healthz is a file of
# its own at the root. Port 8080, a numeric non-root user.
COPY --from=verify /src/public/ /public${PUBLIC_PATH}/
COPY <<EOF /public/healthz
ok
EOF

# Hugo writes 404.html at the site's root (under the path): an address the site does not have is a 404.
ENV SERVER_PORT=8080 \
    SERVER_ROOT=/public \
    SERVER_ERROR_PAGE_404=/public${PUBLIC_PATH}/404.html

LABEL org.opencontainers.image.revision="${GIT_COMMIT}" \
      yggdrasil.built-for="${YGG_ENVIRONMENT}"

USER 65532:65532
EXPOSE 8080
