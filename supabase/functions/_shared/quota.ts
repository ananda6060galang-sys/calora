// Shared server-side authentication & atomic AI quota helpers for Calora Edge Functions.
import { createClient } from "npm:@supabase/supabase-js@2";

export const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export const FREE_AI_SCAN_DAILY_LIMIT = 3;
export const FREE_AI_INSIGHTS_WEEKLY_LIMIT = 1;

export type AiFeatureName = "scan_food" | "generate_insights";

export interface QuotaEnvelope {
  feature: AiFeatureName;
  isPremium: boolean;
  used: number;
  limit: number;
  remaining: number;
  periodKey: string;
}

export function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json",
    },
  });
}

export function getUtcDayKey(date = new Date()): string {
  return date.toISOString().slice(0, 10);
}

export function getUtcIsoWeekKey(date = new Date()): string {
  const d = new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
  );
  const dayNum = d.getUTCDay() || 7;
  d.setUTCDate(d.getUTCDate() + 4 - dayNum);
  const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
  const weekNo = Math.ceil(
    ((d.getTime() - yearStart.getTime()) / 86400000 + 1) / 7
  );
  return `${d.getUTCFullYear()}-W${String(weekNo).padStart(2, "0")}`;
}

export async function authenticateUser(
  req: Request
): Promise<{ user: any; supabaseClient?: any; errorResponse?: Response }> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return {
      user: null,
      errorResponse: jsonResponse({ error: "Unauthorized", code: "UNAUTHORIZED" }, 401),
    };
  }

  const token = authHeader.replace(/^Bearer\s+/i, "").trim();
  if (!token) {
    return {
      user: null,
      errorResponse: jsonResponse({ error: "Unauthorized", code: "UNAUTHORIZED" }, 401),
    };
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";

  if (!supabaseUrl || !supabaseAnonKey) {
    console.error("Missing SUPABASE_URL or SUPABASE_ANON_KEY environment variables");
    return {
      user: null,
      errorResponse: jsonResponse({ error: "Server configuration error" }, 500),
    };
  }

  try {
    const supabaseClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: {
        headers: { Authorization: authHeader },
      },
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });

    const {
      data: { user },
      error,
    } = await supabaseClient.auth.getUser(token);

    if (error || !user) {
      return {
        user: null,
        errorResponse: jsonResponse({ error: "Unauthorized", code: "UNAUTHORIZED" }, 401),
      };
    }

    return { user, supabaseClient };
  } catch (err: any) {
    console.error("Auth verification failed:", err.message);
    return {
      user: null,
      errorResponse: jsonResponse({ error: "Unauthorized", code: "UNAUTHORIZED" }, 401),
    };
  }
}

export async function reserveQuota(
  supabaseClient: any,
  feature: AiFeatureName,
  periodKey: string,
  limit: number
): Promise<{ allowed: boolean; quota?: QuotaEnvelope; errorResponse?: Response }> {
  const { data, error } = await supabaseClient.rpc("consume_ai_quota", {
    p_feature: feature,
    p_period_key: periodKey,
    p_limit: limit,
  });

  if (error || !data) {
    console.error(`[quota] consume_ai_quota RPC error for ${feature}:`, error?.message);
    return {
      allowed: false,
      errorResponse: jsonResponse(
        {
          success: false,
          code: "QUOTA_CHECK_FAILED",
          error: "Unable to verify AI usage quota right now.",
        },
        503
      ),
    };
  }

  const quota: QuotaEnvelope = {
    feature,
    isPremium: Boolean(data.is_premium),
    used: Number(data.used ?? 0),
    limit: Number(data.limit ?? limit),
    remaining: Number(data.remaining ?? 0),
    periodKey: String(data.period_key ?? periodKey),
  };

  if (!data.allowed) {
    return {
      allowed: false,
      quota,
      errorResponse: jsonResponse(
        {
          success: false,
          code: "QUOTA_EXCEEDED",
          error:
            feature === "scan_food"
              ? "Free daily AI food scan limit reached."
              : "Free weekly AI insights limit reached.",
          quota,
        },
        429
      ),
    };
  }

  return { allowed: true, quota };
}

export async function refundQuotaOnFailure(
  userId: string,
  feature: AiFeatureName,
  periodKey: string,
  isPremium: boolean
): Promise<void> {
  if (isPremium) return;

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    console.warn("[quota] SUPABASE_SERVICE_ROLE_KEY unavailable; skipping refund");
    return;
  }

  try {
    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { error } = await adminClient.rpc("refund_ai_quota", {
      p_user_id: userId,
      p_feature: feature,
      p_period_key: periodKey,
    });
    if (error) {
      console.error(`[quota] refund_ai_quota error for ${feature}:`, error.message);
    }
  } catch (err: any) {
    console.error(`[quota] refund_ai_quota exception:`, err.message);
  }
}
