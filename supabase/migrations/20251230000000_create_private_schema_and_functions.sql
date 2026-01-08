-- Create the private schema for internal functions
CREATE SCHEMA IF NOT EXISTS private;

-- Grant usage to authenticated users
GRANT USAGE ON SCHEMA private TO authenticated;
GRANT USAGE ON SCHEMA private TO anon;

-- Create function to get teams for authenticated user
CREATE OR REPLACE FUNCTION private.get_teams_for_authenticated_user()
RETURNS SETOF uuid
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT DISTINCT team_id
  FROM public.users_on_team
  WHERE user_id = auth.uid();
END;
$$;

-- Grant execute to authenticated users  
GRANT EXECUTE ON FUNCTION private.get_teams_for_authenticated_user() TO authenticated;
GRANT EXECUTE ON FUNCTION private.get_teams_for_authenticated_user() TO anon;
