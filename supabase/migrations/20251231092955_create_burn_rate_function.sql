-- Create get_burn_rate_v4 function
-- This function calculates the burn rate (net cash flow) for a team
-- Burn rate = expenses - revenue, grouped by date

CREATE OR REPLACE FUNCTION get_burn_rate_v4(
  p_team_id UUID,
  p_date_from TIMESTAMPTZ,
  p_date_to TIMESTAMPTZ,
  p_base_currency TEXT DEFAULT NULL
)
RETURNS TABLE(date TEXT, value NUMERIC, currency TEXT)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    t.date::TEXT,
    CASE 
      WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
      -- Sum all amounts (negative for expenses, positive for revenue)
      -- Burn rate is typically shown as positive when spending more than earning
      THEN -COALESCE(SUM(t.base_amount), 0)
      ELSE -COALESCE(SUM(t.amount), 0)
    END as value,
    COALESCE(p_base_currency, t.currency) as currency
  FROM transactions t
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.status NOT IN ('excluded', 'archived')
    AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
  GROUP BY t.date, COALESCE(p_base_currency, t.currency)
  ORDER BY t.date;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_burn_rate_v4(UUID, TIMESTAMPTZ, TIMESTAMPTZ, TEXT) TO authenticated;
