// ai/graphs/main-graph.js
import { StateGraph, END } from '@langchain/langgraph';
import { plannerAgentNode } from '../../backend/src/services/agents/planner-agent.js';
import { healthAgentNode } from '../../backend/src/services/agents/health-agent.js';
import { studyAgentNode } from '../../backend/src/services/agents/study-agent.js';
import { careerAgentNode } from '../../backend/src/services/agents/career-agent.js';
import { newsAgentNode } from '../../backend/src/services/agents/news-agent.js';
import { memoryAgentNode } from '../../backend/src/services/agents/memory-agent.js';
import { responseSynthesizerNode } from '../../backend/src/services/agents/response-synthesizer.js';
import { memoryWriterNode } from '../../backend/src/services/agents/memory-writer.js';
import { ollamaService } from '../../backend/src/services/ai/ollama.service.js';
import { PRIMARY_MODEL } from '../../backend/src/config/ollama.js';

// ── State shape ───────────────────────────────────────────────────────────
const channels = {
    messages:       { value: (a, b) => b ?? a, default: () => [] },
    userId:         { value: (a, b) => b ?? a, default: () => null },
    intent:         { value: (a, b) => b ?? a, default: () => null },
    memories:       { value: (a, b) => b ?? a, default: () => [] },
    planData:       { value: (a, b) => b ?? a, default: () => null },
    healthData:     { value: (a, b) => b ?? a, default: () => null },
    studyData:      { value: (a, b) => b ?? a, default: () => null },
    careerData:     { value: (a, b) => b ?? a, default: () => null },
    newsContext:    { value: (a, b) => b ?? a, default: () => null },
    synthesisPrompt:{ value: (a, b) => b ?? a, default: () => null },
    currentMessageId:{ value: (a, b) => b ?? a, default: () => null },
    memoriesWritten:{ value: (a, b) => b ?? a, default: () => 0 },
};

// ── Intent classifier ─────────────────────────────────────────────────────
async function intentClassifierNode(state) {
    const lastMsg = state.messages.filter(m => m.role === 'user').slice(-1)[0]?.content ?? '';

    const prompt = `Classify the intent of this user message into exactly one of these categories:
planning, health, study, career, news, general

Rules:
- "planning" = tasks, schedule, today, tomorrow, plan my day, what should I do
- "health" = water, sleep, exercise, habits, mood, energy, wellness
- "study" = exam, assignment, subject, revision, learning, university
- "career" = job, internship, skill, resume, interview, project, application
- "news" = news, what's happening, AI trends, tech, industry
- "general" = everything else, greetings, personal questions, memory queries

Message: "${lastMsg.slice(0, 500)}"

Respond with ONLY the single category word, nothing else.`;

    try {
        const raw = await ollamaService.generate({
            model: PRIMARY_MODEL,
            prompt,
            options: { temperature: 0.1, num_predict: 10 },
        });
        const intent = raw.response.trim().toLowerCase().replace(/[^a-z]/g, '');
        const valid = ['planning', 'health', 'study', 'career', 'news', 'general'];
        return { intent: valid.includes(intent) ? intent : 'general' };
    } catch {
        return { intent: 'general' };
    }
}

// ── Memory agent node ─────────────────────────────────────────────────────
async function memoryAgentNodeWrapper(state) {
    const result = await memoryAgentNode(state);
    return result;
}

// ── Router function ───────────────────────────────────────────────────────
function routeByIntent(state) {
    switch (state.intent) {
        case 'planning':  return 'planner_agent';
        case 'health':    return 'health_agent';
        case 'study':     return 'study_agent';
        case 'career':    return 'career_agent';
        case 'news':      return 'news_agent';
        default:          return 'memory_agent';
    }
}

// ── Build graph ───────────────────────────────────────────────────────────
const workflow = new StateGraph({ channels });

// Add all nodes
workflow.addNode('intent_classifier',    intentClassifierNode);
workflow.addNode('planner_agent',        plannerAgentNode);
workflow.addNode('health_agent',         healthAgentNode);
workflow.addNode('study_agent',          studyAgentNode);
workflow.addNode('career_agent',         careerAgentNode);
workflow.addNode('news_agent',           newsAgentNode);
workflow.addNode('memory_agent',         memoryAgentNodeWrapper);
workflow.addNode('response_synthesizer', responseSynthesizerNode);
workflow.addNode('memory_writer',        memoryWriterNode);

// Entry point
workflow.setEntryPoint('intent_classifier');

// After classifier → route to correct domain agent
workflow.addConditionalEdges('intent_classifier', routeByIntent, {
    planner_agent: 'planner_agent',
    health_agent:  'health_agent',
    study_agent:   'study_agent',
    career_agent:  'career_agent',
    news_agent:    'news_agent',
    memory_agent:  'memory_agent',
});

// All domain agents → memory retrieval
workflow.addEdge('planner_agent',  'memory_agent');
workflow.addEdge('health_agent',   'memory_agent');
workflow.addEdge('study_agent',    'memory_agent');
workflow.addEdge('career_agent',   'memory_agent');
workflow.addEdge('news_agent',     'memory_agent');

// Memory agent → synthesis → write → end
workflow.addEdge('memory_agent',         'response_synthesizer');
workflow.addEdge('response_synthesizer', 'memory_writer');
workflow.addEdge('memory_writer',        END);

// Compile
export const harryGraph = workflow.compile();
export default harryGraph;