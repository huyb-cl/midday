-- Create get_team_bank_accounts_balances function
-- Returns balance information for all enabled bank accounts for a team

CREATE OR REPLACE FUNCTION get_team_bank_accounts_balances(p_team_id UUID)
RETURNS TABLE(
  id UUID,
  currency TEXT,
  balance NUMERIC,
  name TEXT,
  logo_url TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ba.id,
    ba.currency,
    ba.balance,
    ba.name,
    bc.logo_url
  FROM bank_accounts ba
  LEFT JOIN bank_connections bc ON ba.bank_connection_id = bc.id
  WHERE ba.team_id = p_team_id
    AND ba.enabled = true
  ORDER BY ba.created_at ASC;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_team_bank_accounts_balances(UUID) TO authenticated;
