// Optional self-hosted HTTPS relay so your Gemini API key never lives on the phone.
// Deploy on Cloudflare Workers with secret GEMINI_API_KEY set via `wrangler secret put GEMINI_API_KEY`.
export default {
  async fetch(request, env) {
    if (request.method !== "POST") return new Response("Method Not Allowed", { status: 405 });
    if (!env.RELAY_TOKEN || env.RELAY_TOKEN.length < 24 || request.headers.get("Authorization") !== "Bearer " + env.RELAY_TOKEN) return new Response(null,{status:401});
    const { snippet, language } = await request.json();
    if (!snippet || typeof snippet !== "string" || snippet.length > 280 || /[0-9@]/.test(snippet)) {
      return new Response("Invalid snippet", { status: 400 });
    }
    const instruction = ["English","Hindi","Hinglish (Roman Hindi)","Tamil","Telugu","Urdu"].includes(language)
      ? "Translate to " + language : "Fix spelling and grammar only. Preserve Indian English and Hinglish.";
    const listResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models`,{headers:{"x-goog-api-key":env.GEMINI_API_KEY}});
    if (listResp.status === 429) return new Response("Quota exceeded", { status: 429 });
    const listJson = await listResp.json();
    const modelObj = (listJson.models || []).find(
      (m) => (m.supportedGenerationMethods || []).includes("generateContent") && m.name.includes("flash") && !m.name.includes("tts") && !m.name.includes("image")
    );
    if (!modelObj) return new Response("No compatible Gemini model available", { status: 503 });
    const modelName = modelObj.name.replace("models/", "");

    const genResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${modelName}:generateContent`, {
      method: "POST",
      headers: { "x-goog-api-key":env.GEMINI_API_KEY, "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ parts: [{ text: `${instruction}. Return plain text only:\n${snippet}` }] }],
        generationConfig: { temperature: 0.1, maxOutputTokens: 128 }
      })
    });
    if (genResp.status === 429) return new Response("Quota exceeded", { status: 429 });
    const genJson = await genResp.json();
    const text = genJson?.candidates?.[0]?.content?.parts?.[0]?.text || "";
    if (!text) return new Response(null,{status:502});
    return Response.json({ text: text.trim(), model: modelName });
  }
};
