# Campo

Campo is a Flutter social network for RMUTT students, lecturers, and staff. It uses Supabase for authentication, PostgreSQL data, realtime chat, and media storage.

## Features

- Email registration, login, profile editing, avatar cropping, and public/private profiles
- Timeline feed sorted by newest posts
- Text, image, and short-video posts
- Edit/delete your own posts
- Post visibility: public, friends (people you follow), or private
- Like, dislike, emoji reactions, reaction counts, and comments
- Comments with emoji, GIPHY, images, and short videos
- User and hashtag search in one search box
- Tappable hashtags with a page showing matching posts
- Follow/unfollow users and see follow status in the feed
- One-to-one chat with text, images, GIFs, and videos
- Create, edit, join, leave, and delete course groups
- Group timelines with posts and comments
- In-app notifications and post reporting
- Light and dark themes

## Tech stack

- Flutter / Dart
- Riverpod for state management
- Supabase: Auth, PostgreSQL, Realtime, and Storage
- `video_player` for short videos
- `image_picker` for images and videos
- GIPHY API for GIF search

## Requirements

- Flutter SDK with Dart 3.13.1 or newer
- Android Studio or Xcode, depending on the target platform
- A Supabase project with the Campo schema, tables, RLS policies, Storage bucket, and Realtime configuration
- A GIPHY API key for GIF search

Check the local Flutter installation:

```bash
flutter doctor
```

## Installation

1. Clone the repository:

   ```bash
   git clone <repository-url>
   cd campo
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Create a `.env` file in the project root:

   ```env
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-publishable-or-anon-key
   GIPHY_API_KEY=your-giphy-api-key
   ```

   Use only the public/publishable Supabase key. Never put a `service_role` or secret key in the app, and do not commit `.env`.

4. Configure Supabase before starting the app. The project expects tables including `profiles`, `posts`, `comments`, `reactions`, `follows`, `notifications`, `groups`, `group_members`, `conversations`, `conversation_participants`, `messages`, and `reports`, together with suitable RLS policies.

   The repository does not contain the Supabase schema or migration folder. Apply the schema and policies from your Supabase project separately. For the current post visibility enum, the database must support:

   ```sql
   ALTER TYPE public.post_visibility
   ADD VALUE IF NOT EXISTS 'friends';
   ```

5. Start the app:

   ```bash
   flutter run
   ```

## Basic usage

1. Register or sign in.
2. Open the feed to view posts.
3. Tap the create-post button to publish text, images, or a short video.
4. Choose who can see each post: public, friends, or private.
5. Use the search icon to search users and hashtags together.
6. Open a post to react, comment, attach media, or report it.
7. Open Chat to start a one-to-one conversation.
8. Open Groups to create or join a course group.

## Media limits

- Up to four images per post
- One short video per post
- Images: approximately 5 MB per file
- Videos: approximately 50 MB per file
- Supported media includes JPEG, PNG, WebP, GIF, MP4, MOV, M4V, and WebM, subject to Storage policies
- GIPHY GIFs are stored as URLs rather than uploaded to Storage

## Common commands

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Testing checklist

- Register and sign in with a test account.
- Create public, friends, and private posts, then verify visibility with another account.
- Edit an old post and change its visibility.
- Test image, video, emoji, GIPHY, and comment attachments.
- Test follow/unfollow and the status shown in the feed.
- Test user/hashtag search and tapping a hashtag.
- Test one-to-one chat and group membership actions.

## Project structure

```text
lib/
├── core/                 Theme and shared utilities
├── data/                 Shared repositories such as Storage and GIPHY
├── features/             Auth, feed, posts, profiles, search, chat, groups, reports, and settings
└── shared_widgets/       Reusable avatars, media, hashtag, and picker widgets
```

Each feature is organized into `data`, `application`, and `presentation` layers where appropriate.

## Security notes

- Enable Row Level Security on every Supabase table.
- Enforce ownership and post visibility in database policies, not only in the UI.
- Never ship a `service_role` key in the mobile app.
- Review Storage policies for uploads and reads.
- Treat the current in-app notifications as non-push notifications.
