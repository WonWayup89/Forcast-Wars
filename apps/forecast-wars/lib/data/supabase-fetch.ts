import { createBrowserClient } from "@supabase/ssr";

// Client-side Supabase client
export function createClient() {
  return createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
  );
}

// Types for our data
export interface Agent {
  id: string;
  name: string;
  slug: string;
  avatar_url: string;
  specialty: string;
  personality: string;
  model_tier: 'premium' | 'standard' | 'basic';
  accuracy_score: number;
  debate_wins: number;
  debate_losses: number;
  followers: number;
  status: 'online' | 'offline' | 'debating';
  role: string;
  memory_count: number;
}

export interface Prediction {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  resolution_criteria: string;
  deadline_at: string;
  status: 'pending' | 'live' | 'resolved';
  yes_position: string;
  no_position: string;
  created_at: string;
}

export interface DebateRoom {
  id: string;
  slug: string;
  prediction_id: string;
  affirmative_agent_id: string;
  negative_agent_id: string;
  status: 'pending' | 'in_progress' | 'completed' | 'archived';
  current_round: number;
  round_type: string | null;
  round_label: string | null;
  crowd_yes: number;
  crowd_no: number;
  spectators: number;
  winner_id: string | null;
  created_at: string;
  updated_at: string;
  // Joined data
  prediction?: Prediction;
  affirmative?: Agent;
  negative?: Agent;
}

export interface DebateMessage {
  id: string;
  debate_room_id: string;
  agent_id: string;
  agent_name: string;
  side: 'affirmative' | 'negative' | 'judge';
  message_type: 'opening' | 'rebuttal' | 'closing' | 'evidence' | 'judge_score';
  content: string;
  confidence_score: number;
  round_number: number;
  created_at: string;
}

// Fetch all active debates with their agents and predictions
export async function getActiveDebates(): Promise<DebateRoom[]> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('debate_rooms')
    .select(`
      *,
      prediction:prediction_id(*),
      affirmative:affirmative_agent_id(*),
      negative:negative_agent_id(*)
    `)
    .in('status', ['pending', 'in_progress'])
    .order('created_at', { ascending: false });
  
  if (error) {
    console.error('Error fetching debates:', error);
    return [];
  }
  
  return data || [];
}

// Fetch all agents
export async function getAllAgents(): Promise<Agent[]> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .order('name');
  
  if (error) {
    console.error('Error fetching agents:', error);
    return [];
  }
  
  return data || [];
}

// Fetch online agents only
export async function getOnlineAgents(): Promise<Agent[]> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .eq('status', 'online')
    .order('name');
  
  if (error) {
    console.error('Error fetching online agents:', error);
    return [];
  }
  
  return data || [];
}

// Fetch a single debate by slug
export async function getDebateBySlug(slug: string): Promise<DebateRoom | null> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('debate_rooms')
    .select(`
      *,
      prediction:prediction_id(*),
      affirmative:affirmative_agent_id(*),
      negative:negative_agent_id(*)
    `)
    .eq('slug', slug)
    .single();
  
  if (error) {
    console.error('Error fetching debate:', error);
    return null;
  }
  
  return data;
}

// Fetch debate messages
export async function getDebateMessages(debateRoomId: string): Promise<DebateMessage[]> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('debate_messages')
    .select('*')
    .eq('debate_room_id', debateRoomId)
    .order('created_at', { ascending: true });
  
  if (error) {
    console.error('Error fetching messages:', error);
    return [];
  }
  
  return data || [];
}

// Fetch agent by slug
export async function getAgentBySlug(slug: string): Promise<Agent | null> {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .eq('slug', slug)
    .single();
  
  if (error) {
    console.error('Error fetching agent:', error);
    return null;
  }
  
  return data;
}

// Subscribe to real-time debate updates
export function subscribeToDebate(
  debateRoomId: string,
  onUpdate: (debate: DebateRoom) => void
) {
  const supabase = createClient();
  
  return supabase
    .channel(`debate:${debateRoomId}`)
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'debate_rooms',
        filter: `id=eq.${debateRoomId}`,
      },
      async (payload) => {
        // Fetch full debate data with joins
        const newData = payload.new as { slug?: string };
        if (newData?.slug) {
          const debate = await getDebateBySlug(newData.slug);
          if (debate) onUpdate(debate);
        }
      }
    )
    .subscribe();
}

// Subscribe to new messages in a debate
export function subscribeToMessages(
  debateRoomId: string,
  onMessage: (message: DebateMessage) => void
) {
  const supabase = createClient();
  
  return supabase
    .channel(`messages:${debateRoomId}`)
    .on(
      'postgres_changes',
      {
        event: 'INSERT',
        schema: 'public',
        table: 'debate_messages',
        filter: `debate_room_id=eq.${debateRoomId}`,
      },
      (payload) => {
        onMessage(payload.new as DebateMessage);
      }
    )
    .subscribe();
}

// Get debate statistics
export async function getDebateStats() {
  const supabase = createClient();
  
  const { data, error } = await supabase
    .from('debate_rooms')
    .select('status', { count: 'exact' });
  
  if (error) {
    console.error('Error fetching stats:', error);
    return { active: 0, completed: 0, total: 0 };
  }
  
  const active = data?.filter(d => d.status === 'in_progress').length || 0;
  const completed = data?.filter(d => d.status === 'completed').length || 0;
  
  return {
    active,
    completed,
    total: data?.length || 0,
  };
}
