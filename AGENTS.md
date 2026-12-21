# AGENTS.md

This repository holds the crDroid / LineageOS patch queue and the source-tree preparation scripts for the **Huawei MateBook E Go (`gaokun3`, Snapdragon 8cx Gen 3 / `SC8280XP`)**. The local manifest checks it out at `vendor/gaokun3-patches` in the crDroid source tree.

## 1. Repository Scope & Boundaries

- **This repository (`crdroid-patches`)**: `patches/<project>/` (changes to AOSP/crDroid projects outside the device tree, one directory per project), [`scripts/crdroid-tree-fixes.py`](scripts/crdroid-tree-fixes.py) (applies them), [`scripts/prepare-tree.sh`](scripts/prepare-tree.sh) (prepares a source tree after every `repo sync`), and the fetch scripts for untracked build inputs (`scripts/fetch-*.py`).
- **[gaokun-android](https://github.com/gaokun3-dev/gaokun-android)**: `manifests/local_manifest_gaokun3.xml` (pins this repository and its siblings by commit), kernel preparation and release scripts (`scripts/`), and cross-layer documentation (`docs/dev/`).
- **[installer](https://github.com/gaokun3-dev/installer)**: Live and Windows installers and the e2fsprogs patch for the bundled `mke2fs.exe`.
- **[android_device_huawei_gaokun3](https://github.com/gaokun3-dev/android_device_huawei_gaokun3)**: The device tree. Anything that a device-tree mechanism (overlay, property, product variable, own module) can do belongs there, not in a patch.
- **[libcamera](https://github.com/gaokun3-dev/libcamera)** and **[mesa](https://github.com/gaokun3-dev/mesa)** are forks: changes to `external/libcamera` and `external/mesa3d` are commits there, not patches here.
- **[linux-patches](https://github.com/gaokun3-dev/linux-patches)**: Kernel patches.

## 2. Patch Queue

- **One directory per project**: `patches/<project>/` maps to a source-tree path through `PROJECTS` in `scripts/crdroid-tree-fixes.py`. A new project needs a new directory and a `PROJECTS` entry. When every patch of a directory is deleted, keep its `PROJECTS` entry so that trees that had the patches go back to the manifest revision.
- **Local numbering**: `NNNN-<topic>.patch` from `0001` in each directory; the number is the application order, and a patch that depends on another's context comes after it.
- **Generate with Git**: `git format-patch -N` (`[PATCH]`, not `[PATCH N/M]`); never hand-edit diff headers or line counts.
- **Standard English mbox header**: `From: Name <email>` (real identity), `Subject: [PATCH] <subsystem>: <summary>`, and a body that explains the symptom, the mechanism and why the change is made (no debugging diaries or session logs).
- **Trailers before `---`**: `Origin: local | backport, <ref> | other, <URL>` and `Upstream-Status: Pending | Backport [<ref>] | Inappropriate [<reason>]`.
- **Delete retired patches**: Remove superseded or upstreamed patches; Git history keeps them. No diagnostic or WIP patches.

## 3. Verification

- Run `bash vendor/gaokun3-patches/scripts/prepare-tree.sh . --manifest <gaokun-android>/manifests/local_manifest_gaokun3.xml` from the root of a synced source tree. It must be the copy that repo synced into that tree: the patches and the pins it checks come from its own commit, and step 1 refuses a modified or unpinned copy. Step 5 reports each project and stops on a patch that no longer applies to the manifest revision.
- While writing or changing patches, edit them in the tree copy and run `python3 vendor/gaokun3-patches/scripts/crdroid-tree-fixes.py .`, which applies the queue without checking pins. Run the full preparation again once the change is committed and pinned.
- Script changes: `bash -n scripts/prepare-tree.sh` and `python3 -m py_compile scripts/*.py`.
- Documentation links: `scripts/check-doc-links.py` of `gaokun-android` checks the repository it is located in, so copy it into this repository's root, run `python3 -I check-doc-links.py` there and delete the copy.

## 4. Language & Commit Conventions

- Patch headers and descriptions: **English**.
- `README.md`, comments and output of the Chinese scripts (`prepare-tree.sh`, `crdroid-tree-fixes.py`), and commit messages: **Simplified Chinese**. Script output is formal Chinese. The fetch scripts are in English; keep each file's language.
- Commit message titles: `范围：简明摘要` (for example `音频：……`, `准备脚本：……`), with a body explaining why and how it was verified.
- Other repositories cite a patch as `crdroid-patches:patches/<project>/<NNNN>`; keep file names stable once cited, or update the citations.
