-- ============================================================================
-- Calora — Server-Side AI Usage Quota Tracking & Atomic Enforcement
-- ============================================================================
-- Enforces Free vs Premium AI usage limits reliably on the backend:
--   - scan_food:         3 free scans per UTC day   (unlimited for is_premium)
--   - generate_insights: 1 free insight per ISO week (unlimited for is_premium)
--
-- Security & Concurrency:
--   - RLS permits authenticated users to SELECT only their own rows.
--   - No client INSERT/UPDATE/DELETE policies exist; mutations happen only via
--     SECURITY DEFINER RPCs using atomic INSERT ... ON CONFLICT DO UPDATE WHERE
--     to prevent race conditions from concurrent requests.
--   - refund_ai_quota is restricted to service_role so clients cannot restore
--     their own quota directly.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.ai_usage_counters (
  user_id     uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  feature     text NOT NULL CHECK (feature IN ('scan_food', 'generate_insights')),
  period_key  text NOT NULL,
  used_count  integer NOT NULL DEFAULT 0 CHECK (used_count >= 0),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, feature, period_key)
);

ALTER TABLE public.ai_usage_counters ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can read their own AI usage counters" ON public.ai_usage_counters;
CREATE POLICY "Users can read their own AI usage counters"
  ON public.ai_usage_counters FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- ── Read current entitlement + usage status for authenticated user ───────────
CREATE OR REPLACE FUNCTION public.get_ai_quota_status(
  p_feature text,
  p_period_key text,
  p_limit integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_premium boolean := false;
  v_used integer := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF p_feature NOT IN ('scan_food', 'generate_insights') THEN
    RAISE EXCEPTION 'Unsupported AI feature: %', p_feature;
  END IF;

  SELECT COALESCE(p.is_premium, false)
    INTO v_is_premium
    FROM public.profiles p
   WHERE p.id = v_uid;

  SELECT COALESCE(c.used_count, 0)
    INTO v_used
    FROM public.ai_usage_counters c
   WHERE c.user_id = v_uid
     AND c.feature = p_feature
     AND c.period_key = p_period_key;

  v_used := COALESCE(v_used, 0);

  RETURN jsonb_build_object(
    'feature', p_feature,
    'period_key', p_period_key,
    'is_premium', COALESCE(v_is_premium, false),
    'used', v_used,
    'limit', p_limit,
    'remaining', CASE
      WHEN COALESCE(v_is_premium, false) THEN p_limit
      ELSE GREATEST(p_limit - v_used, 0)
    END
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_ai_quota_status(text, text, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_ai_quota_status(text, text, integer) TO authenticated;

-- ── Atomically check entitlement & reserve 1 Free quota unit ─────────────────
-- Prevents concurrent requests from exceeding p_limit via row-level upsert lock.
CREATE OR REPLACE FUNCTION public.consume_ai_quota(
  p_feature text,
  p_period_key text,
  p_limit integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_is_premium boolean := false;
  v_new_used integer := 0;
  v_current_used integer := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF p_feature NOT IN ('scan_food', 'generate_insights') THEN
    RAISE EXCEPTION 'Unsupported AI feature: %', p_feature;
  END IF;

  SELECT COALESCE(p.is_premium, false)
    INTO v_is_premium
    FROM public.profiles p
   WHERE p.id = v_uid;

  IF COALESCE(v_is_premium, false) THEN
    RETURN jsonb_build_object(
      'allowed', true,
      'is_premium', true,
      'feature', p_feature,
      'period_key', p_period_key,
      'used', 0,
      'limit', p_limit,
      'remaining', p_limit
    );
  END IF;

  IF p_limit <= 0 THEN
    RETURN jsonb_build_object(
      'allowed', false,
      'is_premium', false,
      'feature', p_feature,
      'period_key', p_period_key,
      'used', 0,
      'limit', p_limit,
      'remaining', 0
    );
  END IF;

  INSERT INTO public.ai_usage_counters (user_id, feature, period_key, used_count, updated_at)
  VALUES (v_uid, p_feature, p_period_key, 1, now())
  ON CONFLICT (user_id, feature, period_key) DO UPDATE
    SET used_count = public.ai_usage_counters.used_count + 1,
        updated_at = now()
  WHERE public.ai_usage_counters.used_count < p_limit
  RETURNING used_count INTO v_new_used;

  IF v_new_used IS NULL THEN
    SELECT COALESCE(c.used_count, p_limit)
      INTO v_current_used
      FROM public.ai_usage_counters c
     WHERE c.user_id = v_uid
       AND c.feature = p_feature
       AND c.period_key = p_period_key;

    RETURN jsonb_build_object(
      'allowed', false,
      'is_premium', false,
      'feature', p_feature,
      'period_key', p_period_key,
      'used', COALESCE(v_current_used, p_limit),
      'limit', p_limit,
      'remaining', 0
    );
  END IF;

  RETURN jsonb_build_object(
    'allowed', true,
    'is_premium', false,
    'feature', p_feature,
    'period_key', p_period_key,
    'used', v_new_used,
    'limit', p_limit,
    'remaining', GREATEST(p_limit - v_new_used, 0)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.consume_ai_quota(text, text, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.consume_ai_quota(text, text, integer) TO authenticated;

-- ── Refund 1 reserved unit when upstream AI call fails ───────────────────────
-- Restricted strictly to service_role (Edge Functions only).
CREATE OR REPLACE FUNCTION public.refund_ai_quota(
  p_user_id uuid,
  p_feature text,
  p_period_key text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.ai_usage_counters
     SET used_count = GREATEST(used_count - 1, 0),
         updated_at = now()
   WHERE user_id = p_user_id
     AND feature = p_feature
     AND period_key = p_period_key;
END;
$$;

REVOKE ALL ON FUNCTION public.refund_ai_quota(uuid, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.refund_ai_quota(uuid, text, text) TO service_role;
