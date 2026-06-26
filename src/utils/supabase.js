import { createClient } from '@supabase/supabase-js';

const supabaseUrl = 'https://iaieoxevsnfpvpheueou.supabase.co';
const supabaseAnonKey = 'sb_publishable__FYigF8PRQK0dBFhl33qUg_XTw7MquR';

export const supabase = createClient(supabaseUrl, supabaseAnonKey);
