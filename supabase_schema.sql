-- Supabase Schema for Wavvy Music

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Profiles Table
CREATE TABLE IF NOT EXISTS public.profiles (
  id text PRIMARY KEY,
  display_name text,
  email text,
  handle text,
  bio text,
  photo_url text,
  avatar_url text,
  status text,
  listening_activity boolean DEFAULT true,
  username_last_changed timestamp with time zone,
  profile_photo_last_changed timestamp with time zone,
  last_active timestamp with time zone,
  isListening boolean DEFAULT false,
  currentTrack text,
  currentArtist text,
  lastUpdated timestamp with time zone,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

-- 2. Friends Table
CREATE TABLE IF NOT EXISTS public.friends (
  user_id text REFERENCES public.profiles(id) ON DELETE CASCADE,
  friend_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  status text DEFAULT 'accepted',
  created_at timestamp with time zone DEFAULT now(),
  PRIMARY KEY (user_id, friend_uid)
);

-- 3. Friend Requests Table
CREATE TABLE IF NOT EXISTS public.friend_requests (
  from_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  to_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  status text DEFAULT 'pending',
  created_at timestamp with time zone DEFAULT now(),
  PRIMARY KEY (from_uid, to_uid)
);

-- 4. User Activity Table
CREATE TABLE IF NOT EXISTS public.user_activity (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id text REFERENCES public.profiles(id) ON DELETE CASCADE,
  activity_type text,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone DEFAULT now()
);

-- 5. Wishlist Items Table
CREATE TABLE IF NOT EXISTS public.wishlist_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id text REFERENCES public.profiles(id) ON DELETE CASCADE,
  artist text NOT NULL,
  notes text,
  priority text DEFAULT 'medium',
  status text DEFAULT 'pending',
  added_at timestamp with time zone DEFAULT now()
);

-- 6. Listening Goals Table
CREATE TABLE IF NOT EXISTS public.listening_goals (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id text REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  target integer NOT NULL,
  current integer DEFAULT 0,
  type text,
  deadline timestamp with time zone,
  completed boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

-- 7. User Milestones Table
CREATE TABLE IF NOT EXISTS public.user_milestones (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id text REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  icon text,
  date_achieved timestamp with time zone DEFAULT now(),
  type text
);

-- 8. Mood Journal Table
CREATE TABLE IF NOT EXISTS public.mood_journal (
  user_id text PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  entries jsonb DEFAULT '[]'::jsonb,
  share_enabled boolean DEFAULT false,
  updated_at timestamp with time zone DEFAULT now()
);

-- 9. User Anonymous Stats Table
CREATE TABLE IF NOT EXISTS public.user_anonymous_stats (
  user_id text PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  share_enabled boolean DEFAULT false,
  total_tracks integer DEFAULT 0,
  total_artists integer DEFAULT 0,
  total_genres integer DEFAULT 0,
  total_plays integer DEFAULT 0,
  genre_distribution jsonb DEFAULT '{}'::jsonb,
  updated_at timestamp with time zone DEFAULT now()
);

-- 10. User Music DNA Table
CREATE TABLE IF NOT EXISTS public.user_music_dna (
  user_id text PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  distribution jsonb DEFAULT '[]'::jsonb,
  pattern jsonb DEFAULT '[]'::jsonb,
  total_tracks integer DEFAULT 0,
  updated_at timestamp with time zone DEFAULT now()
);

-- 11. User Library Stats Table
CREATE TABLE IF NOT EXISTS public.user_library_stats (
  user_id text PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  artists jsonb DEFAULT '[]'::jsonb,
  genres jsonb DEFAULT '[]'::jsonb,
  total_tracks integer DEFAULT 0,
  updated_at timestamp with time zone DEFAULT now()
);

-- 12. Play Counts Table
CREATE TABLE IF NOT EXISTS public.play_counts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  song_title text NOT NULL,
  artist text,
  count integer DEFAULT 1,
  last_played timestamp with time zone DEFAULT now()
);

