# Hound-Mono

Hound is a shared pet-care app for families. The iPhone app keeps pet profiles, care logs, reminders, and automations together. Family members can review recent activity and receive notifications. The app also includes widgets and subscription features.

This repository is the consolidated home for the iOS app, the Node.js service, database scripts, AWS helpers, product resources, and documentation.

## How the system works

```mermaid
flowchart LR
    iOS["iOS app and widgets"] --> API["Node.js / Express API"]
    API --> DB[("MariaDB")]
    API --> Jobs["Reminder and birthday schedules"]
    Jobs --> APN["Apple push notifications"]
    Store["App Store server events"] --> API
```

The iOS app sends requests to the API. The API reads and writes MariaDB data, returns app data, and sends push notifications. The server restores reminder and birthday schedules at startup. App Store server events reach a separate API route.

## Repository map

- `iOS/` — Swift app, widgets, tests, Xcode project, and CocoaPods setup.
- `Node/` — TypeScript and Express API for sign-in, families, pets, logs, reminders, automations, notifications, and App Store transactions.
- `Database/` — MariaDB schema and type snapshots, plus development, production, maintenance, and metrics scripts.
- `AWS/` — CloudWatch alarm templates and EC2/RDS configuration snapshots.
- `EC2 Scripts/` — scripts to clone or update the repo and maintain Linux hosts.
- `Resources/` — Hound images, audio, video, text, screenshots, and design files. This folder holds the original files from Hound-Resources.
- `Documentation/` — product notes, technical guides, and portable exports. Start at [the documentation index](Documentation/README.md).
- `Mac Commands/` — macOS helpers for source exports, file counts, database snapshots, and iOS formatting.

## Local setup

The iOS app and Node service use separate toolchains. Use a development database and local credentials for local work.

### iOS app

On macOS, install Xcode and CocoaPods. From the repository root, run:

```sh
cd iOS
pod install
open Hound.xcworkspace
```

The Podfile sets an iOS 15 deployment target. Set your Apple signing team in Xcode before a device or release build.

### Node API

From the repository root:

```sh
cd Node
npm ci
npm run localServer
```

Before you start the server, set `NODE_ENV=Development` and point `DB_DEV_*` to a development MariaDB database. The required values appear in [Node/src/main/config/env.ts](Node/src/main/config/env.ts). The current validator also requires production database settings, server certificates, and Apple, push, Google Sign-In, and JWT credentials. Store credentials in `Node/.env`. The root `.gitignore` excludes `.env`.

The `localServer` script compiles TypeScript into `Node/built`, then starts the API. The service connects to its database at startup.

## Archived standalone repositories

These repos keep their earlier, standalone layout. They are archived and read-only. Use the matching folders above for work in Hound-Mono.

- [Hound-iOS-App](https://github.com/jxakellis/Hound-iOS-App) — earlier standalone iOS app.
- [Hound-Server](https://github.com/jxakellis/Hound-Server) — earlier standalone server and database files.
- [Hound-Resources](https://github.com/jxakellis/Hound-Resources) — earlier standalone media and design files.
