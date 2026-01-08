-- Create get_revenue_v3 function
-- This function calculates revenue (positive transaction amounts) grouped by date
CREATE OR REPLACE FUNCTION get_revenue_v3(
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
      THEN COALESCE(SUM(t.base_amount), 0)
      ELSE COALESCE(SUM(t.amount), 0)
    END as value,
    COALESCE(p_base_currency, t.currency) as currency
  FROM transactions t
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.amount > 0  -- Revenue is positive amounts only
    AND t.status NOT IN ('excluded', 'archived')  -- Exclude filtered/archived transactions
    AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
  GROUP BY t.date, COALESCE(p_base_currency, t.currency)
  ORDER BY t.date;
END;
$$;

-- Create get_profit_v3 function  
-- This function calculates profit (revenue - expenses) grouped by date
CREATE OR REPLACE FUNCTION get_profit_v3(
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
      THEN COALESCE(SUM(t.base_amount), 0)
      ELSE COALESCE(SUM(t.amount), 0)
    END as value,
    COALESCE(p_base_currency, t.currency) as currency
  FROM transactions t
  WHERE t.team_id = p_team_id
    AND t.date >= p_date_from::DATE
    AND t.date <= p_date_to::DATE
    AND t.status NOT IN ('excluded', 'archived')  -- Exclude filtered/archived transactions
    AND (p_base_currency IS NULL OR p_base_currency = '' OR t.base_currency = p_base_currency OR t.currency = p_base_currency)
  GROUP BY t.date, COALESCE(p_base_currency, t.currency)
  ORDER BY t.date;
END;
$$;

-- Test the functions (uncomment to test)
/*
SELECT * FROM get_revenue_v3(
  'YOUR_TEAM_ID'::UUID,
  '2024-01-01'::TIMESTAMPTZ,
  '2024-12-31'::TIMESTAMPTZ,
  NULL
);

SELECT * FROM get_profit_v3(
  'YOUR_TEAM_ID'::UUID,
  '2024-01-01'::TIMESTAMPTZ,
  '2024-12-31'::TIMESTAMPTZ,
  NULL
);
*/
