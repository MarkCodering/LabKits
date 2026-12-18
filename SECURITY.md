# Security Policy

## Supported Versions

LabKits is pre-1.0. Security fixes land on `main`; there are no maintained release branches yet.

## Reporting A Vulnerability

Please do not post the details of a security problem in a public issue. Report it privately through GitHub's [private vulnerability reporting](https://github.com/MarkCodering/LabKits/security/advisories/new) (the **Report a vulnerability** button on the repository's Security tab). If that button is not available, open an issue that only asks the maintainer for a private contact channel, with no details. Include in the private report:

- A short description of the issue.
- A reproduction path or the affected file.
- Whether credentials, private papers, unpublished data, or local machine access are involved.

## Scope

Security-sensitive areas are the parts that run on or write to a user's machine:

- `scripts/install.sh` and `scripts/install.ps1`, which download archives and copy files into agent configuration directories.
- `scripts/package-skill.sh` and the committed `.skill` archives.
- Helper scripts bundled inside kits (`skills/*/*/scripts/`), which an agent may execute.
- Kit instructions and `agent-harness/LABKITS.md`, since an agent follows them. Instructions that would make an agent exfiltrate data, run unrelated commands, or hide its actions from the user are vulnerabilities.

## What The Installers Do

So you can audit them quickly:

- They download only from `LABKITS_REPO_RAW` (this repository's `main` branch by default) or copy from the local checkout.
- They write only under `LABKITS_HOME` (`~/.labkits`) and the skills directory of each enabled agent.
- They validate each index entry and refuse any archive containing paths outside its own skill directory.
- They do not run any code from the kits, and they need no elevated privileges.
- Uninstall removes only directories carrying the installer's `.labkits` marker.

If you prefer not to pipe a script into a shell, clone the repository, read `scripts/install.sh`, and run it locally.

## Data Handling

LabKits should not contain private papers, user chat logs, credentials, tokens, or unpublished review material. Use synthetic examples in issues and pull requests.
