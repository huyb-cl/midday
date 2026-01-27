-- Enable pgvector extension for vector embeddings
-- This extension provides the "vector" data type used for storing embeddings
-- in document_tag_embeddings and transaction_categories tables

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA public;

-- Verify the extension is enabled
SELECT extname, extversion FROM pg_extension WHERE extname = 'vector';
