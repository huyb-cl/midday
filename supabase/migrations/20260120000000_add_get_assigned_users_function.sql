-- Create get_assigned_users_for_project function
-- Returns a list of unique users assigned to tracker entries for a project

CREATE OR REPLACE FUNCTION get_assigned_users_for_project(project tracker_projects)
RETURNS JSON
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  result JSON;
BEGIN
  SELECT COALESCE(json_agg(DISTINCT jsonb_build_object(
    'user_id', u.id,
    'full_name', u.full_name,
    'avatar_url', u.avatar_url
  )), '[]'::json)
  INTO result
  FROM tracker_entries te
  INNER JOIN users u ON te.assigned_id = u.id
  WHERE te.project_id = project.id
    AND te.assigned_id IS NOT NULL;
  
  RETURN result;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_assigned_users_for_project(tracker_projects) TO authenticated;
