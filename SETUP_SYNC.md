# FlowState Supabase Sync & Chrome Extension Setup

Both the **Android app** and the **Chrome extension** sync via **Supabase (Auth + Postgres + Realtime)** with **Email/Password** and **Google Sign-In**.

## 1. Create the Supabase Project
1. Go to https://supabase.com and create a free project.
2. Open **SQL Editor** and run the full script in [supabase/schema.sql](supabase/schema.sql).
3. Go to **Project Settings → API** and copy:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **anon / public key**

## 2. Configure Auth Redirect URLs (Email + Google Sign-In)
1. In Supabase Dashboard → **Authentication → Providers**:
   - **Email**: enabled by default.
   - **Google**: toggle **On**, and paste your Google Cloud OAuth Client ID & Secret (with Authorized Redirect URI set to `https://<your-project>.supabase.co/auth/v1/callback`).
2. In **Authentication → URL Configuration → Redirect URLs**, add:
   - Android deep link: `com.flowstate.app://login-callback/`
   - Chrome Extension OAuth callback (copy the exact URL shown inside the extension's **Account & Sync** view after loading it): `https://<your-extension-id>.chromiumapp.org/`

## 3. Load the Chrome Extension
1. Open Chrome and navigate to `chrome://extensions`.
2. Enable **Developer mode** (top right).
3. Click **Load unpacked** and select the `chrome_extension` folder in this repository.
4. Click the FlowState icon → **Account & Sync** (gear icon), paste your **Supabase Project URL** and **Anon Key**, and save (or pre-fill [chrome_extension/config.js](chrome_extension/config.js)).
5. Sign in with **Google** or **Email/Password**.

## 4. Connect the Android App
Either:
- Enter your **Supabase Project URL** and **Anon Key** directly in **FlowState → Settings → Cloud Sync**, OR
- Pre-fill defaults in [lib/config/supabase_config.dart](lib/config/supabase_config.dart), OR
- Build with `--dart-define`:
  ```powershell
  flutter build apk --release --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=your-key
  ```
Sign in with the same account on Android and Chrome to sync:
- Pomodoro timer state (Focus / Short Break / Long Break)
- Planted & withered trees (`focus_sessions`)
- Focus coins, daily goal, streak, and unlocked tree species (`profiles`)
- Tasks & projects (`tasks`, `projects`)
