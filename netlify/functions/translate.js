const SUPABASE_TUTOR_URL =
  "https://rfedxyhdksjbedwxkmdn.supabase.co/functions/v1/tutor";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export async function handler(event) {
  if (event.httpMethod === "OPTIONS") {
    return { statusCode: 204, headers: corsHeaders, body: "" };
  }

  if (event.httpMethod !== "POST") {
    return {
      statusCode: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      body: JSON.stringify({ error: "Method Not Allowed" }),
    };
  }

  const supabaseKey =
    process.env.SUPABASE_ANON_KEY || process.env.VITE_SUPABASE_ANON_KEY || "";

  try {
    const headers = { "Content-Type": "application/json" };
    if (supabaseKey) {
      headers.apikey = supabaseKey;
      headers.Authorization = `Bearer ${supabaseKey}`;
    }

    const res = await fetch(SUPABASE_TUTOR_URL, {
      method: "POST",
      headers,
      body: event.body || "{}",
    });

    const rawText = await res.text();
    let parsed;
    try {
      parsed = JSON.parse(rawText);
    } catch {
      parsed = { result: rawText };
    }

    // Bóc đúng chuỗi bản dịch để tránh lỗi [object Object]
    const output =
      typeof parsed?.result === "string"
        ? parsed.result
        : typeof parsed?.translation === "string"
        ? parsed.translation
        : typeof parsed?.text === "string"
        ? parsed.text
        : JSON.stringify(parsed);

    return {
      statusCode: res.status,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      body: JSON.stringify({
        result: output,
        translation: output,
        text: output,
        modelUsed: parsed?.modelUsed || null,
      }),
    };
  } catch (err) {
    return {
      statusCode: 502,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      body: JSON.stringify({ error: String(err) }),
    };
  }
}
