-- Create nanoid function for generating random URL-safe IDs
-- Based on the nanoid library specification
-- Generates random strings using URL-safe characters (alphanumeric + - and _)

CREATE OR REPLACE FUNCTION nanoid(size int DEFAULT 21)
RETURNS text
LANGUAGE plpgsql
VOLATILE
AS $$
DECLARE
  id text := '';
  i int := 0;
  urlAlphabet char(64) := 'ModuleSymbhasOwnPr-0123456789ABCDEFGHNRVfgctiUvz_KqYTJkLxpZXIjQW';
  bytes bytea := gen_random_bytes(size);
  byte int;
  pos int;
BEGIN
  WHILE i < size LOOP
    byte := get_byte(bytes, i);
    pos := (byte & 63) + 1; -- Use 6 bits (0-63) from each byte
    id := id || substr(urlAlphabet, pos, 1);
    i := i + 1;
  END LOOP;
  RETURN id;
END
$$;

-- Grant execute permissions to authenticated users
GRANT EXECUTE ON FUNCTION nanoid(int) TO authenticated;
GRANT EXECUTE ON FUNCTION nanoid(int) TO anon;

-- Create a default variant that uses size 21 (standard nanoid length)
COMMENT ON FUNCTION nanoid(int) IS 'Generates a random URL-safe ID similar to the nanoid library. Default size is 21 characters.';
