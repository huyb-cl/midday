-- Create total_duration function
-- Calculates total duration for all tracker entries in a project

CREATE OR REPLACE FUNCTION total_duration(project tracker_projects)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  total INTEGER;
BEGIN
  SELECT COALESCE(SUM(duration), 0)
  INTO total
  FROM tracker_entries
  WHERE project_id = project.id;
  
  RETURN total;
END;
$$;

-- Create get_project_total_amount function
-- Calculates total amount for a project based on rate and duration

CREATE OR REPLACE FUNCTION get_project_total_amount(project tracker_projects)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  total_amount NUMERIC;
  project_duration INTEGER;
BEGIN
  -- Get total duration
  project_duration := total_duration(project);
  
  -- Calculate amount: (duration in seconds / 3600) * hourly rate
  IF project.rate IS NOT NULL AND project_duration > 0 THEN
    total_amount := (project_duration::NUMERIC / 3600) * project.rate;
  ELSE
    total_amount := 0;
  END IF;
  
  RETURN total_amount;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION total_duration(tracker_projects) TO authenticated;
GRANT EXECUTE ON FUNCTION get_project_total_amount(tracker_projects) TO authenticated;
