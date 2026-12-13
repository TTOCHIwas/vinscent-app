import { createServiceRoleClient } from '../_shared/supabase.ts';
import { createWaitlistHandler } from './handler.ts';

const supabase = createServiceRoleClient();
Deno.serve(createWaitlistHandler(async (email) => {
  const { error } = await supabase.rpc('register_android_interest', { address: email });
  if (error) throw error;
}));
