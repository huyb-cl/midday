-- Create get_payment_score function
-- This function calculates a payment health score for a team based on their invoice payment patterns
-- Returns a score (0-100) and a status (excellent/good/fair/poor)

CREATE OR REPLACE FUNCTION get_payment_score(p_team_id UUID)
RETURNS TABLE(score INTEGER, payment_status TEXT)
LANGUAGE plpgsql
AS $$
DECLARE
  total_invoices INTEGER;
  paid_on_time INTEGER;
  paid_late INTEGER;
  overdue_invoices INTEGER;
  avg_days_to_payment NUMERIC;
  calculated_score INTEGER;
  status TEXT;
BEGIN
  -- Count total non-draft invoices
  SELECT COUNT(*) INTO total_invoices
  FROM invoices
  WHERE invoices.team_id = p_team_id
    AND invoices.status != 'draft';

  -- Return default values if no invoices
  IF total_invoices = 0 THEN
    RETURN QUERY SELECT 100 AS score, 'excellent'::TEXT AS payment_status;
    RETURN;
  END IF;

  -- Count invoices paid on or before due date
  SELECT COUNT(*) INTO paid_on_time
  FROM invoices
  WHERE invoices.team_id = p_team_id
    AND invoices.status = 'paid'
    AND invoices.paid_at IS NOT NULL
    AND invoices.due_date IS NOT NULL
    AND invoices.paid_at <= invoices.due_date;

  -- Count invoices paid after due date
  SELECT COUNT(*) INTO paid_late
  FROM invoices
  WHERE invoices.team_id = p_team_id
    AND invoices.status = 'paid'
    AND invoices.paid_at IS NOT NULL
    AND invoices.due_date IS NOT NULL
    AND invoices.paid_at > invoices.due_date;

  -- Count currently overdue invoices
  SELECT COUNT(*) INTO overdue_invoices
  FROM invoices
  WHERE invoices.team_id = p_team_id
    AND invoices.status = 'overdue';

  -- Calculate average days to payment for paid invoices
  SELECT COALESCE(AVG(EXTRACT(DAY FROM (invoices.paid_at::timestamp - invoices.due_date::timestamp))), 0)
  INTO avg_days_to_payment
  FROM invoices
  WHERE invoices.team_id = p_team_id
    AND invoices.status = 'paid'
    AND invoices.paid_at IS NOT NULL
    AND invoices.due_date IS NOT NULL;

  -- Calculate score (0-100)
  -- Base score starts at 100
  calculated_score := 100;

  -- Deduct points for late payments (each late payment reduces score)
  calculated_score := calculated_score - (paid_late * 10);

  -- Deduct points for overdue invoices (more severe penalty)
  calculated_score := calculated_score - (overdue_invoices * 15);

  -- Deduct points based on average days late
  IF avg_days_to_payment > 0 THEN
    calculated_score := calculated_score - LEAST(FLOOR(avg_days_to_payment), 20)::INTEGER;
  END IF;

  -- Bonus points for consistent on-time payments
  IF total_invoices > 5 AND paid_on_time > (total_invoices * 0.9) THEN
    calculated_score := calculated_score + 10;
  END IF;

  -- Clamp score between 0 and 100
  calculated_score := GREATEST(0, LEAST(100, calculated_score));

  -- Determine payment status based on score
  IF calculated_score >= 90 THEN
    status := 'excellent';
  ELSIF calculated_score >= 75 THEN
    status := 'good';
  ELSIF calculated_score >= 50 THEN
    status := 'fair';
  ELSE
    status := 'poor';
  END IF;

  RETURN QUERY SELECT calculated_score AS score, status AS payment_status;
END;
$$;

-- Test the function (uncomment to test)
/*
SELECT * FROM get_payment_score('YOUR_TEAM_ID_HERE'::UUID);
*/

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_payment_score(UUID) TO authenticated;
