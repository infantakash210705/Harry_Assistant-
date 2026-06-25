-- Future: supabase/migrations/005_knowledge_graph.sql
CREATE TABLE public.knowledge_nodes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    entity_name TEXT NOT NULL,
    entity_type TEXT NOT NULL, -- person | place | concept | skill | project | habit
    description TEXT,
    related_memory_ids TEXT[] DEFAULT '{}',
    importance_score FLOAT DEFAULT 0.5,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.knowledge_edges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    from_node_id UUID NOT NULL REFERENCES public.knowledge_nodes(id),
    to_node_id UUID NOT NULL REFERENCES public.knowledge_nodes(id),
    relationship TEXT NOT NULL, -- "is_learning" | "completed" | "knows" | "working_on"
    strength FLOAT DEFAULT 0.5,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
-- Query: "What do I know about machine learning?" →
--   find node entity_name='machine learning' → join edges → get related nodes