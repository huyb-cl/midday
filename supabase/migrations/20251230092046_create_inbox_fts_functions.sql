-- Create the extract_product_names function
-- This extracts product names from the JSON metadata
CREATE OR REPLACE FUNCTION extract_product_names(products_json JSON)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  product_name TEXT;
  product_names TEXT := '';
  product JSONB;
BEGIN
  -- Handle NULL or empty JSON
  IF products_json IS NULL THEN
    RETURN '';
  END IF;

  -- If it's a JSON array, extract the 'name' field from each product
  IF jsonb_typeof(products_json::jsonb) = 'array' THEN
    FOR product IN SELECT * FROM jsonb_array_elements(products_json::jsonb)
    LOOP
      IF product ? 'name' THEN
        product_names := product_names || ' ' || (product->>'name');
      END IF;
    END LOOP;
  END IF;

  RETURN TRIM(product_names);
END;
$$;

-- Create the generate_inbox function
-- This generates a random ID for inbox items using nanoid-style random strings
CREATE OR REPLACE FUNCTION generate_inbox(size INT)
RETURNS TEXT
LANGUAGE plpgsql
VOLATILE
AS $$
DECLARE
  alphabet TEXT := '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  id TEXT := '';
  i INT := 0;
  random_index INT;
BEGIN
  -- Generate a random string of specified size
  WHILE i < size LOOP
    -- Generate random index (1-based for substring)
    random_index := floor(random() * length(alphabet))::INT + 1;
    -- Append random character to id
    id := id || substring(alphabet from random_index for 1);
    i := i + 1;
  END LOOP;
  
  RETURN id;
END;
$$;

-- Create the generate_inbox_fts function
-- This generates a full-text search vector for inbox items
CREATE OR REPLACE FUNCTION generate_inbox_fts(
  display_name_text TEXT,
  product_names TEXT,
  amount NUMERIC DEFAULT NULL,
  due_date TEXT DEFAULT NULL
)
RETURNS tsvector
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  fts tsvector;
  search_text TEXT := '';
BEGIN
  -- Build the search text from all available fields
  
  -- Add display name with highest weight (A)
  IF display_name_text IS NOT NULL THEN
    search_text := display_name_text;
  END IF;

  -- Add product names with weight B
  IF product_names IS NOT NULL AND product_names != '' THEN
    search_text := search_text || ' ' || product_names;
  END IF;

  -- Add amount if provided (as text for searchability)
  IF amount IS NOT NULL THEN
    search_text := search_text || ' ' || amount::TEXT;
  END IF;

  -- Add due date if provided
  IF due_date IS NOT NULL THEN
    search_text := search_text || ' ' || due_date;
  END IF;

  -- Generate the tsvector using 'simple' configuration
  -- Using 'simple' to avoid stemming which can be problematic for product names
  fts := to_tsvector('simple', COALESCE(search_text, ''));

  RETURN fts;
END;
$$;

-- Overloaded version that takes display_name and products_json directly
CREATE OR REPLACE FUNCTION generate_inbox_fts(
  display_name TEXT,
  products_json JSON
)
RETURNS tsvector
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
  RETURN generate_inbox_fts(
    display_name,
    extract_product_names(products_json),
    NULL,
    NULL
  );
END;
$$;

-- Create a GIN index on the fts column for fast full-text search (if not exists)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 
    FROM information_schema.tables 
    WHERE table_schema = 'public' 
    AND table_name = 'inbox'
  ) AND NOT EXISTS (
    SELECT 1 
    FROM pg_indexes 
    WHERE schemaname = 'public' 
    AND tablename = 'inbox' 
    AND indexname = 'inbox_fts_idx'
  ) THEN
    CREATE INDEX inbox_fts_idx ON public.inbox USING GIN(fts);
  END IF;
END
$$;
