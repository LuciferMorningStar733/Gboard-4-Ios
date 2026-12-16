// Optional self-hosted HTTPS relay so your Gemini API key never lives on the phone.
// Deploy on Cloudflare Workers with secret GEMINI_API_KEY set via `wrangler secret put GEMINI_API_KEY`.
export default {
  async fetch(request, env) {
    if (request.method !== "POST") return new Response("Method Not Allowed", { status: 405 });
    const { snippet } = await request.json();
    if (!snippet || typeof snippet !== "string" || snippet.length > 300) {
      return new Response("Invalid snippet", { status: 400 });
    }
    const listResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models?key=${env.GEMINI_API_KEY}`);
    if (listResp.status === 429) return new Response("Quota exceeded", { status: 429 });
    const listJson = await listResp.json();
    const modelObj = (listJson.models || []).find(
      (m) => (m.supportedGenerationMethods || []).includes("generateContent") && m.name.includes("flash") && !m.name.includes("tts") && !m.name.includes("image")
    );
    if (!modelObj) return new Response("No compatible Gemini model available", { status: 503 });
    const modelName = modelObj.name.replace("models/", "");

    const genResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${modelName}:generateContent?key=${env.GEMINI_API_KEY}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ parts: [{ text: `Fix spelling and grammar only. Preserve Indian English and Hinglish. Return ONLY corrected text:\n${snippet}` }] }],
        generationConfig: { temperature: 0.1, maxOutputTokens: 128 }
      })
    });
    if (genResp.status === 429) return new Response("Quota exceeded", { status: 429 });
    const genJson = await genResp.json();
    const text = genJson?.candidates?.[0]?.content?.parts?.[0]?.text || "";
    return Response.json({ text: text.trim(), model: modelName });
  }
};
