-- Create get_runway_v4 function
-- This function calculates the runway (months until running out of money)
-- based on current bank balance and average burn rate
-- Returns a single number representing months of runway

CREATE OR REPLACE FUNCTION get_runway_v4(
  p_team_id UUID,
  p_date_from TIMESTAMPTZ,
  p_date_to TIMESTAMPTZ,
  p_base_currency TEXT DEFAULT NULL
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
  total_balance NUMERIC;
  avg_burn_rate NUMERIC;
  months_runway NUMERIC;
BEGIN
  -- Get total current balance from all enabled bank accounts
  SELECT COALESCE(
    SUM(
      CASE 
        WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
        THEN COALESCE(ba.base_balance, ba.balance)
        ELSE ba.balance
      END
    ), 0
  )
  INTO total_balance
  FROM bank_accounts ba
  WHERE ba.team_id = p_team_id
    AND ba.enabled = true
    AND (p_base_currency IS NULL OR p_base_currency = '' OR ba.base_currency = p_base_currency OR ba.currency = p_base_currency);

  -- Calculate average burn rate (negative cash flow per month)
  -- Get average of daily net transactions
  SELECT COALESCE(AVG(daily_burn), 0)
  INTO avg_burn_rate
  FROM (
    SELECT 
      t.date,
      -SUM(
        CASE 
          WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
          THEN t.base_amount
          ELSE t.amount
        END
      ) as daily_burn
    FROM transactions t
    WHERE t.team_id = p_team_id
      AND t.date >= p_date_from::DATE
      AND t.date <= p_date_to::DATE
      AND t.status NOT IN ('excluded', 'archived')
      AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
    GROUP BY t.date
  ) daily_burns;

  -- Convert daily burn to monthly burn (multiply by 30)
  avg_burn_rate := avg_burn_rate * 30;

  -- Calculate runway in months
  -- If burn rate is 0 or negative (making money), return a large number
  IF avg_burn_rate <= 0 THEN
    RETURN 999999;
  END IF;

  months_runway := total_balance / avg_burn_rate;

  -- Return runway, minimum 0
  RETURN GREATEST(0, months_runway);
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_runway_v4(UUID, TIMESTAMPTZ, TIMESTAMPTZ, TEXT) TO authenticated;
