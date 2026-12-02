-- Add 'needs_revision' status to public.food_request and allow owners to revise or withdraw items flagged for revision.

ALTER TABLE public.food_request
  DROP CONSTRAINT IF EXISTS food_request_status_check;

ALTER TABLE public.food_request
  ADD CONSTRAINT food_request_status_check
  CHECK (status = ANY (ARRAY['pending'::text, 'needs_revision'::text, 'approved'::text, 'rejected'::text]));

DROP POLICY IF EXISTS "Users can update their own food requests" ON public.food_request;
CREATE POLICY "Users can update their own food requests"
  ON public.food_request
  FOR UPDATE
  USING (
    ((SELECT auth.uid()) = user_id)
    AND (status = ANY (ARRAY['pending'::text, 'needs_revision'::text, 'rejected'::text]))
  )
  WITH CHECK (
    ((SELECT auth.uid()) = user_id)
    AND (status = 'pending'::text)
  );

DROP POLICY IF EXISTS "Users can withdraw their own food requests" ON public.food_request;
CREATE POLICY "Users can withdraw their own food requests"
  ON public.food_request
  FOR DELETE
  USING (
    ((SELECT auth.uid()) = user_id)
    AND (status = ANY (ARRAY['pending'::text, 'needs_revision'::text, 'rejected'::text]))
  );
