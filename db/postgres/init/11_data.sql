\set ON_ERROR_STOP on
SET client_min_messages = warning;
SET TIME ZONE 'UTC';
SET search_path TO football, public;

SET app.sim_now = '2025-07-01 09:00:00+00';
SELECT begin_change('system', 'E1 initial load: league goes live for season 2025-26', 'load');

INSERT INTO named_period (period_name, period_start, period_end) VALUES
    ('Season 2025-26',     '2025-07-01', '2026-07-01'),
    ('Season 2026-27',     '2026-07-01', '2027-07-01'),
    ('Autumn 2025',        '2025-07-01', '2026-01-01'),
    ('Spring 2026',        '2026-01-01', '2026-07-01'),
    ('Winter window 2026', '2026-01-01', '2026-02-03'),
    ('Summer window 2026', '2026-06-15', '2026-09-02');

INSERT INTO club (club_id, name, city, founded_year) VALUES
    (1, 'FC Dunarea',       'Galati',      1970),
    (2, 'CS Carpati',       'Brasov',      1936),
    (3, 'Steaua Nordului',  'Suceava',     1949),
    (4, 'Olimpia Mures',    'Targu Mures', 1921),
    (5, 'Viitorul Banat',   'Timisoara',   2009),
    (6, 'Rapid Delta',      'Tulcea',      1958);

INSERT INTO coach (coach_id, full_name, birth_date) VALUES
    (1,  'Ion Ardelean',      '1972-03-14'),
    (2,  'Mircea Lazarescu',  '1968-11-02'),
    (3,  'Andrei Stanescu',   '1975-06-21'),
    (4,  'Victor Lungu',      '1970-01-30'),
    (5,  'Dan Florescu',      '1977-09-09'),
    (6,  'Radu Ilie',         '1966-04-18'),
    (7,  'Florin Neagu',      '1980-12-05'),
    (8,  'Sorin Toma',        '1979-02-27'),
    (9,  'Cristian Dobre',    '1983-07-11'),
    (10, 'Gabriel Voicu',     '1974-10-23');

INSERT INTO player (player_id, full_name, birth_date, nationality)
SELECT n::int,
       name,
       DATE '1992-01-15' + (n::int * 113 % 3650),
       (ARRAY['ROU','ROU','ROU','MDA','SRB','BRA','POR','FRA'])[1 + n::int % 8]
FROM unnest(ARRAY[
    'Andrei Popescu','Bogdan Ionescu','Cosmin Dumitru','Daniel Stoica','Eduard Matei',
    'Florin Gheorghe','George Radu','Horia Constantin','Iulian Mihai','Lucian Barbu',
    'Marius Dinu','Nicolae Tudor','Ovidiu Ene','Paul Lazar','Razvan Moldovan',
    'Sebastian Nistor','Tudor Cristea','Valentin Oprea','Alexandru Sandu','Bogdan Preda',
    'Catalin Florea','Dragos Munteanu','Emil Rosu','Fabian Costache','Gabriel Ionita',
    'Ionut Pavel','Laurentiu Vasile','Mihai Chirila','Nicusor Avram','Octavian Zamfir',
    'Petru Ciobanu','Robert Grigore','Stefan Neacsu','Teodor Badea','Victor Manole',
    'Adrian Toader','Bogdan Dobrescu','Ciprian Iordache','Denis Anghel','Eugen Moraru',
    'Filip Jovanovic','Goran Petrovic','Hugo Silva','Igor Ceban','Joao Pereira',
    'Kevin Martin','Luca Ferreira','Milan Nikolic','Nelson Costa','Pierre Dubois',
    'Rares Suciu','Sergiu Rusu','Tiberiu Lupu','Vlad Mocanu','Andrei Iliescu',
    'Bogdan Damian','Claudiu Bratu','Dorin Stanciu','Emanuel Coman','Flavius Tanase',
    'Gelu Marinescu','Iosif Bucur','Liviu Paraschiv','Marian Cojocaru'
]) WITH ORDINALITY AS t(name, n);

INSERT INTO player_version (player_id, market_value_eur, valid_from)
SELECT player_id,
       250000 + (player_id * 37 % 20) * 50000,
       DATE '2025-07-01'
FROM player;

-- players 1-60, ten per club, open-ended.
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
SELECT player_id,
       (player_id - 1) / 10 + 1,
       'permanent',
       60000 + (player_id * 53 % 15) * 10000,
       DATE '2025-07-01'
FROM player
WHERE player_id <= 60;

INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
SELECT c, c, 'permanent', DATE '2025-07-01'
FROM generate_series(1, 6) AS c;

RESET app.sim_now;
