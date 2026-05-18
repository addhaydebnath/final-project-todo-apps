# TaskFlow

A modern, full-featured **Todo List** app built with Flutter and Supabase.

## Features
- ✅ Create, edit, and delete tasks
- 🎯 Priority levels: Low / Medium / High
- ☑️ One-tap toggle to mark tasks done
- 📊 Progress bar showing completion rate
- 🔍 Filter: All / Active / Done
- 🔐 Auth: Register & Login via Supabase
- 🌙 Dark theme with emerald-green accents

## Setup

1. Create a Supabase project at https://supabase.com
2. Run `supabase_setup.sql` in the SQL editor
3. Update `url` and `anonKey` in `lib/main.dart`
4. Run `flutter pub get && flutter run`

## Dependencies
- `supabase_flutter` – backend & auth
- `google_fonts` – Inter typeface
- `flutter_animate` – micro-animations
- `intl` – date formatting
