# Opacha Galaxy — personal non-commercial port

This branch is a LibGDX project scaffold for a personal, non-commercial port based on the original
[yiotro/Opacha-mda source repository](https://github.com/yiotro/Opacha-mda).

The upstream repository intentionally omits Gradle and platform launcher files. Its README asks
modders to create a working LibGDX project, then place the supplied `src` and `assets` inside it.
This branch provides that project scaffold and a repeatable import script.

## Import original files

Run:

```bash
bash scripts/import-original-source.sh
```

The script copies upstream Java sources into `core/src/main/java` and game assets into
`android/assets`. The upstream project remains the source of those files.

## Initial build check

```bash
gradle :desktop:compileJava
```

This is an initial desktop compilation target. Android packaging and browser deployment are
separate follow-up tasks; neither is claimed complete yet.

Keep this port non-commercial and retain upstream attribution and notices.
