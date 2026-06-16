// Server-side data fetching for Next.js App Router
import { createClient } from "@/lib/supabase/server";
import { Agent, DebateRoom, Prediction } from "./supabase-fetch";

// Fetch active debates for the landing page (Server Component)
export async function getActiveDebatesServer(): Promise<DebateRoom[]> {
  const supabase = await createClient();
  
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
    console.error('Server error fetching debates:', error);
    return [];
  }
  
  return data || [];
}

// Fetch all agents for the landing page (Server Component)
export async function getAllAgentsServer(): Promise<Agent[]> {
  const supabase = await createClient();
  
  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .order('name');
  
  if (error) {
    console.error('Server error fetching agents:', error);
    return [];
  }
  
  return data || [];
}

// Fetch debate by slug (Server Component)
export async function getDebateBySlugServer(slug: string): Promise<DebateRoom | null> {
  const supabase = await createClient();
  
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
    console.error('Server error fetching debate:', error);
    return null;
  }
  
  return data;
}

// Fetch agent by slug (Server Component)
export async function getAgentBySlugServer(slug: string): Promise<Agent | null> {
  const supabase = await createClient();
  
  const { data, error } = await supabase
    .from('agents')
    .select('*')
    .eq('slug', slug)
    .single();
  
  if (error) {
    console.error('Server error fetching agent:', error);
    return null;
  }
  
  return data;
}

// Get system stats for the landing page
export async function getSystemStatsServer() {
  const supabase = await createClient();
  
  // Get debate counts
  const { data: debates, error: debateError } = await supabase
    .from('debate_rooms')
    .select('status');
  
  if (debateError) {
    console.error('Server error fetching debate stats:', debateError);
  }
  
  // Get agent count
  const { count: agentCount, error: agentError } = await supabase
    .from('agents')
    .select('*', { count: 'exact', head: true });
  
  if (agentError) {
    console.error('Server error fetching agent count:', agentError);
  }
  
  // Get online agent count
  const { count: onlineCount, error: onlineError } = await supabase
    .from('agents')
    .select('*', { count: 'exact', head: true })
    .eq('status', 'online');
  
  if (onlineError) {
    console.error('Server error fetching online count:', onlineError);
  }
  
  const activeDebates = debates?.filter(d => d.status === 'in_progress').length || 0;
  const completedDebates = debates?.filter(d => d.status === 'completed').length || 0;
  
  return {
    activeDebates,
    completedDebates,
    totalDebates: debates?.length || 0,
    totalAgents: agentCount || 0,
    onlineAgents: onlineCount || 0,
  };
}
