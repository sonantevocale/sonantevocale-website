# The website of Sonante Vocale

Sources of <https://www.sonantevocale.nl>. It is a modified version of [roots/bedrock](https://github.com/roots/bedrock): WordPress, plugins and themes are installed by Composer, and only our own code is in this repository.

| Path | Contents |
|---|---|
| `composer.json` | Versions of WordPress, plugins and themes |
| `config/` | WordPress configuration; settings per environment come from `.env` |
| `public_html/` | Document root |
| `public_html/core/` | WordPress (Composer) |
| `public_html/plugins/`, `public_html/themes/` | Plugins and themes (Composer), except our own `bb-theme-child` |
| `public_html/uploads/` | Media, not in this repository |

Beaver Builder and PowerPack come from <https://composer.sonantevocale.nl>, which requires a password. The other packages come from [wp-packages.org](https://wp-packages.org) and Packagist. The Dutch translations are downloaded during `composer install`, from WordPress.org and, for Beaver Builder, from translate.wpbeaverbuilder.com.

## Install locally

Requires PHP 8.5 and Composer. Composer asks for the username and password of the mirror.

```sh
composer install
cp .env.example .env
```

## Deployments

| Environment | When |
|---|---|
| Acceptance, <https://acceptatie.sonantevocale.nl> | Run the workflow *CI/CD* by hand, or add the label `deploy_acceptance` to a pull request |
| Production, <https://www.sonantevocale.nl> | Push to `main` |

Every deployment to acceptance **replaces its database and uploads** with a copy of production. `bin/copy-production-to-acceptance.sh` does this and converts the URLs with WP-CLI, which the hosting provider has installed. Do not use a plain text replace: it breaks Beaver Builder pages.

The same deployment places the database logins in `~/.my.cnf` at the hosting provider. They also work in an SSH session, for example `mysql --defaults-group-suffix=acceptance`.

Acceptance can send real mail, for example from the contact forms.

### Automatic updates

Dependabot opens a pull request for every update. Patch updates of Composer packages, such as 1.2.3 to 1.2.4, are merged and deployed to production without review. Merge the other updates by hand, also when they fix a security problem.

Every deployment ends with `bin/check-website.sh`, which checks the pages, styles and scripts of the website. If a deployment to production fails, the workflow creates an issue. It does not restore the previous version: revert the merge to do that.

### One-time setup

1. At the hosting provider: create the subdomain `acceptatie.sonantevocale.nl` with a TLS certificate and PHP 8.5, and an empty database for acceptance.
2. Add the database logins to `sonantevocale-website-secrets`. Its README describes the files.
3. Create a key pair for deployments. Add the public key at the hosting provider and store the private key in the secrets repository as `.ssh/deploy.key`.
4. Create a second key pair to read the secrets repository. Add the public key there as a read-only *deploy key*.
5. In this repository, add these secrets:

   | Secret | Where | Value |
   |---|---|---|
   | `COMPOSER_MIRROR_PASSWORD` | Actions **and** Dependabot | Password of user `ci` on the mirror |
   | `READ_SECRETS_REPO_KEY` | Actions **and** Dependabot | Private key of step 4 |
   | `AUTOMERGE_APP_PRIVATE_KEY` | Dependabot | Private key of step 6 |

6. Create a GitHub App with read and write permission for *Contents* and *Pull requests*, and without a webhook. Install it on this repository only. Add its client ID as the Actions variable `AUTOMERGE_APP_CLIENT_ID`.
7. In the repository settings, turn on *Allow auto-merge*. Add a ruleset for `main` that requires the status check `continuous-integration`. Without it, updates are merged before they are checked.
8. *Watch* the issues of this repository to get a mail when a deployment to production fails.
