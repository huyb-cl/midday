-- Create slugify function and trigger for transaction_categories
-- This automatically generates a slug from the category name on INSERT or UPDATE

-- Create the slugify function if it doesn't exist
CREATE OR REPLACE FUNCTION public.slugify(text)
RETURNS text AS $$
  SELECT lower(
    regexp_replace(
      regexp_replace(
        regexp_replace(
          regexp_replace(
            trim($1),
            '[^a-zA-Z0-9\s-]', '', 'g'  -- Remove special characters except spaces and hyphens
          ),
          '\s+', '-', 'g'  -- Replace spaces with hyphens
        ),
        '-+', '-', 'g'  -- Replace multiple hyphens with single hyphen
      ),
      '^-|-$', '', 'g'  -- Remove leading/trailing hyphens
    )
  );
$$ LANGUAGE SQL IMMUTABLE STRICT;

-- Create trigger function to auto-generate slug from name
CREATE OR REPLACE FUNCTION public.generate_transaction_category_slug()
RETURNS TRIGGER AS $$
BEGIN
  -- Only generate slug if it's not provided or is empty
  IF NEW.slug IS NULL OR NEW.slug = '' THEN
    NEW.slug := public.slugify(NEW.name);
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger that fires before INSERT or UPDATE
DROP TRIGGER IF EXISTS trigger_generate_transaction_category_slug ON transaction_categories;
CREATE TRIGGER trigger_generate_transaction_category_slug
  BEFORE INSERT OR UPDATE OF name
  ON transaction_categories
  FOR EACH ROW
  EXECUTE FUNCTION public.generate_transaction_category_slug();

-- Update existing rows that might have NULL slugs
UPDATE transaction_categories
SET slug = public.slugify(name)
WHERE slug IS NULL OR slug = '';
