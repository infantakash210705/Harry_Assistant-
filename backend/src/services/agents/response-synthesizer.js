// backend/src/services/agents/response-synthesizer.js
import fs from 'fs/promises';
import path from 'path';

export async function responseSynthesizerNode(state) {
    const { userId, messages, intent, memories, planData, healthData, studyData, careerData, newsContext } = state;

    const memoryContext = memories.length > 0
        ? memories.sort((a, b) => a.distance - b.distance).slice(0, 8).map(m => `• ${m.content}`).join('\n')
        : 'No specific memories retrieved.';

    const domainSections = [];
    if (planData) {
        const tasks = planData.openTasks?.slice(0, 5) || [];
        domainSections.push(`TODAY'S PLAN:\n${planData.existingPlan?.focus_theme || 'No plan yet'}\nOpen: ${tasks.map(t => t.title).join(', ') || 'none'}`);
    }
    if (healthData?.today) {
        const h = healthData.today;
        domainSections.push(`HEALTH TODAY: Water ${h.water_ml}ml | Sleep ${h.sleep_hours}h | Mood ${h.mood}/5 | Energy ${h.energy_level}/5`);
    }
    if (studyData) {
        const urgent = studyData.subjects?.filter(s => s.daysUntilExam && s.daysUntilExam <= 14) || [];
        if (urgent.length) domainSections.push(`STUDY URGENCY: ${urgent.map(s => `${s.name} in ${s.daysUntilExam}d`).join(', ')}`);
    }
    if (newsContext?.length > 0) {
        domainSections.push(`RELEVANT NEWS:\n${newsContext.slice(0, 2).map(n => `• ${n.title}`).join('\n')}`);
    }

    const systemPromptTemplate = await fs.readFile(
        path.join(process.cwd(), 'ai/prompts/harry-system.md'), 'utf-8'
    );

    const history = messages.slice(-12).map(m => `${m.role === 'user' ? 'User' : 'Harry'}: ${m.content}`).join('\n');
    const userName = messages[0]?.userName || 'there';

    const systemPrompt = systemPromptTemplate
        .replace('{user_name}', userName)
        .replace('{memory_context}', memoryContext)
        .replace('{current_date}', new Date().toLocaleDateString('en', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' }))
        .replace('{domain_context}', domainSections.join('\n\n'));

    return { synthesisPrompt: `${systemPrompt}\n\n---\nCONVERSATION:\n${history}\nHarry:` };
}