-- Create get_expenses function
-- This function calculates expenses (negative transaction amounts) grouped by date
-- Returns date, total value, recurring value, and currency

CREATE OR REPLACE FUNCTION get_expenses(
  p_team_id UUID,
  p_date_from TIMESTAMPTZ,
  p_date_to TIMESTAMPTZ,
  p_base_currency TEXT DEFAULT NULL
)
RETURNS TABLE(date TEXT, value NUMERIC, recurring_value NUMERIC, currency TEXT)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    t.date::TEXT,
    CASE 
      WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
      THEN COALESCE(SUM(ABS(t.base_amount)), 0)
      ELSE COALESCE(SUM(ABS(t.amount)), 0)
    END as value,
    -- Calculate recurring expenses (transactions marked as recurring)
    CASE 
      WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
      THEN COALESCE(SUM(CASE WHEN t.recurring = true THEN ABS(t.base_amount) ELSE 0 END), 0)
      ELSE COALESCE(SUM(CASE WHEN t.recurring = true THEN ABS(t.amount) ELSE 0 END), 0)
    END as recurring_value,
    COALESCE(p_base_currency, t.currency) as currency
  FROM transactions t
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.amount < 0  -- Expenses are negative amounts only
    AND t.status NOT IN ('excluded', 'archived')  -- Exclude filtered/archived transactions
    AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
  GROUP BY t.date, COALESCE(p_base_currency, t.currency)
  ORDER BY t.date;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_expenses(UUID, TIMESTAMPTZ, TIMESTAMPTZ, TEXT) TO authenticated;
