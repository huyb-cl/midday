-- Create get_spending_v4 function
-- Returns spending by category for a team over a date range

CREATE OR REPLACE FUNCTION get_spending_v4(
  p_team_id UUID,
  p_date_from TIMESTAMPTZ,
  p_date_to TIMESTAMPTZ,
  p_base_currency TEXT DEFAULT NULL
)
RETURNS TABLE(
  name TEXT,
  amount NUMERIC,
  percentage NUMERIC,
  currency TEXT,
  category_id UUID,
  slug TEXT,
  color TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
  total_spending NUMERIC;
BEGIN
  -- Calculate total spending first
  SELECT COALESCE(
    SUM(
      CASE 
        WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
        THEN ABS(t.base_amount)
        ELSE ABS(t.amount)
      END
    ), 0
  )
  INTO total_spending
  FROM transactions t
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.amount < 0  -- Only expenses
    AND t.status NOT IN ('excluded', 'archived');

  -- Return spending grouped by category
  RETURN QUERY
  SELECT 
    tc.name,
    CASE 
      WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
      THEN COALESCE(SUM(ABS(t.base_amount)), 0)
      ELSE COALESCE(SUM(ABS(t.amount)), 0)
    END as amount,
    CASE 
      WHEN total_spending > 0 THEN 
        (CASE 
          WHEN p_base_currency IS NOT NULL AND p_base_currency != ''
          THEN COALESCE(SUM(ABS(t.base_amount)), 0)
          ELSE COALESCE(SUM(ABS(t.amount)), 0)
        END / total_spending) * 100
      ELSE 0
    END as percentage,
    COALESCE(p_base_currency, t.currency) as currency,
    tc.id as category_id,
    tc.slug,
    tc.color
  FROM transactions t
  LEFT JOIN transaction_categories tc ON t.category::text = tc.slug AND tc.team_id = t.team_id
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.amount < 0  -- Only expenses
    AND t.status NOT IN ('excluded', 'archived')
    AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
  GROUP BY tc.name, tc.id, tc.slug, tc.color, COALESCE(p_base_currency, t.currency)
  ORDER BY amount DESC;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_spending_v4(UUID, TIMESTAMPTZ, TIMESTAMPTZ, TEXT) TO authenticated;
