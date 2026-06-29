-- ============================================================================
-- Wheel Wise — seed data (run with: supabase db reset, or psql)
-- ============================================================================
-- Platform-level fixed prices per vehicle model (Req 4). Edit freely.
-- These are example INR prices for a single-city launch.
-- ============================================================================

insert into public.model_prices (brand, model, fee) values
  ('Royal Enfield', 'Interceptor 650', 500.00),
  ('Royal Enfield', 'Himalayan',       450.00),
  ('Royal Enfield', 'Classic 350',     450.00),
  ('KTM',           'Duke 250',        500.00),
  ('KTM',           'Duke 390',        600.00),
  ('Yamaha',        'MT-15',           450.00),
  ('TVS',           'Apache RTR 160',  400.00),
  ('Honda',         'CB350',           500.00),
  ('Honda',         'City',            600.00),
  ('Volkswagen',    'Virtus',          650.00),
  ('Tata',          'Nexon',           600.00),
  ('Hyundai',       'Creta',           700.00),
  ('Hyundai',       'Verna',           650.00),
  ('Skoda',         'Slavia',          650.00)
on conflict (brand, model) do nothing;
