-- Ejecutar UNA VEZ en Supabase > SQL Editor.
-- Conserva todos los registros existentes; no crea inventario.
ALTER TABLE public.movimientos_cafe
  ADD COLUMN IF NOT EXISTS gramos_bolsa numeric(14,3),
  ADD COLUMN IF NOT EXISTS cantidad_bolsas integer;
-- Mayor precisión para presentaciones pequeñas (ej. 125 g = 0.125 kg).
ALTER TABLE public.movimientos_cafe
  ALTER COLUMN cantidad_kg TYPE numeric(14,3);
ALTER TABLE public.movimientos_cafe
  ADD CONSTRAINT movimientos_cafe_gramos_bolsa_positivo CHECK (gramos_bolsa IS NULL OR gramos_bolsa > 0),
  ADD CONSTRAINT movimientos_cafe_bolsas_positivo CHECK (cantidad_bolsas IS NULL OR cantidad_bolsas > 0);
