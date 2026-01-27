-- Create get_next_invoice_number function
-- This function generates the next invoice number for a team based on existing invoices
-- Returns a string in format "INV-XXXX" where XXXX is auto-incremented

CREATE OR REPLACE FUNCTION get_next_invoice_number(p_team_id UUID)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  max_invoice_number TEXT;
  numeric_part INTEGER;
  next_number INTEGER;
  next_invoice_number TEXT;
BEGIN
  -- Get the highest invoice number for this team
  -- Assumes format like "INV-0001", "INV-0002", etc.
  SELECT invoice_number INTO max_invoice_number
  FROM invoices
  WHERE team_id = p_team_id
    AND invoice_number ~ '^INV-[0-9]+$'  -- Match INV-#### pattern
  ORDER BY 
    -- Sort by numeric part to get the highest number
    CAST(SUBSTRING(invoice_number FROM 'INV-([0-9]+)') AS INTEGER) DESC
  LIMIT 1;

  -- If no invoices exist, start with INV-0001
  IF max_invoice_number IS NULL THEN
    RETURN 'INV-0001';
  END IF;

  -- Extract the numeric part from the invoice number
  numeric_part := CAST(SUBSTRING(max_invoice_number FROM 'INV-([0-9]+)') AS INTEGER);
  
  -- Increment by 1
  next_number := numeric_part + 1;
  
  -- Format with leading zeros (4 digits)
  next_invoice_number := 'INV-' || LPAD(next_number::TEXT, 4, '0');
  
  RETURN next_invoice_number;
END;
$$;

-- Test the function (uncomment to test)
/*
SELECT get_next_invoice_number('YOUR_TEAM_ID_HERE'::UUID);
*/

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_next_invoice_number(UUID) TO authenticated;