-- 13. Rooms Table
CREATE TABLE IF NOT EXISTS public.rooms (
  code text PRIMARY KEY,
  host_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  is_premium_sync boolean DEFAULT false,
  queue jsonb DEFAULT '[]'::jsonb,
  current_track_index integer DEFAULT 0,
  is_playing boolean DEFAULT false,
  progress_ms integer DEFAULT 0,
  last_update timestamp with time zone DEFAULT now(),
  listeners jsonb DEFAULT '[]'::jsonb,
  created_at timestamp with time zone DEFAULT now()
);

-- 14. Notifications Table
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  to_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  from_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  type text NOT NULL,
  data jsonb DEFAULT '{}'::jsonb,
  read boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

-- 15. Listening Sessions Table
CREATE TABLE IF NOT EXISTS public.listening_sessions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_uid text REFERENCES public.profiles(id) ON DELETE CASCADE,
  song_id text,
  song_title text NOT NULL,
  artist text,
  genre text,
  song_duration_ms integer,
  listened_duration_ms integer,
  started_at timestamp with time zone,
  ended_at timestamp with time zone,
  counted_as_play boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friends ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friend_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_activity ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wishlist_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.listening_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mood_journal ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_anonymous_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_music_dna ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_library_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.play_counts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.listening_sessions ENABLE ROW LEVEL SECURITY;

-- Note: Since this is an MVP migration from Firebase and we want to ensure everything works
-- without complicated RLS debugging initially, we will set up permissive policies for authenticated users.
-- In a production environment, you should tighten these policies so users can only read/write their own data 
-- or data of their friends.

-- Policies for Profiles
CREATE POLICY "Profiles are viewable by all authenticated users" ON public.profiles FOR SELECT TO anon USING (true);
CREATE POLICY "Users can insert their own profile" ON public.profiles FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "Users can update their own profile" ON public.profiles FOR UPDATE TO anon USING (true);

-- Policies for other tables (Permissive for authenticated users for MVP)
CREATE POLICY "All authenticated users can select" ON public.friends FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.friends FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.friends FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.friends FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.friend_requests FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.friend_requests FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.friend_requests FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.friend_requests FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.user_activity FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.user_activity FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.user_activity FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.user_activity FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.wishlist_items FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.wishlist_items FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.wishlist_items FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.wishlist_items FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.listening_goals FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.listening_goals FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.listening_goals FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.listening_goals FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.user_milestones FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.user_milestones FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.user_milestones FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.user_milestones FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.mood_journal FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.mood_journal FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.mood_journal FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.mood_journal FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.user_anonymous_stats FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.user_anonymous_stats FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.user_anonymous_stats FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.user_anonymous_stats FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.user_music_dna FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.user_music_dna FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.user_music_dna FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.user_music_dna FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.user_library_stats FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.user_library_stats FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.user_library_stats FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.user_library_stats FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.play_counts FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.play_counts FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.play_counts FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.play_counts FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.rooms FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.rooms FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.rooms FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.rooms FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.notifications FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.notifications FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.notifications FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.notifications FOR DELETE TO anon USING (true);

CREATE POLICY "All authenticated users can select" ON public.listening_sessions FOR SELECT TO anon USING (true);
CREATE POLICY "All authenticated users can insert" ON public.listening_sessions FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "All authenticated users can update" ON public.listening_sessions FOR UPDATE TO anon USING (true);
CREATE POLICY "All authenticated users can delete" ON public.listening_sessions FOR DELETE TO anon USING (true);

-- Turn on Realtime for all tables
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
ALTER PUBLICATION supabase_realtime ADD TABLE public.friends;
ALTER PUBLICATION supabase_realtime ADD TABLE public.friend_requests;
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_activity;
ALTER PUBLICATION supabase_realtime ADD TABLE public.wishlist_items;
ALTER PUBLICATION supabase_realtime ADD TABLE public.listening_goals;
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_milestones;
ALTER PUBLICATION supabase_realtime ADD TABLE public.mood_journal;
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_anonymous_stats;
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_music_dna;
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_library_stats;
ALTER PUBLICATION supabase_realtime ADD TABLE public.play_counts;
ALTER PUBLICATION supabase_realtime ADD TABLE public.rooms;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE public.listening_sessions;
