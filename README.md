# Dinero

A native iOS expense tracker built with SwiftUI and SwiftData, with an AI-first home screen for logging and asking about your money in plain language.

> Track expenses, income, budgets, and accounts — and just type "spent 200 on lunch" to log it.

## Features

- **AI-first home** — a chat-style home screen where you log transactions and ask questions in natural language. Works offline with a built-in quick-add parser, or connect an LLM for full conversational control.
- **Expenses & income** — categorized transactions with adaptive category colors and icons.
- **Budgets** — per-category budgets with plain-language status ("₹200 left — getting close").
- **Accounts** — track balances across multiple accounts.
- **Reports** — spending breakdowns and trends powered by Swift Charts.
- **CSV export** — export your transactions.
- **Google sign-in** — authentication via Supabase Auth (Google OAuth).
- **Adaptive light/dark theme** with a custom font and color system.

## Tech stack

- **SwiftUI** + **SwiftData** (models: `Transaction`, `Account`, `Budget`, `UserProfile`, `ChatMessage`)
- **Swift Charts** for reports
- **Supabase** ([supabase-swift](https://github.com/supabase/supabase-swift)) for auth
- **Keychain** (Security framework) for secure on-device API-key storage
- LLM integration via `URLSession` — supports **Anthropic**, **OpenAI**, and **OpenRouter**
- Targets iOS 17+

## Project structure

```
Dinero/
├── Dinero.xcodeproj
└── Dinero/
    ├── DineroApp.swift          # App entry, SwiftData container
    ├── Models/                  # SwiftData models
    ├── Services/                # Auth, Config, Anthropic/LLM, Keychain, NLP, CSV
    ├── ViewModels/              # AIChat, Budget, Reports, Transaction
    ├── Views/                   # Auth, Main, Overview, Expenses, Income, Budget, Reports, Accounts, Profile, Components
    ├── Extensions/              # Color, Font, formatting helpers
    ├── Resources/Fonts/         # Custom fonts
    └── Assets.xcassets          # Adaptive color sets & app icon
```

## Getting started

### Prerequisites
- Xcode 15 or later
- A [Supabase](https://supabase.com) project (free tier is fine)

### Setup

1. **Clone the repo**
   ```bash
   git clone https://github.com/<your-username>/Dinero.git
   cd Dinero
   ```

2. **Create your config file.** The app reads Supabase credentials from `Config.plist`, which is git-ignored. Copy the template and fill in your own values:
   ```bash
   cp Dinero/Dinero/Config.plist.example Dinero/Dinero/Config.plist
   ```
   Then edit `Dinero/Dinero/Config.plist` and set:
   - `SUPABASE_URL` — your project URL (Supabase dashboard → Project Settings → API)
   - `SUPABASE_ANON_KEY` — your project's `anon`/public key

   > If you leave the `YOUR_...` placeholders, auth simply stays disabled — the app handles missing config gracefully.

3. **Configure Supabase Auth** (for Google sign-in): enable the Google provider in your Supabase dashboard and add `dinero://auth/callback` as a redirect URL.

4. **Open and run**
   ```bash
   open Dinero/Dinero.xcodeproj
   ```
   Select a simulator or device and hit ⌘R.

### Enabling the AI assistant (optional)

The AI home works without any setup using a built-in quick-add parser. For full conversational features, add an API key **inside the app** at **Profile → AI Settings**. The key is stored in the iOS Keychain and never leaves your device or this repo. Supported providers: Anthropic, OpenAI, and OpenRouter.

## Security notes

- `Config.plist` (your real Supabase credentials) is git-ignored — only the placeholder `Config.plist.example` is committed.
- LLM API keys are stored in the Keychain at runtime and are never hardcoded or committed.
- The Supabase `anon` key is a publishable client key; make sure **Row-Level Security is enabled** on all tables, since RLS is what protects your data.

## License

No license specified yet. Add one if you intend others to use this code.
